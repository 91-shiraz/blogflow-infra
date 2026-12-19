resource "aws_security_group" "frontend" {
  name_prefix = "${var.project_name}-${var.environment}-frontend-"
  description = "Frontend EC2"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description     = "SSH from DevOps"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [var.devops_security_group_id]
  }

  ingress {
    description     = "node_exporter from DevOps"
    from_port       = 9100
    to_port         = 9100
    protocol        = "tcp"
    security_groups = [var.devops_security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${var.project_name}-${var.environment}-frontend-sg"
    Project   = "hackathon-01"
    Student   = var.project_name
    Owner     = var.project_name
    Env       = var.environment
    ManagedBy = "terraform"
  }
}

resource "aws_security_group" "backend" {
  name_prefix = "${var.project_name}-${var.environment}-backend-"
  description = "Backend EC2"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Application API from frontend"
    from_port       = var.backend_port
    to_port         = var.backend_port
    protocol        = "tcp"
    security_groups = [aws_security_group.frontend.id]
  }

  ingress {
    description = "Application API from internet"
    from_port   = var.backend_port
    to_port     = var.backend_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description     = "SSH from DevOps"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [var.devops_security_group_id]
  }

  ingress {
    description     = "node_exporter from DevOps"
    from_port       = 9100
    to_port         = 9100
    protocol        = "tcp"
    security_groups = [var.devops_security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${var.project_name}-${var.environment}-backend-sg"
    Project   = "hackathon-01"
    Student   = var.project_name
    Owner     = var.project_name
    Env       = var.environment
    ManagedBy = "terraform"
  }
}

resource "aws_security_group" "rds" {
  name_prefix = "${var.project_name}-${var.environment}-rds-"
  description = "Private RDS"
  vpc_id      = var.vpc_id

  ingress {
    description     = "MySQL from backend"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  tags = {
    Name      = "${var.project_name}-${var.environment}-rds-sg"
    Project   = "hackathon-01"
    Student   = var.project_name
    Owner     = var.project_name
    Env       = var.environment
    ManagedBy = "terraform"
  }
}
