variable "project_name" {
  default = "realestate"
}

variable "aws_region" {
  default = "ap-northeast-2"
}

variable "s3_bucket_name" {
  default = "realestate-dataflow-raw"
}

variable "apt_transaction_price_dir" {
  default = "apt_transaction_price" 
}

variable "allowed_ssh_cidr" {
  default = "183.102.124.166/32"
}

variable "pipeline_instance_type" {
  default = "t3.medium"
}

variable "observability_instance_type" {
  default = "t3.small"
}

variable "deploy_branch" {
  default = "main"
}

variable "deploy_repo" {
  default = "https://github.com/JangEuncheol/realestate.git"
}

variable "ssm_fernet_key" {
  sensitive = true
}

variable "ssm_postgres_password" {
  sensitive = true
}

variable "ssm_airflow_www_password" {
  sensitive = true
}

variable "ssm_public_data_api_key" {
  sensitive = true
}

