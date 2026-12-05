# Changelog

Todos los cambios notables a este módulo serán documentados en este archivo.

El formato está basado en [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
y este proyecto adhiere a [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - Propuesto

### Added
- Variable opcional `bucket_policies` (default `{}`) para agregar sentencias de bucket policy por bucket (clave = clave de `s3_buckets_config`) fuera de `s3_buckets_config`. Solo la consume la policy, no el bucket, por lo que permite referenciar recursos que dependen del bucket (p. ej. ARN de una distribución de CloudFront en un OAC) sin ciclo en el grafo
- Precondición que rechaza claves de `bucket_policies` inexistentes en `s3_buckets_config`, validación de `effect` (`Allow`/`Deny`) y de que cada entrada tenga al menos una sentencia; `nullable = false` (`null` equivale a `{}`)
- Las claves de `for_each` salen de `keys(var.bucket_policies)`, no del largo de `statements`: una lista con largo desconocido en plan no rompe el plan
- `examples/cloudfront-oac/` (patrón sin ciclo), `examples/cloudfront-oac/cycle-legacy.tf.txt` (reproduce el ciclo con la forma anterior; `.txt` para no romper un `validate` recursivo), `tests/bucket_policies.tftest.hcl` y `tests/unknown-length/` (`terraform test` con `mock_provider`)

### Changed
- Se eliminó el local interno `buckets_with_policies` (quedó sin uso; no es un output ni una variable)

### Compatibilidad
- Sin cambios para quien no usa `bucket_policies`: mismos recursos, mismas claves de `for_each` y mismas sentencias en las policies (verificado con las mismas aserciones contra `upstream/main`)
- Un bucket que solo tenía Force SSL pasa de `aws_s3_bucket_policy.force_ssl_only` a `aws_s3_bucket_policy.combined` únicamente si se le agregan sentencias en `bucket_policies`
- No cambian `required_version` ni la versión mínima del provider

## [Unreleased]

### Added
- Soporte para notificaciones SQS (`sqs_notifications`) en eventos S3
- Soporte para notificaciones SNS (`sns_notifications`) en eventos S3
- Soporte para notificaciones EventBridge (`eventbridge_enabled`) en eventos S3
- Recurso unificado `aws_s3_bucket_notification.this` que combina Lambda, SQS, SNS y EventBridge
- Output unificado `buckets_with_notifications` con detalles de los cuatro tipos
- Ejemplos de uso con SQS, SNS y EventBridge en README y samples
- Documentación de permisos requeridos para SQS (Queue Policy) y SNS (Topic Policy)
- Notas sobre permisos KMS cuando SQS/SNS usan cifrado
- Documentación de EventBridge: uso, ventajas y ejemplo con reglas EventBridge

### Changed
- Recurso `aws_s3_bucket_notification.lambda` renombrado a `aws_s3_bucket_notification.this`
- Local `buckets_with_lambda_notifications` reemplazado por `buckets_with_notifications`
- Sección de documentación "Lambda Notifications" ampliada a "Event Notifications"
- Filtro `buckets_with_notifications` incluye ahora buckets con EventBridge habilitado

### Removed
- Output `buckets_with_lambda_notifications` (reemplazado por `buckets_with_notifications`) — **BREAKING CHANGE**

## [1.0.0] - 2025-08-05

### Added
- Implementación inicial del módulo CORE de múltiples buckets S3
- Configuración de múltiples buckets S3 con naming automático
- Cifrado configurable (AES256/KMS/DSSE-KMS) con validaciones obligatorias
- Versionado granular con soporte para MFA Delete opcional
- Public Access Block configurable (habilitado por defecto por seguridad)
- Políticas dinámicas con force SSL automático
- Lifecycle Management básico con transiciones IA/Glacier/Deep Archive
- Access Logging configurable con prefijos personalizados
- Transfer Acceleration opcional
- Ownership Controls con opciones BucketOwnerEnforced/BucketOwnerPreferred/ObjectWriter
- Object Lock (WORM compliance) opcional con modos GOVERNANCE/COMPLIANCE
- Intelligent Tiering automático opcional con configuración avanzada
- Bucket Key optimization para reducir costos de KMS
- Tags obligatorios y additional_tags personalizables
- Validaciones de seguridad obligatorias (cifrado y bloqueo de acceso público)
- Convenciones de nomenclatura automáticas: {client}-{project}-{environment}-s3-{key}
- Outputs descriptivos con información completa de buckets creados
- Ejemplos de uso básico y avanzado
- Documentación completa con README.md estructurado

### Changed
- N/A

### Deprecated
- N/A

### Removed
- N/A

### Fixed
- N/A

### Security
- Cifrado habilitado por defecto para todos los buckets
- Bloqueo de acceso público implementado por defecto
- Force SSL/TLS obligatorio para todas las conexiones
- Validaciones de variables para prevenir configuraciones inseguras
- Políticas de menor privilegio aplicadas automáticamente
- Abort incomplete multipart uploads configurado por defecto (7 días)
