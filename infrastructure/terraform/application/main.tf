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

data "aws_vpc" "platform" {
  filter {
    name   = "tag:Name"
    values = ["secure-dso-platform-vpc"]
  }
}

resource "aws_security_group" "application" {
  name        = "secure-dso-application"
  description = "Security group for the Flask application"
  vpc_id      = data.aws_vpc.platform.id
}