resource "aws_db_subnet_group" "this" {
  name       = "${var.project_name}-${var.environment}-rds"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name      = "${var.project_name}-${var.environment}-rds-subnets"
    Project   = "hackathon-01"
    Student   = var.student_name
    Env       = var.environment
    ManagedBy = "terraform"
  }
}

resource "aws_db_instance" "this" {
  identifier              = "${var.project_name}-${var.environment}-rds"
  allocated_storage       = 20
  storage_type            = "gp3"
  storage_encrypted       = true
  engine                  = "mysql"
  engine_version          = "8.0"
  instance_class          = "db.t3.micro"
  db_name                 = var.database_name
  username                = var.database_username
  password                = var.database_password
  db_subnet_group_name    = aws_db_subnet_group.this.name
  vpc_security_group_ids  = [var.security_group_id]
  publicly_accessible     = false
  multi_az                = false
  skip_final_snapshot     = true
  backup_retention_period = 0

  tags = {
    Name      = "${var.project_name}-${var.environment}-rds"
    Project   = "hackathon-01"
    Student   = var.student_name
    Env       = var.environment
    ManagedBy = "terraform"
  }
}
