import boto3


class AwsService:
    def __init__(self):
        self._session = boto3.Session()

    def get_session(self):
        return boto3.Session(
            aws_access_key_id="",
            aws_secret_access_key=""
        )        

    def get_s3(self, session: boto3.Session):
        return session.client(service_name="s3")
