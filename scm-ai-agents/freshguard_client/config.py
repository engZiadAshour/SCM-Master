"""Settings for the FreshGuard client, loaded from environment / .env."""
from __future__ import annotations

import os
from dataclasses import dataclass

from dotenv import load_dotenv


@dataclass(frozen=True)
class Settings:
    base_url: str = "http://localhost:3000"
    timeout_s: float = 10.0
    max_retries: int = 2
    timezone: str = "Africa/Cairo"
    # Mirrors the backend: alert when defect_rate > threshold (strictly greater).
    defect_rate_threshold: float = 0.2
    # Backend creates defect_rate alerts only after this many inspections in a batch.
    min_sample_size: int = 50
    catalog_ttl_s: int = 300

    def __post_init__(self) -> None:
        if not 0 <= self.defect_rate_threshold <= 1:
            raise ValueError("DEFECT_RATE_THRESHOLD must be between 0 and 1")
        if self.min_sample_size < 1:
            raise ValueError("MIN_SAMPLE_SIZE must be >= 1")
        if self.max_retries < 0:
            raise ValueError("FRESHGUARD_MAX_RETRIES must be >= 0")

    @classmethod
    def from_env(cls) -> "Settings":
        load_dotenv()
        env = os.environ
        return cls(
            base_url=env.get("FRESHGUARD_BASE_URL", cls.base_url).rstrip("/"),
            timeout_s=float(env.get("FRESHGUARD_TIMEOUT_S", cls.timeout_s)),
            max_retries=int(env.get("FRESHGUARD_MAX_RETRIES", cls.max_retries)),
            timezone=env.get("APP_TIMEZONE", cls.timezone),
            defect_rate_threshold=float(env.get("DEFECT_RATE_THRESHOLD", cls.defect_rate_threshold)),
            min_sample_size=int(env.get("MIN_SAMPLE_SIZE", cls.min_sample_size)),
        )
