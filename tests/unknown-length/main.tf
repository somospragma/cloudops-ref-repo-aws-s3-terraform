# ============================================================================
# CASO: el LARGO de statements se conoce recién en el apply
# ============================================================================
# bucket_policies existe para recibir valores de otros recursos; un consumidor puede
# armar la lista con `cond ? [...] : []` o con un `for` sobre una colección calculada.
# Las claves del for_each del módulo salen de keys(var.bucket_policies), no del largo
# de statements, así que el plan no falla con "Invalid for_each argument".
# Config válida (no es un contraejemplo): se ejercita con `terraform test` en tests/.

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

# Valor desconocido en plan (timestamp() se evalúa en el apply)
resource "terraform_data" "toggle" {
  input = [timestamp()]
}

module "s3" {
  source = "../../"

  providers = {
    aws.project = aws.project
  }

  client      = "acme"
  project     = "demo"
  environment = "dev"

  s3_buckets_config = {
    "frontend" = {}
  }

  bucket_policies = {
    "frontend" = {
      # largo desconocido en plan: 0 o 1 elementos según un valor calculado
      statements = [
        for v in terraform_data.toggle.output : {
          sid       = "AllowRead"
          effect    = "Allow"
          actions   = ["s3:GetObject"]
          resources = ["${module.s3.bucket_arns["frontend"]}/*"]
          principals = {
            type        = "AWS"
            identifiers = ["arn:aws:iam::123456789012:root"]
          }
        }
      ]
    }
  }
}
