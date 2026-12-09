from dataclasses import dataclass

@dataclass
class RequestParam:
    LAWD_CD: str #필수 지역코드
    DEAL_YMD: str #필수 계약월
    serviceKey: str #필수 서비스키
    pageNo: str = "1" #옵션 페이지번호
    numOfRows: str = "10" #옵션 페이지 당 결과 수

    def __post_init__(self):
        for k, v in self.__dict__.items():
            if not v:
                raise ValueError(f'{k} is required')