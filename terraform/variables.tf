# variables.tf

variable "region" {
  description = "Region AWS du labo"
  type        = string
  default     = "us-east-1"
}

variable "prefix" {
  description = "Prefixe de nommage des ressources du labo"
  type        = string
  default     = "labo"
}
