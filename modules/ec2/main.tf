resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  key_name                    = var.key_name
  associate_public_ip_address = true

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name      = "${var.project_name}-${var.environment}-${var.component}"
    Project   = "hackathon-01"
    Student   = var.student_name
    Env       = var.environment
    ManagedBy = "terraform"
  }
}
