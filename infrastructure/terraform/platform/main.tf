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

output "aws_account_id" {
  description = "Which AWS account Terraform is authenticated to"
  value       = data.aws_caller_identity.current.account_id
}

output "aws_caller_arn" {
  description = "Amazon resource name (identity) the Terraform caller is using"
  value       = data.aws_caller_identity.current.arn
}

resource "aws_vpc" "platform" {
  cidr_block           = "10.10.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "secure-dso-platform-vpc"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

output "available_azs" {
  description = "Useable Availability Zones in the region."
  value       = data.aws_availability_zones.available.names
}

locals {
  subnets = {
    private_1 = {
      cidr_block        = "10.10.1.0/24"
      availability_zone = "us-west-2a"
      type              = "private"
    }
    private_2 = {
      cidr_block        = "10.10.2.0/24"
      availability_zone = "us-west-2b"
      type              = "private"
    }
    public_1 = {
      cidr_block        = "10.10.10.0/24"
      availability_zone = "us-west-2a"
      type              = "public"
    }
  }
}

resource "aws_subnet" "platform" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.platform.id
  cidr_block              = each.value.cidr_block
  availability_zone       = each.value.availability_zone
  map_public_ip_on_launch = each.value.type == "public"

  tags = {
    Name        = "dso_subnet_${each.key}"
    Environment = "Development"
    ManagedBy   = "Terraform"
    Type        = each.value.type
  }
}

# Default Network

resource "aws_default_network_acl" "platform" {
  default_network_acl_id = aws_vpc.platform.default_network_acl_id

  ingress {
    protocol   = "-1"
    rule_no    = 100
    action     = "deny"
    cidr_block = "0.0.0.0/0"
    to_port    = 0
    from_port  = 0
  }

  egress {
    protocol   = "-1"
    rule_no    = 100
    action     = "deny"
    cidr_block = "0.0.0.0/0"
    to_port    = 0
    from_port  = 0
  }

  tags = {
    Name        = "dso_default_nacl"
    Environment = "Development"
    ManagedBy   = "Terraform/AWS"
  }

  lifecycle {
    ignore_changes = [subnet_ids]
  }
}

resource "aws_route_table" "platform" {
  vpc_id = aws_vpc.platform.id

  tags = {
    Name        = "dso_main_route_table"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

resource "aws_main_route_table_association" "platform" {
  vpc_id         = aws_vpc.platform.id
  route_table_id = aws_route_table.platform.id
}

# Private Network


resource "aws_route_table" "private" {
  vpc_id = aws_vpc.platform.id

  tags = {
    Name        = "dso_private_route_table"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

resource "aws_route_table_association" "private" {
  for_each = {
    for name, subnet in local.subnets :
    name => subnet if subnet.type == "private"
  }

  subnet_id      = aws_subnet.platform[each.key].id
  route_table_id = aws_route_table.private.id
}

resource "aws_network_acl" "private" {
  vpc_id = aws_vpc.platform.id

  ingress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = aws_vpc.platform.cidr_block
    to_port    = 0
    from_port  = 0
  }

  egress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = aws_vpc.platform.cidr_block
    to_port    = 0
    from_port  = 0
  }

  tags = {
    Name        = "dso_private_nacl"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

resource "aws_network_acl_association" "private" {
  for_each = {
    for name, subnet in local.subnets :
    name => subnet if subnet.type == "private"
  }

  network_acl_id = aws_network_acl.private.id
  subnet_id      = aws_subnet.platform[each.key].id
}

# Public Network

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.platform.id

  tags = {
    Name        = "dso_public_route_table"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

resource "aws_route_table_association" "public" {
  for_each = {
    for name, subnet in local.subnets :
    name => subnet if subnet.type == "public"
  }

  subnet_id      = aws_subnet.platform[each.key].id
  route_table_id = aws_route_table.public.id
}

resource "aws_internet_gateway" "platform" {
  vpc_id = aws_vpc.platform.id

  tags = {
    Name        = "secure-dso-platform-igw"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

resource "aws_route" "public_internet_access" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.platform.id
}

resource "aws_network_acl" "public" {
  vpc_id = aws_vpc.platform.id

  ingress {
    protocol   = "6"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  egress {
    protocol   = "6"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  egress {
    protocol   = "6"
    rule_no    = 110
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  tags = {
    Name        = "dso_public_nacl"
    Environment = "Development"
    ManagedBy   = "Terraform"
  }
}

resource "aws_network_acl_association" "public" {
  for_each = {
    for name, subnet in local.subnets :
    name => subnet if subnet.type == "public"
  }

  network_acl_id = aws_network_acl.public.id
  subnet_id      = aws_subnet.platform[each.key].id
}