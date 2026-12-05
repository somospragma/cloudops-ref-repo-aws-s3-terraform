# ============================================================================
# TRANSFORMACIONES SIMPLES Y NOMBRES DE RECURSOS
# ============================================================================

locals {
  # OBLIGATORIO: Generar nombres consistentes para buckets
  resource_names = {
    for k, v in var.s3_buckets_config : k => "${var.client}-${var.project}-${var.environment}-s3-${k}"
  }

  # Filtro simple: Buckets con logging habilitado
  buckets_with_logging = {
    for k, v in var.s3_buckets_config : k => v
    if v.enable_logging && v.log_bucket != null
  }

  # Filtro simple: Buckets con Object Lock habilitado
  buckets_with_object_lock = {
    for k, v in var.s3_buckets_config : k => v
    if v.object_lock_enabled
  }

  # Filtro simple: Buckets con Intelligent Tiering habilitado
  buckets_with_intelligent_tiering = {
    for k, v in var.s3_buckets_config : k => v
    if v.intelligent_tiering_enabled && v.intelligent_tiering_config != null
  }

  # Filtro simple: Buckets con Transfer Acceleration habilitado
  buckets_with_acceleration = {
    for k, v in var.s3_buckets_config : k => v
    if v.transfer_acceleration_enabled
  }

  # Sentencias adicionales de var.bucket_policies, por bucket.
  # Se derivan de una variable DISTINTA de s3_buckets_config a propósito: el bucket
  # no debe depender de ella (ver variables.tf, bucket_policies).
  # Las claves del for_each salen de las claves del mapa, sin filtrar por el largo de
  # statements: ese largo puede conocerse recién en el apply (p. ej. cond ? [...] : []).
  bucket_policy_extra_statements = {
    for k, v in var.bucket_policies : k => v.statements
  }

  # Buckets cuya policy se genera en aws_s3_bucket_policy.combined:
  # los que tienen policy_statements y/o una entrada en bucket_policies
  buckets_with_combined_policy = {
    for k, v in var.s3_buckets_config : k => v
    if length(v.policy_statements) > 0 || contains(keys(var.bucket_policies), k)
  }

  # Destinos del documento de policy combinada. Incluye las claves de bucket_policies
  # que no existen en s3_buckets_config (valor null) para que la precondición de
  # data.aws_iam_policy_document.bucket_policy las rechace con un mensaje claro.
  bucket_policy_targets = {
    for k in distinct(concat(keys(local.buckets_with_combined_policy), keys(var.bucket_policies))) :
    k => try(var.s3_buckets_config[k], null)
  }

  # Filtro simple: Buckets con lifecycle rules
  buckets_with_lifecycle = {
    for k, v in var.s3_buckets_config : k => v
    if length(v.lifecycle_rules) > 0
  }

  # Filtro simple: Buckets con CORS configurado
  buckets_with_cors = {
    for k, v in var.s3_buckets_config : k => v
    if length(v.cors_rules) > 0
  }

  # Filtro simple: Buckets con cualquier tipo de notificación (Lambda, SQS, SNS, EventBridge)
  buckets_with_notifications = {
    for k, v in var.s3_buckets_config : k => v
    if length(v.lambda_notifications) > 0 || length(v.sqs_notifications) > 0 || length(v.sns_notifications) > 0 || v.eventbridge_enabled
  }

  # Mapeo directo: ARNs de buckets (se calculará después de crear los recursos)
  bucket_arns = {
    for k, v in aws_s3_bucket.this : k => v.arn
  }
}
