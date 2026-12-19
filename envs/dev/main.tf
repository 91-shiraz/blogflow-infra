terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_security_group" "devops" {
  filter {
    name   = "tag:Project"
    values = ["hackathon-01"]
  }

  filter {
    name   = "tag:Env"
    values = ["devops"]
  }

  filter {
    name   = "tag:Student"
    values = [var.student_name]
  }
}

data "aws_ssm_parameter" "ubuntu_2204" {
  name = "/aws/service/canonical/ubuntu/server/22.04/stable/current/amd64/hvm/ebs-gp2/ami-id"
}

module "vpc" {
  source = "../../modules/vpc"

  project_name         = var.project_name
  student_name         = var.student_name
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
}

module "security_groups" {
  source = "../../modules/security-groups"

  project_name             = var.project_name
  student_name             = var.student_name
  environment              = var.environment
  vpc_id                   = module.vpc.vpc_id
  devops_security_group_id = data.aws_security_group.devops.id
  backend_port             = var.backend_port
}

module "frontend" {
  source = "../../modules/ec2"

  project_name       = var.project_name
  student_name       = var.student_name
  environment        = var.environment
  component          = "frontend"
  ami_id             = data.aws_ssm_parameter.ubuntu_2204.value
  instance_type      = var.app_instance_type
  subnet_id          = module.vpc.public_subnet_ids[0]
  security_group_ids = [module.security_groups.frontend_security_group_id]
  key_name           = var.key_name
}

module "backend" {
  source = "../../modules/ec2"

  project_name       = var.project_name
  student_name       = var.student_name
  environment        = var.environment
  component          = "backend"
  ami_id             = data.aws_ssm_parameter.ubuntu_2204.value
  instance_type      = var.app_instance_type
  subnet_id          = module.vpc.public_subnet_ids[1]
  security_group_ids = [module.security_groups.backend_security_group_id]
  key_name           = var.key_name
}

module "rds" {
  source = "../../modules/rds"

  project_name       = var.project_name
  student_name       = var.student_name
  environment        = var.environment
  private_subnet_ids = module.vpc.private_subnet_ids
  security_group_id  = module.security_groups.rds_security_group_id
  database_name      = var.database_name
  database_username  = var.database_username
  database_password  = var.database_password
}
