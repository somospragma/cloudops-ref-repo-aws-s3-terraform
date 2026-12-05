# ============================================================================
# CAMBIAR ignore_changes DE UN OBJETO EXISTENTE: sin recrearlo, con bloque `moved`
# ============================================================================
# Cambiar ignore_changes mueve el objeto entre aws_s3_object.this y aws_s3_object.seeded.
# El bloque `moved` va en el root del CONSUMIDOR y se agrega junto con el cambio
# (en moved/after-*). Cada par de runs comparte estado con state_key (Terraform >= 1.9).
# El version_id del mock es aleatorio en cada creación: si se conserva, no hubo recreación.
# Sin AWS: mock_provider.

mock_provider "aws" {
  alias = "project"

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

run "to_seeded_before" {
  command   = apply
  state_key = "to_seeded"

  module {
    source = "./tests/moved/before"
  }

  variables {
    ignore_changes = false
  }
}

run "to_seeded_after_with_moved" {
  command   = apply
  state_key = "to_seeded"

  module {
    source = "./tests/moved/after-to-seeded"
  }

  variables {
    ignore_changes = true
  }

  assert {
    condition     = output.version_id == run.to_seeded_before.version_id
    error_message = "Con moved (this -> seeded) el objeto no debe recrearse"
  }
}

run "to_managed_before" {
  command   = apply
  state_key = "to_managed"

  module {
    source = "./tests/moved/before"
  }

  variables {
    ignore_changes = true
  }
}

run "to_managed_after_with_moved" {
  command   = apply
  state_key = "to_managed"

  module {
    source = "./tests/moved/after-to-managed"
  }

  variables {
    ignore_changes = false
  }

  assert {
    condition     = output.version_id == run.to_managed_before.version_id
    error_message = "Con moved (seeded -> this) el objeto no debe recrearse"
  }
}
