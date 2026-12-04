import os
from dataclasses import dataclass

from dotenv import load_dotenv

load_dotenv()

@dataclass(frozen=True)
class BusinessConfig:
    business_id: str
    business_name: str
    postgrest_url: str
    rag_collection: str


def get_business_config() -> BusinessConfig:
    required = [
        "BUSINESS_ID",
        "BUSINESS_NAME",
        "POSTGREST_URL",
    ]

    missing = [key for key in required if not os.getenv(key)]

    if missing:
        raise RuntimeError(
            f"Missing business configuration: {', '.join(missing)}"
        )

    return BusinessConfig(
        business_id=os.environ["BUSINESS_ID"],
        business_name=os.environ["BUSINESS_NAME"],
        postgrest_url=os.environ["POSTGREST_URL"].rstrip("/"),
        rag_collection=os.getenv(
            "RAG_COLLECTION",
            "default_business_policies",
        ),
    )