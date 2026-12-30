# test scenario 4.7 dev/application

variable "project" {
  description = "Nom du projet utilisé comme préfixe de nommage et titre de la page Nginx"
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

variable "instance_type" {
  description = "Type d'instance EC2 (ex. t3.micro en dev, t3.small en staging, t3.medium en prod)"
  type        = string
}

variable "state_bucket" {
  description = "Nom du bucket S3 contenant l'état distant du composant network"
  type        = string
}