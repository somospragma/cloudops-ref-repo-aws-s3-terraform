terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  alias  = "project"
  region = "us-east-1"
}

variable "ignore_changes" {
  type = bool
}

module "s3" {
  source = "../../../"

  providers = {
    aws.project = aws.project
  }

  client      = "acme"
  project     = "demo"
  environment = "dev"

  s3_buckets_config = {
    "artifacts" = {}
  }

  s3_objects = {
    "bootstrap" = {
      bucket         = "artifacts"
      key            = "bootstrap/dummy.zip"
      content        = "placeholder"
      ignore_changes = var.ignore_changes
    }
  }
}

output "version_id" {
  value = module.s3.s3_objects["bootstrap"].version_id
}

# Se agrega JUNTO con el cambio de ignore_changes (si el objeto "from" sigue declarado,
# Terraform rechaza el bloque). Luego de aplicar se puede quitar.
moved {
  from = module.s3.aws_s3_object.seeded["bootstrap"]
  to   = module.s3.aws_s3_object.this["bootstrap"]
}
