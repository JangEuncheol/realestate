locals {
  pipeline_ssm_params = {
    # String
    AIRFLOW_IMAGE_NAME = {type = "String", value = "apache/airflow:3.4.0"}
    AIRFLOW_CORE_EXECUTOR = {type = "String", value = "LocalExecutor"}
    AIRFLOW_PROJ_DIR = {type = "String", value = "./airflow"}
    AIRFLOW_UID = {type = "String", value = "1000"}
    POSTGRES_USER = {type = "String", value = "airflow"}
    _AIRFLOW_WWW_USER_USERNAME = {type = "String", value = "airflow"}

    # SecureString
    FERNET_KEY = {type = "SecureString", value = var.ssm_fernet_key}
    POSTGRES_PASSWORD = {type = "SecureString", value = var.ssm_postgres_password}
    _AIRFLOW_WWW_USER_PASSWORD = {type = "SecureString", value = var.ssm_airflow_www_password}
  }

  dag_ssm_params = {
    S3_BUCKET_NAME = {type = "String", value = aws_s3_bucket.data.id}
    S3_DIR = {type = "String", value = var.apt_transaction_price_dir}
    PUBLIC_DATA_API_KEY = {type = "SecureString", value = var.ssm_public_data_api_key}
  }
}

resource "aws_ssm_parameter" "pipeline" {
  for_each = local.pipeline_ssm_params

  name = "/${var.project_name}/pipeline/${each.key}"
  type = each.value.type
  value = each.value.value
}

resource "aws_ssm_parameter" "dag" {
  for_each = local.dag_ssm_params

  name = "/${var.project_name}/pipeline/dags/${each.key}"
  type = each.value.type
  value = each.value.value
}