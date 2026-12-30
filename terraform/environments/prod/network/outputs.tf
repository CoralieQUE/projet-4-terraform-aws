output "vpc_id" {
  description = "Identifiant du VPC créé"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "Plage CIDR du VPC"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "Liste des identifiants des sous-réseaux publics (us-east-1a, us-east-1b)"
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "Liste des identifiants des sous-réseaux privés (us-east-1a, us-east-1b)"
  value       = module.vpc.private_subnets
}