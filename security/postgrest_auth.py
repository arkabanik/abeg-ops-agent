
import os
from datetime import datetime, timedelta, timezone

import jwt
from dotenv import load_dotenv

load_dotenv()

POSTGREST_TOKEN_TTL_SECONDS = 300
POSTGREST_JWT_ALGORITHM = "HS256"
POSTGREST_JWT_AUDIENCE = "abeg-postgrest"


def get_postgrest_jwt_secret() -> str:
    secret = os.getenv("POSTGREST_JWT_SECRET")

    if not secret:
        raise RuntimeError("POSTGREST_JWT_SECRET is not configured")

    if len(secret) < 32:
        raise RuntimeError(
            "POSTGREST_JWT_SECRET must contain at least 32 characters"
        )

    return secret


def create_postgrest_token(business_id: str) -> str:
    """Create a short-lived internal JWT for PostgREST."""

    if not business_id or not business_id.strip():
        raise ValueError("business_id is required")

    now = datetime.now(timezone.utc)

    claims = {
        "role": "authenticated",
        "business_id": business_id,
        "aud": POSTGREST_JWT_AUDIENCE,
        "iat": now,
        "exp": now + timedelta(seconds=POSTGREST_TOKEN_TTL_SECONDS),
    }

    return jwt.encode(
        claims,
        get_postgrest_jwt_secret(),
        algorithm=POSTGREST_JWT_ALGORITHM,
    )
