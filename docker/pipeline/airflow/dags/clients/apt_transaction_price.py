
import io
import os

import pandas
import requests
import boto3
from dotenv import load_dotenv

from model.request_param import RequestParam
from common.aws_service import AwsService


class AptTransactionPrice:

    def __init__(self, response: requests.Response):
        self._response = response
        self._aws_session = AwsService()

    def parsing_response(self) -> pandas.DataFrame:
        return pandas.read_xml(io.StringIO(self._response.text), xpath=".//item")

    def convert_df_to_parquet(self, df: pandas.DataFrame) -> io.BytesIO:
        return df.to_parquet(io.BytesIO())

    def store_data_to_s3(self, data: io.BytesIO):
        s3 = self._aws_session.get_s3()
        s3.put_object(
            Bucket="",
            Body=data.getvalue(),
            Key=""
        )


from common.api_client import Connector

if __name__ == "__main__":
    load_dotenv("../../app.env")
    _base_url = "https://apis.data.go.kr/1613000/RTMSDataSvcAptTrade/getRTMSDataSvcAptTrade"
    _service_key = os.getenv("PUBLIC_DATA_API_KEY로")

    _param = RequestParam(
        LAWD_CD="11110",
        DEAL_YMD="202407",
        serviceKey=_service_key,
        pageNo="1",
        numOfRows="10"
    )

    connector = Connector(_base_url, _param)
    client = AptTransactionPrice(connector.fetch_response())
    df = client.parsing_response()
    client.convert_df_to_parquet(df)

