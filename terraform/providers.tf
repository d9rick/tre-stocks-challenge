# terraform/providers.tf
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region  = "us-east-2"
  profile = "pennymac"

  default_tags {
    tags = {
      Project   = "tre-stocks-challenge"
      ManagedBy = "Terraform"
    }
  }
}
