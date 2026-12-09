from model.request_param import RequestParam
import io
import os

from dotenv import load_dotenv
import pandas
import requests


class Connector:
    def __init__(self, base_url: str, param: RequestParam):
        self._base_url = base_url
        self._param = param

    def fetch_response(self) -> requests.Response:
        return requests.get(self._base_url, params=self._param.__dict__)

    def parsing_response(self, resp: requests.Response):
        df = pandas.read_xml(io.StringIO(resp.text), xpath=".//item")
        print(df.head())

if __name__ == '__main__':
    load_dotenv("/Users/howoocast/main/workspace/realestate-dataflow/.env")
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
    connector.parsing_response(connector.fetch_response())