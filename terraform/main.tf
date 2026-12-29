# main.tf — fournisseur et contexte
# Labo d'audit cloud AWS — infrastructure VOLONTAIREMENT vulnerable.
# A ne deployer que dans un compte AWS dedie, jamais en production.

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Projet = "audit-cloud-aws-labo"
      Usage  = "laboratoire-vulnerable-ne-pas-utiliser-en-prod"
    }
  }
}

data "aws_caller_identity" "current" {}
