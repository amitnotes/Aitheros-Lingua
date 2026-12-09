"""Error envelope from the API contract: {code, message, request_id, retryable}."""
from __future__ import annotations

from dataclasses import dataclass


@dataclass
class ApiError(Exception):
    status: int
    code: str
    message: str
    retryable: bool = False


def invalid(message: str, code: str = "invalid_request") -> ApiError:
    return ApiError(400, code, message, False)


def unauthenticated(message: str = "missing or invalid bearer token") -> ApiError:
    return ApiError(401, "unauthenticated", message, False)


def conflict(message: str) -> ApiError:
    return ApiError(409, "conflict", message, False)


def disabled(feature: str) -> ApiError:
    return ApiError(403, "feature_disabled", f"feature '{feature}' is disabled in this build", False)
