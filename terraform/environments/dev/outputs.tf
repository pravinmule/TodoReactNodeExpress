
output "vpc_id" {
  value = module.application.vpc_id
}

output "public_subnet_id" {
  value = module.application.public_subnet_id
}

output "backend_instance_id" {
  value = module.application.backend_instance_id
}

output "backend_public_ip" {
  value = module.application.backend_public_ip
}

output "backend_private_ip" {
  value = module.application.backend_private_ip
}

output "frontend_instance_id" {
  value = module.application.frontend_instance_id
}

output "frontend_public_ip" {
  value = module.application.frontend_public_ip
}
