# ============================================================================
# TESTS: bucket_policies (sentencias de policy en variable separada)
# Sin AWS: todo con mock_provider. Requiere Terraform >= 1.7 (mock_provider).
# ============================================================================

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  client      = "acme"
  project     = "demo"
  environment = "dev"

  s3_buckets_config = {
    # Solo Force SSL (default) -> aws_s3_bucket_policy.force_ssl_only
    "assets" = {}

    # Force SSL + policy_statements -> aws_s3_bucket_policy.combined
    "data" = {
      policy_statements = [
        {
          sid     = "CustomRead"
          effect  = "Allow"
          actions = ["s3:GetObject"]
          principals = {
            type        = "AWS"
            identifiers = ["arn:aws:iam::123456789012:root"]
          }
        }
      ]
    }

    # Sin Force SSL y sin statements -> sin policy
    "plain" = {
      force_ssl = false
    }
  }
}

# ----------------------------------------------------------------------------
# (a) RETROCOMPATIBILIDAD: sin usar bucket_policies, mismo resultado que v1.0.6
# ----------------------------------------------------------------------------
run "retrocompat_without_bucket_policies" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_s3_bucket.this)) == toset(["assets", "data", "plain"])
    error_message = "Claves de aws_s3_bucket.this cambiaron"
  }

  assert {
    condition     = aws_s3_bucket.this["assets"].bucket == "acme-demo-dev-s3-assets" && aws_s3_bucket.this["data"].bucket == "acme-demo-dev-s3-data" && aws_s3_bucket.this["plain"].bucket == "acme-demo-dev-s3-plain"
    error_message = "Nombres físicos de bucket cambiaron"
  }

  assert {
    condition     = keys(aws_s3_bucket_policy.force_ssl_only) == ["assets"]
    error_message = "force_ssl_only debe contener solo 'assets'"
  }

  assert {
    condition     = keys(aws_s3_bucket_policy.combined) == ["data"]
    error_message = "combined debe contener solo 'data'"
  }

  assert {
    condition     = keys(data.aws_iam_policy_document.force_ssl) == ["assets", "data"]
    error_message = "Claves de data.force_ssl cambiaron"
  }

  assert {
    condition     = keys(data.aws_iam_policy_document.bucket_policy) == ["data"]
    error_message = "Claves de data.bucket_policy cambiaron"
  }

  assert {
    condition     = [for s in data.aws_iam_policy_document.bucket_policy["data"].statement : s.sid] == ["DenyInsecureConnections", "CustomRead"]
    error_message = "Sentencias de la policy combinada cambiaron (orden: Force SSL, luego policy_statements)"
  }
}

# ----------------------------------------------------------------------------
# (b) FUNCIONALIDAD NUEVA (command = apply con mock_provider: los ARN quedan conocidos)
# ----------------------------------------------------------------------------

# Bucket que solo tenía Force SSL pasa a la policy combinada
run "extra_statements_on_force_ssl_only_bucket" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "assets" = {
        statements = [
          {
            sid     = "AllowOac"
            effect  = "Allow"
            actions = ["s3:GetObject"]
            principals = {
              type        = "Service"
              identifiers = ["cloudfront.amazonaws.com"]
            }
            condition = [
              {
                test     = "StringEquals"
                variable = "AWS:SourceArn"
                values   = ["arn:aws:cloudfront::123456789012:distribution/EXAMPLE"]
              }
            ]
          }
        ]
      }
    }
  }

  assert {
    condition     = length(aws_s3_bucket_policy.force_ssl_only) == 0
    error_message = "force_ssl_only no debe tener 'assets' si hay sentencias en bucket_policies"
  }

  assert {
    condition     = toset(keys(aws_s3_bucket_policy.combined)) == toset(["assets", "data"])
    error_message = "combined debe contener 'assets' y 'data'"
  }

  assert {
    condition     = [for s in data.aws_iam_policy_document.bucket_policy["assets"].statement : s.sid] == ["DenyInsecureConnections", "AllowOac"]
    error_message = "La policy de 'assets' debe tener Force SSL y luego AllowOac"
  }

  # resources vacío -> ARN del bucket y ARN/*
  assert {
    condition     = length([for s in data.aws_iam_policy_document.bucket_policy["assets"].statement : s if s.sid == "AllowOac"][0].resources) == 2
    error_message = "resources vacío debe resolverse a bucket y bucket/*"
  }

  # No se tocan los buckets que no usan la variable
  assert {
    condition     = [for s in data.aws_iam_policy_document.bucket_policy["data"].statement : s.sid] == ["DenyInsecureConnections", "CustomRead"]
    error_message = "La policy de 'data' no debe cambiar"
  }
}

