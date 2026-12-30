output "instance_id" {
  description = "Identifiant de l'instance EC2 Nginx"
  value       = module.application.instance_id
}

output "instance_public_ip" {
  description = "Adresse IP publique de l'instance EC2"
  value       = module.application.instance_public_ip
}

output "instance_public_dns" {
  description = "Nom DNS public de l'instance EC2"
  value       = module.application.instance_public_dns
}

output "application_url" {
  description = "URL HTTP directe vers le serveur web Nginx"
  value       = "http://${module.application.instance_public_dns}"
}

output "security_group_id" {
  description = "Identifiant du Security Group web"
  value       = module.application.security_group_id
}