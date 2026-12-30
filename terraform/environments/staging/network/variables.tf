# test scenario 4.7 staging/network

variable "project" {
  description = "Nom du projet utilisé comme préfixe de nommage des ressources"
  type        = string
}

variable "env" {
  description = "Nom de l'environnement (dev, staging, prod)"
  type        = string
}

variable "region" {
  description = "Région AWS de déploiement"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "Plage CIDR principale du VPC (format /16)"
  type        = string
}

variable "single_nat_gateway" {
  description = "Utiliser une seule NAT Gateway partagée (true) ou une par zone (false)"
  type        = bool
}