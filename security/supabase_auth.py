import os
from functools import lru_cache
from uuid import UUID

import jwt
from jwt import PyJWKClient
from jwt.exceptions import (
    InvalidTokenError,
    PyJWKClientConnectionError,
    PyJWKClientError,
)


class SupabaseAuthError(Exception):
    """The supplied access token is invalid."""


class SupabaseAuthUnavailable(Exception):
    """The Supabase JWKS endpoint is unavailable."""


def get_supabase_url() -> str:
    url = os.getenv("SUPABASE_URL")

    if not url:
        raise RuntimeError("SUPABASE_URL is not configured")

    return url.rstrip("/")


@lru_cache(maxsize=1)
def get_jwks_client() -> PyJWKClient:
    jwks_url = (
        f"{get_supabase_url()}/auth/v1/.well-known/jwks.json"
    )

    return PyJWKClient(
        jwks_url,
        cache_jwk_set=True,
        lifespan=600,
        timeout=5,
    )


def verify_supabase_token(token: str) -> str:
    issuer = f"{get_supabase_url()}/auth/v1"

    try:
        signing_key = get_jwks_client().get_signing_key_from_jwt(token)

        claims = jwt.decode(
            token,
            signing_key.key,
            algorithms=["ES256"],
            audience="authenticated",
            issuer=issuer,
            options={
                "require": ["exp", "iss", "sub", "aud"],
            },
        )

        if claims.get("role") != "authenticated":
            raise SupabaseAuthError("Invalid user role")

        user_id = UUID(claims["sub"])

        return str(user_id)

    except PyJWKClientConnectionError as exc:
        raise SupabaseAuthUnavailable() from exc

    except (InvalidTokenError, PyJWKClientError, ValueError, KeyError) as exc:
        raise SupabaseAuthError() from exc

    