variable "project" {
  description = "Nom du projet (préfixe de nommage et titre de la page Nginx)"
  type        = string
}

variable "env" {
  description = "Nom de l'environnement (dev, staging, prod)"
  type        = string
}

variable "vpc_id" {
  description = "Identifiant du VPC dans lequel créer le Security Group"
  type        = string
}

variable "subnet_id" {
  description = "Identifiant du sous-réseau public où placer l'instance EC2"
  type        = string
}

variable "instance_type" {
  description = "Type d'instance EC2 (ex. t3.micro, t3.small, t3.medium)"
  type        = string
}