locals {
  ec2_user_data_base = <<-END_OF_FILE
#!/bin/bash
apt-get update -y
apt-get install -y git awscli jq

# Docker + Compose plugin 설치 (공식 스크립트)
curl -fsSL https://get.docker.com | sh
systemctl enable docker
systemctl start docker
usermod -aG docker ubuntu

# Airflow 소스 가져오기
git clone --branch ${var.deploy_branch} ${var.deploy_repo} /opt/realestate-dataflow

aws ssm get-parameters-by-path \
    --region ${var.aws_region} \
    --path "/${var.project_name}/pipeline/" \
    --with-decryption \
    --query 'Parameters[*].{Name:Name,Value:Value}' \
    --output json \
    | jq -r '.[] | "\(.Name | split("/") | last)=\(.Value)"' \
    > /opt/realestate-dataflow/docker/pipeline/.env
chmod 600 /opt/realestate-dataflow/docker/pipeline/.env

aws ssm get-parameters-by-path \
    --region ${var.aws_region} \
    --path "/${var.project_name}/pipeline/dags/" \
    --with-decryption \
    --query 'Parameters[*].{Name:Name,Value:Value}' \
    --output json \
    | jq -r '.[] | "\(.Name | split("/") | last)=\(.Value)"' \
    > /opt/realestate-dataflow/docker/pipeline/app.env
chmod 600 /opt/realestate-dataflow/docker/pipeline/app.env

# Airflow 실행
cd /opt/realestate-dataflow/docker/pipeline
docker compose up -d --build

END_OF_FILE
}
