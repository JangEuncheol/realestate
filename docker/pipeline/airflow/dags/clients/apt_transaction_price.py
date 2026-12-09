
import io
import os
from model.request_param import RequestParam

import pandas
import requests
from dotenv import load_dotenv


class AptTransactionPrice:

    def __init__(self, response: requests.Response):
        self._response = response

    def parsing_response(self):
        return pandas.read_xml(io.StringIO(self._response.text), xpath=".//item")

    def convert_df_to_parquet(self, df: pandas.DataFrame):
        print(df.to_parquet())

from common.api_client import Connector

if __name__ == "__main__":
    load_dotenv("../../app.env")
    _base_url = "https://apis.data.go.kr/1613000/RTMSDataSvcAptTrade/getRTMSDataSvcAptTrade"
    _service_key = os.getenv("API_SERVICE_KEY")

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

