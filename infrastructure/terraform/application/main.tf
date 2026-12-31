terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = "us-west-2"
  profile = "secure-dso"
}

data "aws_caller_identity" "current" {}

data "aws_vpc" "platform" {
  filter {
    name   = "tag:Name"
    values = ["secure-dso-platform-vpc"]
  }
}

# Public

data "aws_subnet" "public" {
  filter {
    name   = "tag:Name"
    values = ["dso_subnet_public_1"]
  }
  vpc_id = data.aws_vpc.platform.id
}

resource "aws_security_group" "application" {
  name        = "secure-dso-application"
  description = "Security group for the Flask application"
  vpc_id      = data.aws_vpc.platform.id
}

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.application.id

  description = "Allow outbound HTTPS traffic"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

# IAM
resource "aws_iam_role" "application" {
  name = "secure-dso-application-role"
  max_session_duration  = 7200
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.application.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "application" {
  name = "secure-dso-application-profile"
  role = aws_iam_role.application.name
}

# EC2 Instance

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

resource "aws_instance" "application" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.large"

  subnet_id                   = data.aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.application.id]
  iam_instance_profile        = aws_iam_instance_profile.application.name
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 30
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "disabled"
  }

  tags = {
    Name        = "secure-dso-application"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}