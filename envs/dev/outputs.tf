output "frontend_ip" {
  value = module.frontend.public_ip
}

output "backend_ip" {
  value = module.backend.public_ip
}

output "rds_endpoint" {
  value = module.rds.endpoint
}

output "frontend_private_ip" {
  value = module.frontend.private_ip
}

output "backend_private_ip" {
  value = module.backend.private_ip
}
