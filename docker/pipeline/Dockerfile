ARG AIRFLOW_IMAGE_NAME=apache/airflow:3.4.0
FROM ${AIRFLOW_IMAGE_NAME}

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt
