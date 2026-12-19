variable "project_name" { type = string }
variable "student_name" { type = string }
variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "devops_security_group_id" { type = string }
variable "backend_port" {
  type    = number
  default = 8000
}
