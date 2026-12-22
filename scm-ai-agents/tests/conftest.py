"""A tiny fake FreshGuard backend (httpx.MockTransport) that mimics the real SQL semantics we rely on."""
from __future__ import annotations

import json
from datetime import datetime, timezone

import httpx
import pytest

from freshguard_client import FreshGuardClient, Settings, ToolRegistry
from freshguard_client.fake_backend import FakeBackend

NOW = datetime(2026, 12, 6, 10, 0, tzinfo=timezone.utc)  # 12:00 in Cairo (UTC+2)


def make_inspection(i, product="tomato", status="good", defect=None, line=1, at="2026-12-06T08:00:00.000Z", review=False):
    return {"id": i, "batch_id": 1, "product_type": product, "status": status, "confidence": 0.9,
            "defect_type": defect, "line_id": line, "image_path": None, "captured_at": at,
            "size_category": "medium", "needs_review": review, "model_version": "v1.0"}


@pytest.fixture
def backend():
    return FakeBackend()


@pytest.fixture
def settings():
    return Settings(max_retries=0)


@pytest.fixture
def client(backend, settings):
    c = FreshGuardClient(settings, transport=httpx.MockTransport(backend.handle))
    yield c
    c.close()


@pytest.fixture
def registry(client, settings):
    return ToolRegistry(client, settings, now_fn=lambda: NOW)
