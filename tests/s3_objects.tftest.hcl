# ============================================================================
# TESTS: s3_objects (objetos opcionales / semillas)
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
    "artifacts" = {}
    "assets"    = {}
  }
}

# (a) RETROCOMPATIBILIDAD: sin s3_objects no hay objetos y nada más cambia
run "retrocompat_without_objects" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = length(aws_s3_object.this) == 0 && length(aws_s3_object.seeded) == 0
    error_message = "Sin s3_objects no debe haber objetos"
  }
}

run "retrocompat_names_and_keys_unchanged" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_s3_bucket.this)) == toset(["artifacts", "assets"]) && aws_s3_bucket.this["artifacts"].bucket == "acme-demo-dev-s3-artifacts"
    error_message = "Claves y nombres de bucket cambiaron"
  }

  assert {
    condition     = toset(keys(aws_s3_bucket_policy.force_ssl_only)) == toset(["artifacts", "assets"]) && length(aws_s3_bucket_policy.combined) == 0
    error_message = "Policies cambiaron"
  }

  assert {
    condition     = output.s3_objects == {}
    error_message = "output s3_objects debe ser {} por defecto"
  }
}

# (b) FUNCIONALIDAD NUEVA
run "objects_managed_and_seeded" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "readme" = {
        bucket       = "assets"
        key          = "docs/README.txt"
        content      = "hola"
        content_type = "text/plain"
        tags         = { purpose = "demo" }
      }
      "bootstrap" = {
        bucket         = "artifacts"
        key            = "bootstrap/dummy.zip"
        source         = "dummy.zip"
        source_hash    = "d41d8cd98f00b204e9800998ecf8427e"
        ignore_changes = true
      }
      "blob" = {
        bucket         = "artifacts"
        key            = "bin/blob"
        content_base64 = "aGk="
      }
    }
  }

  assert {
    condition     = toset(keys(aws_s3_object.this)) == toset(["readme", "blob"]) && keys(aws_s3_object.seeded) == ["bootstrap"]
    error_message = "Particion gestionados/semilla incorrecta"
  }

  assert {
    condition     = aws_s3_object.this["readme"].bucket == aws_s3_bucket.this["assets"].id
    error_message = "Atributo incorrecto en objeto readme: 0"
  }

  assert {
    condition     = aws_s3_object.this["readme"].key == "docs/README.txt" && aws_s3_object.this["readme"].content == "hola"
    error_message = "Atributo incorrecto en objeto readme: 1"
  }

  assert {
    condition     = aws_s3_object.this["readme"].content_type == "text/plain"
    error_message = "Atributo incorrecto en objeto readme: 2"
  }

  assert {
    condition     = aws_s3_object.this["readme"].tags["purpose"] == "demo" && length(aws_s3_object.this["readme"].tags) == 1
    error_message = "Atributo incorrecto en objeto readme: 3"
  }

  assert {
    condition     = aws_s3_object.seeded["bootstrap"].bucket == aws_s3_bucket.this["artifacts"].id && aws_s3_object.seeded["bootstrap"].source == "dummy.zip" && aws_s3_object.seeded["bootstrap"].source_hash == "d41d8cd98f00b204e9800998ecf8427e"
    error_message = "Atributos del objeto 'bootstrap' incorrectos"
  }

  assert {
    condition     = aws_s3_object.this["blob"].content_base64 == "aGk="
    error_message = "content_base64 no se propagó"
  }

  assert {
    condition     = output.s3_objects["bootstrap"].key == "bootstrap/dummy.zip" && output.s3_objects["readme"].bucket == aws_s3_bucket.this["assets"].id
    error_message = "output s3_objects incorrecto"
  }
}

# Validaciones: nada declarado se descarta en silencio
run "reject_content_and_source" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "both" = { bucket = "assets", key = "a", content = "x", source = "f" }
    }
  }

  expect_failures = [var.s3_objects]
}

run "reject_no_payload" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "none" = { bucket = "assets", key = "a" }
    }
  }

  expect_failures = [var.s3_objects]
}

run "reject_unknown_bucket_managed" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "x" = { bucket = "typo", key = "a", content = "x" }
    }
  }

  expect_failures = [aws_s3_object.this]
}

run "reject_unknown_bucket_seeded" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "x" = { bucket = "typo", key = "a", content = "x", ignore_changes = true }
    }
  }

  expect_failures = [aws_s3_object.seeded]
}

# ignore_changes: el objeto semilla no revierte (ni actualiza) cambios posteriores; el gestionado sí.
# Los runs de un mismo archivo comparten estado.
run "seed_v1" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "managed" = { bucket = "assets", key = "m", content = "v1" }
      "seed"    = { bucket = "assets", key = "s", content = "v1", ignore_changes = true }
    }
  }
}

run "seed_v2_only_managed_changes" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "managed" = { bucket = "assets", key = "m", content = "v2" }
      "seed"    = { bucket = "assets", key = "s", content = "v2", ignore_changes = true }
    }
  }

  assert {
    condition     = aws_s3_object.this["managed"].content == "v2"
    error_message = "El objeto gestionado debe actualizarse"
  }

  assert {
    condition     = aws_s3_object.seeded["seed"].content == "v1"
    error_message = "El objeto semilla no debe actualizarse (ignore_changes)"
  }
}

# s3_objects = null equivale a {} (nullable = false)
run "null_is_same_as_empty" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = null
  }

  assert {
    condition     = output.s3_objects == {}
    error_message = "null debe comportarse como {}"
  }
}

# Cambiar ignore_changes en un objeto existente SIN bloque moved recrea el objeto
# (cambia de aws_s3_object.this a .seeded): el version_id (mock) cambia. Ver README.
run "flip_before" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "k" = { bucket = "assets", key = "flip", content = "v1" }
    }
  }
}

run "flip_without_moved_recreates" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    s3_objects = {
      "k" = { bucket = "assets", key = "flip", content = "v1", ignore_changes = true }
    }
  }

  assert {
    condition     = output.s3_objects["k"].version_id != run.flip_before.s3_objects["k"].version_id
    error_message = "Sin moved, cambiar ignore_changes debe recrear el objeto"
  }
}
