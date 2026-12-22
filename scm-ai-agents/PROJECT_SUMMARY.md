# ملخص مشروع FreshGuard AI Agents (`scm-ai-agents`)

هذا الملف يلخّص كل ما تم بناؤه وتنفيذه في طبقة الذكاء الاصطناعي (AI Layer) الخاصة بمشروع **FreshGuard** من البداية للنهاية، بالإضافة إلى رسالة جاهزة للمشاركة مع التيم.

---

## أولاً: نظرة شاملة على المشروع من البداية للنهاية

المشروع يضيف طبقة **AI Agents + Realtime Gateway + Live Dashboard** فوق الـ Backend الخاص بـ FreshGuard (Express + SQLite):

### 1. طبقة الاتصال بالـ Backend والأدوات (`freshguard_client/`)
- **API Client للقراءة فقط (`client.py`):** يتصل بـ FreshGuard API عبر HTTP مع validation للبيانات باستخدام Pydantic (`models.py`)، والتسجيل الآمن للتفاعلات في `agent_logs` فقط من خلال الكود (وليس باختيار الموديل).
- **11 أداة تحليلية (`tools.py`):** تغطي فحوصات الجودة، نسب العيوب، مقارنة المنتجات وخطوط الإنتاج، توزيع أنواع العيوب، الـ batches الحالية، التنبيهات، قائمة المراجعة، ملخص الإنتاج والتكاليف والإيرادات والأرباح، والاتجاهات الزمنية (`trends`).
- **توحيد الوقت واللغة (`time_utils.py`, `normalize.py`):** تحويل فترات مثل "النهاردة / امبارح / آخر 7 أيام" بتوقيت القاهرة (`Africa/Cairo`) إلى حدود UTC، وتوحيد أسماء المنتجات وأنواع العيوب بالعربي والإنجليزي.
- **حسابات دقيقة وتحذيرات العينة الصغيرة:** جميع النسب والمعدلات تُحسب برمجياً داخل الأدوات مع تنبيه تلقائي عند صغر حجم العينة (`MIN_SAMPLE_SIZE`).

### 2. طبقة الـ AI Agent (`agent/`)
- **LangGraph Pipeline (`graph.py`):**
  1. **Router (`routing.py`):** يوجّه السؤال تلقائياً إلى (`quality` / `business` / `report` / `general` / `write_request` / `out_of_scope`) مع حواجز حتمية لحماية الـ system prompt ومنع أي طلبات تعديل بيانات.
  2. **Specialists:** وكلاء متخصصون (`Quality`, `Business`, `Report`) لكلٍ منهم أدواته المحددة وحد أقصى لعدد خطوات الاستدعاء (`max_tool_rounds`, `max_tool_calls`).
  3. **Validator (`validator.py`):** يراجع مسودة الإجابة قبل عرضها ويتأكد أن كل رقم مطابق لنتائج الأدوات أو مدخلات المستخدم، وأن تحذيرات العينة الصغيرة مذكورة، ويرفض أي ادعاء بتنفيذ كتابة أو تعديل.
  4. **Repair Pass:** محاولة تصحيح تلقائية واحدة بالاعتماد على الأدلة المجمّعة من الأدوات، وفي حال بقاء أي رقم غير موثّق يظهر تنبيه واضح للمستخدم (`verified: false`).
- **طبقة الـ LLM (`llm.py`, `config.py`, `diagnostics.py`):**
  - تدعم التشغيل على OpenAI (`gpt-6-luna` للـ fast routing/general و`gpt-6-sol` للـ tool-calling specialists) مع دعم `MockLLM` للتشغيل بدون API key.
  - إدارة مرنة لإعدادات `.env` (بما فيها `OPENAI_BASE_URL` الاختياري) ودعم تمرير `reasoning_effort="none"` تلقائياً مع الأدوات للموديلات التي تتطلبه، مع أداة فحص وتشخيص جاهزة (`scripts/check_openai.py`).
- **واجهة CLI (`cli.py`) وإدارة الجلسات (`memory.py`):** لتشغيل المساعد مباشرة من الـ terminal مع حفظ سياق المحادثة.

