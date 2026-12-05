# ============================================================================
# VARIABLES OBLIGATORIAS
# ============================================================================

variable "client" {
  description = "Nombre del cliente para recursos y etiquetado"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.client))
    error_message = "Client debe usar solo minúsculas, números y guiones."
  }

  validation {
    condition     = length(var.client) >= 3 && length(var.client) <= 20
    error_message = "Client debe tener entre 3 y 20 caracteres."
  }
}

variable "project" {
  description = "Nombre del proyecto para recursos y etiquetado"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.project))
    error_message = "Project debe usar solo minúsculas, números y guiones."
  }

  validation {
    condition     = length(var.project) >= 3 && length(var.project) <= 30
    error_message = "Project debe tener entre 3 y 30 caracteres."
  }
}

variable "environment" {
  description = "Entorno de despliegue (dev, qa, pdn, prod)"
  type        = string

  validation {
    condition     = contains(["dev", "qa", "pdn", "prod"], var.environment)
    error_message = "Environment debe ser: dev, qa, pdn, prod."
  }
}

# ============================================================================
# CONFIGURACIÓN PRINCIPAL DE BUCKETS S3
# ============================================================================

variable "s3_buckets_config" {
  description = "Configuración de múltiples buckets S3 con funcionalidades CORE"
  type = map(object({
    # Configuración básica
    force_destroy = optional(bool, false)

    # Cifrado (OBLIGATORIO por seguridad)
    encryption_enabled = optional(bool, true)
    encryption_type    = optional(string, "AES256") # AES256, KMS, DSSE-KMS
    kms_key_id         = optional(string, null)
    bucket_key_enabled = optional(bool, true)

    # Versionado
    versioning_enabled = optional(bool, true)
    mfa_delete_enabled = optional(bool, false)

    # Public Access Block (OBLIGATORIO por seguridad)
    block_public_access = optional(bool, true)

    # Políticas de seguridad
    force_ssl = optional(bool, true)
    policy_statements = optional(list(object({
      sid       = string
      effect    = string
      actions   = list(string)
      resources = optional(list(string), [])

      principals = optional(object({
        type        = string
        identifiers = list(string)
      }))

      condition = optional(list(object({
        test     = string
        variable = string
        values   = list(string)
      })), [])
    })), [])

    # Lifecycle Management básico
    lifecycle_rules = optional(list(object({
      id     = string
      status = string

      # Filtros
      prefix = optional(string, "")
      tags   = optional(map(string), {})

      # Transiciones
      transition_ia_days           = optional(number, null)
      transition_glacier_days      = optional(number, null)
      transition_deep_archive_days = optional(number, null)

      # Expiración
      expiration_days              = optional(number, null)
      expired_object_delete_marker = optional(bool, null)

      # Versiones no actuales
      noncurrent_version_transition_ia_days           = optional(number, null)
      noncurrent_version_transition_glacier_days      = optional(number, null)
      noncurrent_version_transition_deep_archive_days = optional(number, null)
      noncurrent_version_expiration_days              = optional(number, null)

      # Multipart uploads
      abort_incomplete_multipart_upload_days = optional(number, 7)
    })), [])

    # Access Logging
    enable_logging = optional(bool, false)
    log_bucket     = optional(string, null)
    log_prefix     = optional(string, "access-logs/")

    # Transfer Acceleration
    transfer_acceleration_enabled = optional(bool, false)

    # Ownership Controls
    object_ownership = optional(string, "BucketOwnerEnforced") # BucketOwnerEnforced, BucketOwnerPreferred, ObjectWriter

    # Object Lock (WORM compliance)
    object_lock_enabled = optional(bool, false)
    object_lock_configuration = optional(object({
      mode  = string # GOVERNANCE, COMPLIANCE
      days  = optional(number, null)
      years = optional(number, null)
    }), null)

    # Intelligent Tiering
    intelligent_tiering_enabled = optional(bool, false)
    intelligent_tiering_config = optional(object({
      name                     = string
      status                   = optional(string, "Enabled")
      prefix                   = optional(string, "")
      tags                     = optional(map(string), {})
      deep_archive_access_tier = optional(bool, false)
      archive_access_tier      = optional(bool, false)
    }), null)

    # CORS Configuration
    cors_rules = optional(list(object({
      id              = optional(string, null)
      allowed_headers = optional(list(string), ["*"])
      allowed_methods = list(string)
      allowed_origins = list(string)
      expose_headers  = optional(list(string), [])
      max_age_seconds = optional(number, 3600)
    })), [])

    # EventBridge Notifications
    eventbridge_enabled = optional(bool, false)

    # Lambda Notifications
    lambda_notifications = optional(list(object({
      id                  = optional(string, null)
      lambda_function_arn = string
      events              = list(string)
      filter_prefix       = optional(string, null)
      filter_suffix       = optional(string, null)
    })), [])

    # SQS Notifications
    sqs_notifications = optional(list(object({
      id            = optional(string, null)
      queue_arn     = string
      events        = list(string)
      filter_prefix = optional(string, null)
      filter_suffix = optional(string, null)
    })), [])

    # SNS Notifications
    sns_notifications = optional(list(object({
      id            = optional(string, null)
      topic_arn     = string
      events        = list(string)
      filter_prefix = optional(string, null)
      filter_suffix = optional(string, null)
    })), [])

    # Tags adicionales específicos del bucket
    additional_tags = optional(map(string), {})
  }))

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      v.encryption_enabled == true
    ])
    error_message = "Cifrado debe estar habilitado para todos los buckets por seguridad."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      v.block_public_access == true
    ])
    error_message = "Acceso público debe estar bloqueado por defecto para todos los buckets."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", k))
    ])
    error_message = "Las keys de bucket deben usar solo minúsculas, números y guiones."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      length(k) >= 3 && length(k) <= 20
    ])
    error_message = "Las keys de bucket deben tener entre 3 y 20 caracteres."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      contains(["AES256", "KMS", "DSSE-KMS"], v.encryption_type)
    ])
    error_message = "Encryption type debe ser: AES256, KMS, DSSE-KMS."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      contains(["BucketOwnerEnforced", "BucketOwnerPreferred", "ObjectWriter"], v.object_ownership)
    ])
    error_message = "Object ownership debe ser: BucketOwnerEnforced, BucketOwnerPreferred, ObjectWriter."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config :
      v.object_lock_configuration != null ? contains(["GOVERNANCE", "COMPLIANCE"], v.object_lock_configuration.mode) : true
    ])
    error_message = "Object lock mode debe ser: GOVERNANCE, COMPLIANCE."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config : alltrue([
        for rule in v.lifecycle_rules :
        # Solo UNO de expiration_days o expired_object_delete_marker puede tener valor
        # Ambos null es válido (no hay expiración)
        # Ambos con valor es inválido
        !(rule.expiration_days != null && rule.expired_object_delete_marker != null)
      ])
    ])
    error_message = "En una regla de lifecycle, solo uno de expiration_days o expired_object_delete_marker puede tener valor (no ambos). Ambos pueden ser null."
  }

  validation {
    condition = alltrue([
      for k, v in var.s3_buckets_config : alltrue([
        for rule in v.cors_rules : alltrue([
          for method in rule.allowed_methods :
          contains(["GET", "PUT", "POST", "DELETE", "HEAD"], method)
        ])
      ])
    ])
    error_message = "CORS allowed_methods solo acepta: GET, PUT, POST, DELETE, HEAD."
  }
}

