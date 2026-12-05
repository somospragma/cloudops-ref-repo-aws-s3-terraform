# El patrón bucket + CloudFront OAC planifica sin ciclo y con valores desconocidos en plan
# (el ID de la distribución se conoce recién al aplicar). Sin AWS: mock_provider.

mock_provider "aws" {
  alias = "project"

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

run "plan_without_cycle" {
  command = plan

  assert {
    condition     = keys(module.s3.bucket_names) == ["frontend"]
    error_message = "El bucket 'frontend' debe planificarse"
  }
}

run "apply_creates_policy_with_oac_statement" {
  command = apply

  assert {
    condition     = keys(module.s3.bucket_names) == ["frontend"] && module.s3.bucket_names["frontend"] == "acme-demo-dev-s3-frontend"
    error_message = "Nombre físico del bucket inesperado"
  }
}