### 3. الـ Gateway والـ Dashboard اللحظي (`gateway/`)
- **FastAPI Server (`app.py`):** يوفر streaming لردود الشات عبر `POST /api/chat` مع rate limiting وحساب استهلاك التوكنز والتكلفة وزمن الاستجابة، بالإضافة إلى `/api/health` و`/api/state` و`/api/stream`.
- **Realtime Poller & SSE (`poller.py`, `events.py`):** يسحب التحديثات من الـ Backend كل ثانيتين، يحسب الفروقات، ويبث أحداث `snapshot`, `state`, `feed`, `alerts`, `backend` عبر Server-Sent Events مع إعادة مزامنة دورية كل 30 ثانية.
- **لوحة التحكم (`static/index.html`):** واجهة تفاعلية تدعم العربية (RTL) والإنجليزية والوضع الليلي/النهاري، وتعرض مؤشرات الأداء (KPIs)، رسم بياني لنسبة العيوب مع حد التنبيه، توزيع المنتجات والخطوط وأنواع العيوب، feed مباشر، مركز التنبيهات، وشات ذكي يعرض الأدوات المستخدمة وشارة التوثيق `✓ verified`.

### 4. التقييم والاختبارات والسكربتات (`eval/`, `tests/`, `scripts/`)
- **مجموعة اختبارات شاملة (`tests/`):** 116 اختباراً تغطي تطبيع البيانات، التوقيت، الأدوات، الـ Validator، الـ Routing، الـ Agent Graph، الـ LLM، والـ Gateway (`116 passed`).
- **نظام تقييم آلي (`eval/run_eval.py`):** 40 سؤالاً (20 عربي + 20 إنجليزي) تتحقق من دقة التوجيه، استدعاء الأدوات الصحيحة، توثيق الأرقام، لغة الرد، ومنع تسرب التعليمات.
- **سكربتات مساعدة (`scripts/`):** `mock_backend.py`، `seed_demo.py`، `smoke_test.py`، و`check_openai.py`.

---

## ثانياً: رسالة شاملة للتيم (تُنسخ مباشرة)

### النسخة العربية (واتساب / سلاك / تيم ميتينج)

> السلام عليكم يا شباب، ده ملخص كامل للشغل اللي اتنفذ في جزء الـ AI Agents الخاص بمشروع **FreshGuard** (`scm-ai-agents`) من البداية لحد الحالة الحالية الجاهزة للتشغيل:
>
> **1. طبقة التكامل مع الـ Backend (`freshguard_client`):**
> - بنينا API Client للـ Express Backend (للقراءة فقط) مع Validation كامل بالـ Pydantic.
> - جهّزنا 11 أداة تحليلية للـ Agent بتغطي: الإحصائيات العامة، نسب العيوب بالمنتج والخط والفترة، تفصيل أنواع العيوب، الفحوصات، الـ Batch الحالي، التنبيهات، قائمة المراجعة، وملخصات الإنتاج والتكاليف والإيرادات والأرباح والـ Trends.
> - عملنا توحيد لأسماء المنتجات وأنواع العيوب بالعربي والإنجليزي، وتحويل الفترات الزمنية بتوقيت القاهرة (`Africa/Cairo`) إلى UTC، مع حساب كل النسب برمجياً جوا الأدوات وإضافة تحذيرات تلقائية لما العينة تكون صغيرة.
>
> **2. نظام الـ AI Agent باستخدام LangGraph + OpenAI (`agent`):**
> - **Router (`gpt-6-luna`):** يصنّف سؤال المستخدم تلقائياً (`quality`, `business`, `report`, `general`, `write_request`, `out_of_scope`) مع حواجز حماية لمنع أي محاولات تعديل بيانات أو استخراج تعليمات النظام.
> - **Specialists (`gpt-6-sol`):** وكلاء متخصصون بمهام محددة وحدود مضبوطة لعدد استدعاءات الأدوات، مع دعم كامل للردود بالعربي والإنجليزي ودعم وضع `MockLLM` للتجربة بدون API Key.
> - **Validator + Repair:** طبقة تحقق بتراجع كل رقم في إجابة الموديل وتقارنه ببيانات الأدوات، وبتعمل محاولة تصحيح تلقائية لو في رقم غير مطابق عشان الإجابة تطلع موثّقة (`verified`).
> - **CLI & Diagnostics:** واجهة سطر أوامر لتشغيل الـ Agent مباشرة، وسكربت `scripts/check_openai.py` لفحص الاتصال والموديلات قبل التشغيل.
>
> **3. الـ Realtime Gateway والـ Dashboard (`gateway`):**
> - سيرفر FastAPI بيربط مع الـ Backend، وبيسحب التحديثات كل ثانيتين، ويبثها لحظياً عبر **SSE** مع إعادة مزامنة دورية.
> - Endpoint شات `/api/chat` بيدعم الـ Streaming، سجل الجلسات، Rate Limiting، وحساب التوكنز والتكلفة وزمن الاستجابة.
> - Dashboard متكامل بيدعم العربي (RTL) والإنجليزي والـ Dark/Light Mode: يعرض KPIs لحظية، رسم بياني لنسب العيوب مع حد التنبيه، تفاصيل المنتجات والخطوط وأنواع العيوب، Live Feed، مركز تنبيهات، وشات تفاعلي بيوضح الأدوات المستخدمة وشارة التوثيق.
>
> **4. الاختبارات والتقييم (`tests`, `eval`, `scripts`):**
> - تم بناء 116 Unit & Integration Test شغالة وتمر بالكامل (`116 passed`).
> - تم تجهيز Eval من 40 سؤال (20 عربي و20 إنجليزي) لقياس جودة التوجيه، الأدوات، التوثيق، ولغة الرد.
> - تم اختبار النظام عملياً على الـ Backend الفعلي وموديلات OpenAI (`gpt-6-luna` و`gpt-6-sol`) في أسئلة تقارير وجودة بالعربي والإنجليزي والنتائج موثّقة وشغالة تمام.
>
> **للتشغيل السريع:**
> - فحص الموديلات: `python scripts/check_openai.py`
> - تشغيل الاختبارات: `python -m pytest`
> - تشغيل الـ Gateway والـ Dashboard: `python -m gateway` على `http://127.0.0.1:8000`

