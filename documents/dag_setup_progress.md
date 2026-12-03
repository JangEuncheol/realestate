# DAG 개발 진행상황

## 세션 목표

부동산 실거래가 수집 파이프라인의 신규 DAG 작성.

## 설계 결정사항

### DAG 구조: 분리 방식
- 수집 DAG(공공 API → S3)과 적재 DAG(S3 → PostgreSQL SoT)를 별도 DAG으로 분리.
- DAG 간 연결은 Airflow 3.x의 **Asset**(구 Dataset) 기반 트리거를 사용 예정.
- 이유: 수집/적재의 스케줄 성격이 다르고, 재실행 범위도 다름. 실무 패턴에 부합.

### 수집 주기와 백필
- 데이터 업데이트가 실시간이라 **매일 실행** (`@daily`, `catchup=False`).
- 과거 1개월 백필은 **DAG 자체를 날짜 파라미터 기반 멱등 DAG으로 설계**하고, `airflow dags backfill` CLI로 한 번 실행하는 방식.
- `catchup=True` 자동 밀어넣기는 실수 위험으로 사용하지 않음.

### 로컬 개발 환경과 AWS 자격증명
- Airflow는 로컬 맥미니의 Docker로 기동.
- 로컬에서 실제 AWS S3 호출이 필요하므로 자격증명 주입 필요.
- EC2용 IAM Role(`pipeline-role`)은 EC2에서만 assume 가능 → 로컬에선 사용 불가.
- 선택: **로컬 전용 IAM User를 AWS 콘솔에서 수동 생성** (테라폼 포함 안 함).
  - 이유: `terraform destroy`(옵션 없이)로 EC2 비용을 끄는 네 워크플로와 IaC 관리를 분리.
  - 트레이드오프: "모든 인프라를 IaC로"라는 서사가 살짝 깨짐. 포트폴리오에선 의도적 분리임을 README에 명시 예정.
  - 중장기: 테라폼을 네트워크/스토리지/컴퓨트 스택으로 분리하면 콘솔 User를 `terraform import`로 가져올 수 있음.

## 완료된 작업

### 1. Dockerfile 버그 수정
- `docker/pipeline/Dockerfile:5`의 `-no-cache-dir` → `--no-cache-dir` (하이픈 두 개).
- 기존엔 캐시 때문에 통과했을 수 있으나, 새 환경에서 빌드 시 실패하던 상태.

### 2. 로컬용 IAM User 발급 (AWS 콘솔)
- User 이름: `realestate-local-dev` (또는 유사)
- 권한: 데이터 버킷에 대한 `s3:PutObject`, `s3:GetObject`, `s3:ListBucket` (최소권한).
  - 테라폼의 `data.aws_iam_policy_document.s3_write`와 동일한 범위.
- Access Key 발급 완료. Secret은 로컬 `.env`에만 보관.

### 3. Airflow Connection을 환경변수로 주입
- `docker/pipeline/.env`에 `AIRFLOW_CONN_AWS_DEFAULT` 추가 (JSON 형식, Access Key/Secret/리전 포함).
  - 파일은 `.gitignore`에 포함되어 원격에 올라가지 않음.
- `docker/pipeline/.env.example`에 키만 추가 (값 비움).
- `docker/pipeline/docker-compose.yaml`의 `x-airflow-common.environment`에 한 줄 추가:
  ```
  AIRFLOW_CONN_AWS_DEFAULT: ${AIRFLOW_CONN_AWS_DEFAULT:-}
  ```
- `:-`(optional)로 둔 이유: EC2 배포 시 `.env`에 값이 없어도 compose 에러 안 나게 하고, 그 때는 boto3가 IMDS를 통해 Instance Profile 자격증명을 자동 획득하도록 함.

### 4. 로컬 Airflow 재기동 및 검증
- `docker compose up -d`로 전체 서비스 기동.
- 검증 명령:
  ```
  docker compose exec airflow-scheduler airflow connections get aws_default
  ```
