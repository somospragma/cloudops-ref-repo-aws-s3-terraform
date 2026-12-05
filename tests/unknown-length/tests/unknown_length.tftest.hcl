# Plan con el largo de statements desconocido: no debe fallar con "Invalid for_each argument".
# Sin AWS: mock_provider. Requiere Terraform >= 1.7.

mock_provider "aws" {
  alias = "project"

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

run "plan_with_unknown_statements_length" {
  command = plan

  assert {
    condition     = keys(module.s3.bucket_names) == ["frontend"]
    error_message = "El plan con largo desconocido debe funcionar"
  }
}