---

### English Version (for Team Update / Report / Presentation)

> Hi team, here is a full end-to-end summary of what has been built and delivered in the **FreshGuard AI Agents** layer (`scm-ai-agents`):
>
> **1. Backend Client & Analytical Tools (`freshguard_client`):**
> - Implemented a read-only, Pydantic-validated API client integrating with the FreshGuard Express/SQLite backend.
> - Built 11 analytical tools covering overview metrics, defect rates by product/line/period, defect breakdowns, inspection queries, active batches, alerts, review queues, business summaries (production, waste, costs, revenue, net profit), and multi-day trends.
> - Added Arabic/English product and defect-type normalization, `Africa/Cairo` timezone period resolution to UTC, deterministic rate calculations in code, and automatic small-sample warnings.
>
> **2. LangGraph Multi-Stage Agent (`agent`):**
> - **Router (`gpt-6-luna`):** Classifies incoming queries (`quality`, `business`, `report`, `general`, `write_request`, `out_of_scope`) with deterministic safety and read-only guards.
> - **Specialists (`gpt-6-sol`):** Tool-using domain agents with bounded tool budgets, bilingual Arabic/English support, and an offline `MockLLM` mode for demos and testing.
> - **Validator & Repair Loop:** Verifies every figure in the generated answer against tool outputs, enforces small-sample caveats, blocks false write claims, and runs an evidence-based repair pass when needed.
> - **CLI, Memory & Diagnostics:** Interactive/one-shot CLI, per-session conversation memory, and `scripts/check_openai.py` for validating OpenAI configuration and model readiness.
>
> **3. Realtime Gateway & Dashboard (`gateway`):**
> - Built a FastAPI gateway polling the backend every 2s, computing incremental diffs, streaming updates over **SSE** (`snapshot`, `state`, `feed`, `alerts`, `backend`), and reconciling periodically.
> - Implemented streamed `/api/chat` with session history, rate limiting, and per-request token, latency, and cost tracking.
> - Delivered a bilingual (Arabic RTL / English, Dark / Light) live dashboard featuring KPIs, defect-rate charts with alert thresholds, product/line/defect breakdowns, live inspection feed, grouped alerts center, and an AI chat panel showing tool calls and `✓ verified` status.
>
> **4. Testing, Evaluation & Tooling (`tests`, `eval`, `scripts`):**
> - Full test suite passing (`116 passed` via `pytest`).
> - 40-question bilingual evaluation suite (`eval/run_eval.py`, 20 Arabic + 20 English) validating routing, tool selection, grounding, language, and safety.
> - Helper utilities (`mock_backend.py`, `seed_demo.py`, `smoke_test.py`, `check_openai.py`) and verified end-to-end execution against the live FreshGuard backend and OpenAI models (`gpt-6-luna` & `gpt-6-sol`).