# Se combinan con policy_statements existentes
run "extra_statements_merge_with_policy_statements" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "data" = {
        statements = [
          {
            sid       = "ExtraDeny"
            effect    = "Deny"
            actions   = ["s3:DeleteObject"]
            resources = ["arn:aws:s3:::acme-demo-dev-s3-data/protected/*"]
            principals = {
              type        = "*"
              identifiers = ["*"]
            }
          }
        ]
      }
    }
  }

  assert {
    condition     = [for s in data.aws_iam_policy_document.bucket_policy["data"].statement : s.sid] == ["DenyInsecureConnections", "CustomRead", "ExtraDeny"]
    error_message = "Orden esperado: Force SSL, policy_statements, bucket_policies"
  }

  assert {
    condition     = [for s in data.aws_iam_policy_document.bucket_policy["data"].statement : s.resources if s.sid == "ExtraDeny"][0] == toset(["arn:aws:s3:::acme-demo-dev-s3-data/protected/*"])
    error_message = "resources explícito debe respetarse"
  }

  assert {
    condition     = keys(aws_s3_bucket_policy.force_ssl_only) == ["assets"]
    error_message = "'assets' sigue solo con Force SSL"
  }
}

# Bucket sin Force SSL ni policy_statements: la policy tiene solo las sentencias nuevas
run "extra_statements_without_force_ssl" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "plain" = {
        statements = [
          {
            sid     = "OnlyOne"
            effect  = "Allow"
            actions = ["s3:GetObject"]
            principals = {
              type        = "AWS"
              identifiers = ["arn:aws:iam::123456789012:root"]
            }
          }
        ]
      }
    }
  }

  assert {
    condition     = [for s in data.aws_iam_policy_document.bucket_policy["plain"].statement : s.sid] == ["OnlyOne"]
    error_message = "Sin force_ssl la policy debe tener solo las sentencias nuevas"
  }

  assert {
    condition     = contains(keys(aws_s3_bucket_policy.combined), "plain") && !contains(keys(aws_s3_bucket_policy.force_ssl_only), "plain")
    error_message = "'plain' debe ir a combined"
  }
}

# bucket_policies = null equivale a {} (nullable = false)
run "null_is_same_as_empty" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = null
  }

  assert {
    condition     = keys(aws_s3_bucket_policy.force_ssl_only) == ["assets"] && keys(aws_s3_bucket_policy.combined) == ["data"]
    error_message = "null debe comportarse como {}"
  }
}

# ----------------------------------------------------------------------------
# VALIDACIONES: nada declarado se descarta en silencio
# ----------------------------------------------------------------------------

run "reject_unknown_bucket_key" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "typo" = {
        statements = [
          {
            sid     = "Lost"
            effect  = "Allow"
            actions = ["s3:GetObject"]
          }
        ]
      }
    }
  }

  expect_failures = [data.aws_iam_policy_document.bucket_policy]
}

run "reject_invalid_effect" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "assets" = {
        statements = [
          {
            sid     = "Bad"
            effect  = "allow"
            actions = ["s3:GetObject"]
          }
        ]
      }
    }
  }

  expect_failures = [var.bucket_policies]
}

# Una entrada con lista vacía se rechaza (no se descarta en silencio), exista o no el bucket
run "reject_empty_statements_existing_bucket" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "assets" = { statements = [] }
    }
  }

  expect_failures = [var.bucket_policies]
}

run "reject_empty_statements_unknown_bucket" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    bucket_policies = {
      "typo" = { statements = [] }
    }
  }

  expect_failures = [var.bucket_policies]
}
