
# --------------------------------------------------
# EC2 AMI
# --------------------------------------------------

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}


# --------------------------------------------------
# IAM ROLE FOR EC2 / SYSTEMS MANAGER
# --------------------------------------------------

resource "aws_iam_role" "runner" {
  name = "${var.common_tags["Project"]}-github-runner-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.runner.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "runner" {
  name = "${var.common_tags["Project"]}-github-runner-profile"
  role = aws_iam_role.runner.name

  tags = var.common_tags
}


# --------------------------------------------------
# RUNNER SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "runner" {
  name        = "${var.common_tags["Project"]}-github-runner-sg"
  description = "Security group for GitHub Actions self-hosted runner"
  vpc_id      = var.vpc_id

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-github-runner-sg"
  })
}

resource "aws_vpc_security_group_egress_rule" "runner_outbound" {
  security_group_id = aws_security_group.runner.id

  description = "Allow outbound connections through NAT Gateway"
  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}


# --------------------------------------------------
# ALLOW RUNNER TO ACCESS EKS API
# --------------------------------------------------

resource "aws_vpc_security_group_ingress_rule" "eks_from_runner" {
  security_group_id            = var.eks_cluster_security_group_id
  referenced_security_group_id = aws_security_group.runner.id

  description = "Allow GitHub runner to access EKS Kubernetes API"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}


# --------------------------------------------------
# EC2 GITHUB ACTIONS RUNNER
# --------------------------------------------------

resource "aws_instance" "runner" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = var.private_subnet_id
  vpc_security_group_ids = [aws_security_group.runner.id]
  iam_instance_profile   = aws_iam_instance_profile.runner.name

  associate_public_ip_address = false
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }





  user_data = <<-EOF
  #!/bin/bash
  set -euo pipefail

  exec > >(tee /var/log/starttech-runner-bootstrap.log | logger -t starttech-runner -s 2>/dev/console) 2>&1

  # 1. Update system and install prerequisites
  dnf update -y

  dnf install -y \
    tar \
    gzip \
    jq \
    git \
    unzip \
    awscli \
    python3 \
    python3-pip \
    libicu \
    openssl-libs \
    krb5-libs \
    zlib \
    lttng-ust

  # 2. Install kubectl
  curl -fsSLo /usr/local/bin/kubectl \
    https://dl.k8s.io/release/v${var.kubernetes_version}.0/bin/linux/amd64/kubectl

  chmod +x /usr/local/bin/kubectl

  # 3. Create dedicated runner user
  id actions &>/dev/null || useradd --create-home --shell /bin/bash actions

  # 4. Retrieve GitHub App credentials from Secrets Manager
  for attempt in $(seq 1 12); do
    if aws secretsmanager get-secret-value \
      --secret-id ${var.github_runner_secret_arn} \
      --region us-east-1 \
      --query SecretString \
      --output text > /run/starttech-github-app-secret.json; then
      break
    fi

    sleep 10
  done

  test -s /run/starttech-github-app-secret.json
  chmod 600 /run/starttech-github-app-secret.json

  # 5. Install Python dependencies
  python3 -m venv /opt/starttech-runner-venv

  /opt/starttech-runner-venv/bin/pip install --quiet --upgrade pip
  /opt/starttech-runner-venv/bin/pip install --quiet 'PyJWT[crypto]'

  # 6. Generate GitHub installation and registration tokens
  cat > /usr/local/bin/register-starttech-runner.py <<'PYTHON'
  import json
  import time
  import os
  import jwt
  from urllib.request import Request, urlopen

  SECRET_FILE = "/run/starttech-github-app-secret.json"
  TOKEN_FILE = "/run/starttech-runner-registration-token"

  with open(SECRET_FILE, "r") as file:
      secret = json.load(file)

  now = int(time.time())

  payload = {
      "iat": now - 60,
      "exp": now + 540,
      "iss": str(secret["app_id"])
  }

  app_jwt = jwt.encode(
      payload,
      secret["private_key"],
      algorithm="RS256"
  )

  def post_api(url, token):
      request = Request(
          url,
          data=b"{}",
          headers={
              "Accept": "application/vnd.github+json",
              "Authorization": "Bearer " + token,
              "X-GitHub-Api-Version": "2022-11-28"
          },
          method="POST"
      )

      with urlopen(request, timeout=30) as response:
          return json.loads(response.read())

  installation = post_api(
      "https://api.github.com/app/installations/"
      + str(secret["installation_id"])
      + "/access_tokens",
      app_jwt
  )

  registration = post_api(
      "https://api.github.com/repos/Nihza/starttech-application/"
      "actions/runners/registration-token",
      installation["token"]
  )

  with open(TOKEN_FILE, "w") as file:
      file.write(registration["token"])

  os.chmod(TOKEN_FILE, 0o600)

  print("GitHub runner registration token generated successfully.")
  PYTHON

  chmod 700 /usr/local/bin/register-starttech-runner.py

  /opt/starttech-runner-venv/bin/python \
    /usr/local/bin/register-starttech-runner.py

  # 7. Download GitHub Actions runner
  RUNNER_VERSION=$(curl -fsSL \
    https://api.github.com/repos/actions/runner/releases/latest \
    | jq -r '.tag_name | ltrimstr("v")')

  mkdir -p /home/actions/actions-runner

  curl -fsSL \
    "https://github.com/actions/runner/releases/download/v$RUNNER_VERSION/actions-runner-linux-x64-$RUNNER_VERSION.tar.gz" \
    -o /tmp/actions-runner.tar.gz

  tar -xzf /tmp/actions-runner.tar.gz \
    -C /home/actions/actions-runner

  rm -f /tmp/actions-runner.tar.gz

  cd /home/actions/actions-runner

  # 8. Set runner directory ownership
  chown -R actions:actions /home/actions/actions-runner

  # 9. Register runner with GitHub
  RUNNER_TOKEN=$(cat /run/starttech-runner-registration-token)

  runuser -u actions -- ./config.sh \
    --url https://github.com/Nihza/starttech-application \
    --token "$RUNNER_TOKEN" \
    --name starttech-github-runner \
    --labels starttech-deploy \
    --work _work \
    --unattended \
    --replace

  unset RUNNER_TOKEN

  # 10. Remove temporary credentials
  rm -f /run/starttech-github-app-secret.json
  rm -f /run/starttech-runner-registration-token

  # 11. Install and start runner service
  ./svc.sh install actions
  ./svc.sh start

  echo "StartTech GitHub Actions runner setup completed."
EOF



  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-github-runner"
  })

  depends_on = [
    aws_iam_role_policy_attachment.ssm,
    aws_iam_role_policy.github_runner_secret
  ]
}


resource "aws_iam_role_policy" "github_runner_secret" {
  name = "${var.common_tags["Project"]}-github-runner-secret"
  role = aws_iam_role.runner.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = var.github_runner_secret_arn
      }
    ]
  })
}