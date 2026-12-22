"""Normalise user-facing names (Arabic / mixed case) to the values stored in the backend.

The backend matches product_type with a case-sensitive SQL '=', so 'Tomato' and
'طماطم' both return zero rows. The maps below are a *seed* — replace them with the
real label list from the CV team (or the future /internal/meta endpoint).
"""
from __future__ import annotations

import difflib
import re

_DIACRITICS = re.compile(r"[\u064B-\u0652\u0640]")


def normalize_arabic(text: str) -> str:
    t = _DIACRITICS.sub("", text)
    for src, dst in (("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ى", "ي"), ("ة", "ه")):
        t = t.replace(src, dst)
    return t


def _key(text: str) -> str:
    t = normalize_arabic(text.strip().lower())
    t = re.sub(r"\s+", " ", t)
    if t.startswith("ال") and len(t) > 3:
        t = t[2:]
    return t


_PRODUCT_AR = {
    "طماطم": "tomato", "طماطة": "tomato", "بندورة": "tomato",
    "تفاح": "apple", "بطاطس": "potato", "بطاطا": "potato",
    "موز": "banana", "برتقال": "orange", "خيار": "cucumber", "جزر": "carrot",
    "فلفل": "pepper", "بصل": "onion", "ليمون": "lemon", "مانجو": "mango",
    "عنب": "grapes", "فراولة": "strawberry",
}
# Real labels seen from the CV simulator: rotten, mold, bruised. Ambiguous Arabic words
# (e.g. "متعفن", which can mean rotten OR moldy) are deliberately NOT mapped: the LLM should
# translate them using the labels from get_catalog.
_DEFECT_AR = {
    "عفن": "mold", "فطريات": "mold", "فطر": "mold",
    "فاسد": "rotten", "تالف": "rotten", "معطوب": "rotten", "بايظ": "rotten",
    "كدمة": "bruised", "كدمات": "bruised", "مكدوم": "bruised", "مضروب": "bruised",
}
PRODUCT_MAP = {_key(k): v for k, v in _PRODUCT_AR.items()}
DEFECT_MAP = {_key(k): v for k, v in _DEFECT_AR.items()}


def _normalize(value: str | None, mapping: dict[str, str]) -> str | None:
    if value is None:
        return None
    k = _key(value)
    if not k:
        return None
    return mapping.get(k, k)


def normalize_product(value: str | None) -> str | None:
    return _normalize(value, PRODUCT_MAP)


def normalize_defect_type(value: str | None) -> str | None:
    return _normalize(value, DEFECT_MAP)


def closest(value: str, known: list[str], n: int = 3) -> list[str]:
    """Suggest near matches for a value that is not in the known list."""
    return difflib.get_close_matches(value, known, n=n, cutoff=0.6)
