# ============================================================================
# EJEMPLO: BUCKET + CLOUDFRONT OAC SIN CICLO (bucket_policies)
# ============================================================================
# La distribución de CloudFront necesita el dominio del bucket (origen) y la policy
# del bucket necesita el ARN de la distribución (condición AWS:SourceArn del OAC).
# Si esa sentencia viajara en s3_buckets_config.policy_statements, el bucket dependería
# de la distribución y la distribución del bucket: "Error: Cycle".
# Con bucket_policies (variable separada) el bucket no depende de la distribución.
#
# Para no depender de CloudFront, la distribución se simula con terraform_data.
# En un caso real reemplazar por aws_cloudfront_distribution y su .arn.
# Contraejemplo (forma anterior, forma el ciclo): cycle-legacy.tf.txt

terraform {
  required_version = ">= 1.4"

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

  # Variable separada: solo la consume la policy, no el bucket
  bucket_policies = {
    "frontend" = {
      statements = [
        {
          sid       = "AllowCloudFrontOac"
          effect    = "Allow"
          actions   = ["s3:GetObject"]
          resources = ["${module.s3.bucket_arns["frontend"]}/*"]

          principals = {
            type        = "Service"
            identifiers = ["cloudfront.amazonaws.com"]
          }

          condition = [
            {
              test     = "StringEquals"
              variable = "AWS:SourceArn"
              values   = [local.distribution_arn]
            }
          ]
        }
      ]
    }
  }
}

# Simula aws_cloudfront_distribution: depende del dominio del bucket
resource "terraform_data" "distribution" {
  input = module.s3.bucket_regional_domain_names["frontend"]
}

locals {
  distribution_arn = "arn:aws:cloudfront::123456789012:distribution/${terraform_data.distribution.id}"
}

output "distribution_arn" {
  description = "ARN (simulado) de la distribución"
  value       = local.distribution_arn
}
