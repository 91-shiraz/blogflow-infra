variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "blogflow"
}

variable "student_name" {
  description = "Student tag value"
  type        = string
  default     = "shiraz"
}

variable "devops_public_ip" {
  description = "Public IP of the DevOps EC2"
  type        = string
  default     = "47.128.66.77"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "Main VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  type        = list(string)
  default = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs"
  type        = list(string)
  default = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]
}

variable "availability_zones" {
  description = "AWS Availability Zones"
  type        = list(string)

  default = [
    "ap-southeast-1a",
    "ap-southeast-1b"
  ]
}

variable "key_name" {
  type        = string
  description = "Existing EC2 key pair name"
}

variable "app_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "backend_port" {
  type    = number
  default = 8000
}

variable "database_name" {
  type    = string
  default = "blogflow"
}

variable "database_username" {
  type    = string
  default = "blogflow"
}

variable "database_password" {
  type      = string
  sensitive = true
}
