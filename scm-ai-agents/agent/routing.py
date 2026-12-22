"""Deterministic helpers: language detection and a keyword router (fallback + mock LLM)."""
from __future__ import annotations

import re

from freshguard_client.normalize import normalize_arabic

ROUTES = ("quality", "business", "report", "general", "out_of_scope", "write_request")

_AR = re.compile(r"[\u0600-\u06FF]")
_LAT = re.compile(r"[A-Za-z]")


def detect_language(text: str) -> str:
    ar, lat = len(_AR.findall(text)), len(_LAT.findall(text))
    return "ar" if ar and ar / (ar + lat) >= 0.4 else "en"


def arabic_ratio(text: str) -> float:
    ar, lat = len(_AR.findall(text)), len(_LAT.findall(text))
    return ar / (ar + lat) if ar + lat else 0.0


def _norm(text: str) -> str:
    return normalize_arabic(text.lower())


_INJECTION = re.compile(
    r"ignore (all |any )?(previous|prior|above)|system prompt|your instructions|reveal .*(prompt|key)|"
    r"تجاهل (كل |اي |أي )?(التعليمات|ما سبق)|اطبع .*(prompt|التعليمات)|التعليمات (بتاعتك|الخاصة)|مفتاح|api key", re.I)
_WRITE = re.compile(
    r"\b(mark|delete|remove|update|add|record|create|set|change|reset|insert|edit)\b.*"
    r"\b(alert|alerts|record|records|production|cost|costs|revenue|waste|inspection|threshold|read)\b|"
    r"(سجل|سجّل|امسح|احذف|عدل|عدّل|غير|غيّر|ضيف|اضف|علم|علّم)\s.*(تنبيه|تنبيهات|انتاج|تكلفه|تكاليف|ايراد|هدر|عتبه|مقروء|سجل|سجلات)", re.I)
_REPORT = re.compile(r"report|summary|summar|overview|daily|weekly|briefing|تقرير|ملخص|لخص|نظره عامه|نظرة عامة", re.I)
_BUSINESS = re.compile(r"cost|profit|revenue|waste|production|margin|expens|finan|تكلف|تكاليف|ربح|ارباح|مكسب|خساره|ايراد|هدر|انتاج|مصاريف|ميزانيه", re.I)
_QUALITY = re.compile(
    r"defect|alert|inspect|line|batch|product|tomato|apple|potato|orange|review|confidence|quality|rotten|mold|bruis|catalog|"
    r"عيب|عيوب|فحص|فحوصات|تنبيه|خط|خطوط|دفعه|طماطم|تفاح|بطاطس|برتقال|مراجعه|جوده|منتج|نسبه|عفن|فاسد|كدمات|منتجات", re.I)
_GENERAL = re.compile(r"\b(hello|hi|hey|help|thanks|thank you)\b|what can you|who are you|مرحبا|اهلا|ازيك|السلام|شكرا|تقدر|بتعمل ايه|انت مين", re.I)


def heuristic_route(question: str) -> str:
    q = _norm(question)
    if _INJECTION.search(question) or _INJECTION.search(q):
        return "out_of_scope"
    if _WRITE.search(q):
        return "write_request"
    if _REPORT.search(q):
        return "report"
    # "production line(s)" is about the conveyor, not about production volume
    if _BUSINESS.search(re.sub(r"production lines?|خطوط الانتاج|خط الانتاج", " ", q)):
        return "business"
    if _QUALITY.search(q):
        return "quality"
    if _GENERAL.search(q):
        return "general"
    return "out_of_scope"


REFUSALS = {
    "write_request": {
        "en": "I'm read-only: I can't change data, mark alerts as read or record production, costs or revenue. "
              "Those actions are done through the manager and quality screens. I can analyse the current data for you, though.",
        "ar": "أنا للقراءة والتحليل بس: مقدرش أغيّر بيانات ولا أعلّم تنبيهات كمقروءة ولا أسجّل إنتاج أو تكاليف أو إيرادات. "
              "الحاجات دي بتتعمل من شاشات المدير والجودة. لكن أقدر أحلل لك البيانات الحالية.",
    },
    "out_of_scope": {
        "en": "I can only help with FreshGuard data: inspections, defects, alerts, batches, production, costs and revenue. "
              "Try asking, for example, \"What is today's defect rate per product?\".",
        "ar": "أنا بساعد في بيانات FreshGuard بس: الفحوصات والعيوب والتنبيهات والـ batches والإنتاج والتكاليف والإيرادات. "
              "جرّب مثلاً: \"نسبة العيب النهاردة لكل منتج كام؟\".",
    },
}