- `aws_default` Connection이 정상 등록된 것을 확인.

## 다음 세션 작업

### 우선 작업: 수집 DAG 작성
- 파일: `docker/pipeline/airflow/dags/trade_ingest.py` (예정)
- 점진적 확장 방식:
  1. 1-task DAG로 뼈대 작성 (`fetch_api`만). 스케줄러가 DAG를 인식하는지 먼저 확인.
  2. `to_parquet` task 추가. `data_interval_start`를 받아 날짜 파라미터로 처리.
  3. `upload_s3` task 추가. `S3Hook(aws_conn_id="aws_default")` 사용.
- 파라미터: `schedule="@daily"`, `catchup=False`, `start_date` 적절히 설정.
- 멱등성: 같은 날짜로 재실행해도 결과 동일하도록 S3 경로를 날짜 파티션으로 설계.

### S3 경로 설계 (확정 필요)
- 추천 구조:
  ```
  s3://<bucket>/raw/trade/year=YYYY/month=MM/day=DD/trade.parquet
  ```
- 파티션 키: **수집일**(`data_interval_start`). 거래일 기준 재분배는 적재 단계에서 처리.
- Hive-style partitioning으로 Athena/Spark/DuckDB 자동 인식 가능.

### Provider 패키지 확인 필요
- `S3Hook` 사용 전에 컨테이너 내부에 `apache-airflow-providers-amazon`이 포함돼 있는지 확인:
  ```
  docker compose exec airflow-scheduler airflow providers list | grep amazon
  ```
- 없으면 `docker/pipeline/requirements.txt`에 추가 후 재빌드.

### 공공데이터 API 세부 정보
- 키는 이미 발급됨. 저장 방식 결정 필요:
  - 옵션 A: `.env`에 추가 → Airflow Variable 또는 환경변수로 주입
  - 옵션 B: SSM Parameter Store에 저장 (EC2 전환 시 동일 방식으로 쓸 수 있음)

### 적재 DAG (나중 단계)
- Asset 트리거 기반 설계: 수집 DAG이 생산한 Asset을 `schedule=[Asset(...)]`로 구독.
- PostgreSQL SoT 적재는 `INSERT ... ON CONFLICT DO UPDATE`로 멱등성 확보.

## 알려진 리팩터링 과제 (별도 이슈 권장)

1. **테라폼 스택 분리**
   - 현재 모든 리소스가 단일 state → `terraform destroy`가 S3 포함 전체를 지움.
   - `base/`(네트워크·스토리지·IAM)와 `compute/`(EC2)로 분리하면 EC2만 안전하게 켜고 끌 수 있음.
   - 분리 후 콘솔에서 만든 로컬 IAM User를 `terraform import`로 IaC에 편입 가능.

2. **docker-compose 환경 분리**
   - 지금은 단일 compose로 로컬·EC2 모두 커버 (환경변수 optional 방식).
   - 환경 간 차이가 늘어나면 `docker-compose.override.yaml` 또는 `docker-compose.prod.yaml` 도입 검토.

3. **EC2 IMDS hop limit**
   - EC2에서 컨테이너가 IMDS로 자격증명을 받으려면 `metadata_options.http_put_response_hop_limit = 2` 설정 필요.
   - 테라폼 `ec2.tf`에서 값 확인 필요.

## 참고 링크

- [Airflow Assets 공식 문서](https://airflow.apache.org/docs/apache-airflow/stable/authoring-and-scheduling/assets.html)
- [Airflow Connections from env vars](https://airflow.apache.org/docs/apache-airflow/stable/howto/connection.html#storing-connections-in-environment-variables)
- [Airflow Backfilling](https://airflow.apache.org/docs/apache-airflow/stable/core-concepts/dag-run.html#backfill)
- [boto3 Credentials 체인](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/credentials.html)