# ============================================================================
# POLÍTICAS DE BUCKET ADICIONALES (VARIABLE SEPARADA)
# ============================================================================

variable "bucket_policies" {
  description = <<-EOT
    Sentencias de bucket policy adicionales por bucket (clave = clave del bucket en s3_buckets_config).
    Se combinan con Force SSL y con policy_statements en la policy del bucket.
    Es una variable separada de s3_buckets_config para que el bucket NO dependa de ella: permite que una
    sentencia referencie recursos que a su vez dependen del bucket (p. ej. el ARN de una distribución de
    CloudFront en la condición AWS:SourceArn de un OAC) sin formar un ciclo en el grafo de Terraform.
  EOT
  type = map(object({
    statements = list(object({
      sid       = string
      effect    = string
      actions   = list(string)
      resources = optional(list(string), [])

      principals = optional(object({
        type        = string
        identifiers = list(string)
      }))

      condition = optional(list(object({
        test     = string
        variable = string
        values   = list(string)
      })), [])
    }))
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for k, v in var.bucket_policies : alltrue([
        for s in v.statements : contains(["Allow", "Deny"], s.effect)
      ])
    ])
    error_message = "El effect de cada sentencia en bucket_policies debe ser: Allow, Deny."
  }

  validation {
    condition = alltrue([
      for k, v in var.bucket_policies : length(v.statements) > 0
    ])
    error_message = "Cada entrada de bucket_policies debe tener al menos una sentencia en statements (quitá la entrada si no hay nada que agregar)."
  }
}
