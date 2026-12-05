# Changelog

Todos los cambios notables a este módulo serán documentados en este archivo.

El formato está basado en [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
y este proyecto adhiere a [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.0] - Propuesto

### Added
- Variable opcional `s3_objects` (default `{}`) para crear objetos S3 pequeños ("semillas"/placeholders): `bucket` (clave de `s3_buckets_config`), `key`, uno de `content` / `content_base64` / `source`, `content_type`, `source_hash`, `tags` e `ignore_changes`
- Recursos `aws_s3_object.this` (gestionados) y `aws_s3_object.seeded` (`ignore_changes = true`: no revierten cambios posteriores del contenido)
- Output `s3_objects` (bucket, key y version_id de cada objeto)
- `nullable = false` en `s3_objects` (`null` equivale a `{}`)
- Documentado cómo cambiar `ignore_changes` de un objeto existente sin recrearlo (bloque `moved` en el root del consumidor) y probado con `tests/moved.tftest.hcl`
- Validación de que cada objeto defina exactamente un origen de contenido, y precondición que rechaza buckets inexistentes en `s3_buckets_config`
- `tests/s3_objects.tftest.hcl` (`terraform test` con `mock_provider`)

### Compatibilidad
- Sin cambios para quien no usa `s3_objects`: no se crea ningún recurso nuevo, mismas direcciones y mismos atributos
- Se agrega el output `s3_objects` (vale `{}` si no se usa la variable)
- No cambian `required_version` ni la versión mínima del provider (`content`, `content_base64`, `source`, `source_hash` y `content_type` existen en `aws_s3_object` en el provider v5.0.0, verificado leyendo su código; no se probó contra AWS)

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
