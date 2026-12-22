# FreshGuard AI — وثيقة التنسيق بين الفرق

**الإصدار:** v0.9.2+12 · **آخر تحديث:** ديسمبر 2026
**إعداد:** فريق Mobile Application

> هذه الوثيقة هي نقطة الحقيقة الموحدة بين فريق الموبايل وباقي الفرق.
> أي تغيير في عقود أي فريق يُسجَّل هنا أولًا ثم يُطبَّق في الكود.

---

## 1. الملخص التنفيذي

FreshGuard AI منظومة ذكية لمراقبة جودة المنتجات الزراعية، تجمع بين Computer Vision وBackend وتطبيق Flutter وتحليل البيانات وطبقة تكامل بين الخدمات.

### المنتجات المدعومة
`orange` (البرتقال هو المنتج الأساسي) · `potato` · `tomato` · `apple`

### قيم ثابتة (لا تتغير بدون اتفاق كل الفرق)

| البند | القيم |
|---|---|
| نتيجة الفحص | `good` أو `defective` فقط |
| أنواع العيوب | `rotten` · `bruised` · `mold` · `cankered` · `blackspotted` · `unripe` |
| فئات الحجم | `small` · `medium` · `large` |
| أدوار المستخدمين | `supervisor` · `quality` · `manager` · `admin` |

### القاعدة الأهم

> **الاشتباه ≠ الرفض ≠ الهالك** — ثلاث حالات منفصلة:
> 1. **AI Prediction:** تقدير بصري من النموذج — ليس حكم سلامة غذائية
> 2. **Human Decision:** قرار المراجع البشري (قبول / رفض)
> 3. **Actual Waste:** كمية الهالك المسجلة من سجلات التشغيل الفعلية
>
> `waste_loss = actual_waste_kg × unit_cost` — لا تُحسب من تنبؤات AI وحدها.

---

## 2. خريطة الفرق وعلاقتها بالموبايل

| الفريق | المسؤولية | العلاقة بالموبايل |
|---|---|---|
| **AI & Computer Vision** | تحليل الصور/الفيديو واكتشاف العيوب | النتائج تصل عبر Backend — لا اتصال مباشر |
| **Backend & Database** | الخادم والبيانات والصلاحيات | **نقطة التكامل الوحيدة** للموبايل |
| **Distributed Systems** | توزيع الخدمات والأحداث | نستهلك أحداثهم عند توفير العقد |
| **Data Analytics & BI** | المؤشرات والتقارير والتعريفات | نعرض مؤشراتهم في لوحة المدير |
| **AI Agents & LLM** | المساعد الذكي للإدارة | نعرض واجهة المحادثة — المنطق عندهم |
| **Mobile Application** | الواجهة والتجربة والربط | — |

> **قاعدة ذهبية:** تطبيق الموبايل لا يتصل بقاعدة البيانات ولا بموديل AI ولا بأجهزة الفرز مباشرة.

---

## 3. فريق Mobile Application

| # | العضو | التخصص |
|---|---|---|
| 1 | مؤمن أحمد عبدالحميد إبراهيم | قائد الفريق وتكامل النظام |
| 2 | هناء طارق | تحليل النظام والتوثيق |
| 3 | منة الله شادي | تنسيق UI/UX |
| 4 | إبراهيم ادهم | معمارية Flutter والنواة |
| 5 | يمنى أيمن | المصادقة وإدارة المستخدمين |
| 6 | أحمد عادل | وحدة الفحص والكاميرا |
| 7 | أحمد محمد حسان | مراقبة الجودة والسجل |
| 8 | رؤى عبدالوهاب | لوحة المعلومات والتقارير |
| 9 | روضة حسام | المساعد الذكي والتنبيهات |

---

## 4. ما تم إنجازه — v0.9.2+12

### 4.1 حالة كل ميزة

| الميزة | الحالة |
|---|---|
| تسجيل الدخول + الجلسة + اختيار الدور | ✅ وضع تجريبي — Auth الحقيقي ينتظر Backend |
| اختيار المنتج والدفعة | ✅ واجهة كاملة — الدفعات الحقيقية تنتظر Batch API |
| فحص صورة: التقاط/معرض → معاينة → تحقق → إرسال → polling → نتيجة | ✅ مكتمل — الإرسال الحقيقي ينتظر inference endpoint |
| رفع فيديو من المعرض: اختيار → معاينة → تحقق محلي → اعتماد | ✅ محلي فقط — لا يُرسل أي ملف |
| فحص مباشر بالكاميرا: بث → تسجيل → معاينة → إعادة | ✅ محلي فقط — دورة كاميرا كاملة |
| سجل الفحوصات + تصدير CSV | ✅ مربوط بـ `/api/supervisor/inspections` |
| تفاصيل الفحص (عيب/حجم/إصدار موديل/خط) | ✅ مربوط بـ `/api/quality/inspections/:id` |
| المراجعات المعلقة | ✅ مربوط بـ `/api/quality/needs-review` |
| تنبيهات الجودة + تحديد كمقروء | ✅ مربوط بـ `/api/quality/alerts` + PATCH |
| الملخص التنفيذي والمالي | ✅ مربوط بـ `/api/manager/summary` |
| المساعد الذكي (واجهة) | ✅ واجهة كاملة — توليد الإجابات ينتظر endpoint |
| مسودات محلية بدون اتصال (SQLite + مزامنة) | ✅ مكتمل |
| عربي RTL + إنجليزي LTR + داكن/فاتح/تلقائي | ✅ محفوظ على الجهاز |
| هوية بصرية (لوجو درع+ورقة) | ✅ adaptive icon + legacy |
| اختبارات | ✅ 26/26 ناجحين · analyze نظيف |
| Release APK | ✅ مبني ومتحقق منه (59.5 MB) |

### 4.2 التحقق الفعلي

```
flutter analyze --fatal-infos  → No issues found ✅
flutter test                   → 26/26 passed ✅
flutter build apk --release    → 59.5 MB · versionName 0.9.2 ✅
```

### 4.3 ما يبقى مفتوحًا (جانبنا)

| المهمة | الأولوية |
|---|---|
| شاشات الإدخال التشغيلي (إنتاج/هالك/تكاليف/إيرادات) — POSTs حية في v1.0 | عالية جدًا |
| ربط KPIs الصفحة الرئيسية بـ `current-batch` / `summary` + polling | عالية جدًا |
| تقرير يومي + اتجاهات (`daily-report` / `trends`) | عالية |
| اختبار التوصيل الحي على هاتف Android | بعد استلام IP السيرفر |

---

## 5. Backend v1.0 — ما هو موجود فعلًا

### 5.1 قواعد الاتصال

| القاعدة | القيمة |
|---|---|
| Base URL | `http://<PC-IP>:3000` — بدون أي suffix |
| `localhost` من الهاتف | ممنوع — يشير للهاتف نفسه |
| HTTPS | غير مدعوم حاليًا |
| المصادقة | **غير موجودة في v1.0** |
| شكل الأخطاء | `{"error": "..."}` |
| حد الصورة | JPG/JPEG/PNG — أقصى 5 MB — حقل multipart: `image` |
| التحديث الحي | Polling كل 3–5 ثوانٍ + إيقاف عند مغادرة الشاشة |

### 5.2 المسارات المتاحة (Group A)

| المجموعة | المسارات |
|---|---|
| Health | `GET /health` · `GET /docs` |
| CV/Ingest | `POST /api/ingest/inspection` · `POST /api/ingest/inspections/batch` |
| Supervisor | `GET /api/supervisor/current-batch` · `GET /api/supervisor/inspections` · `GET /api/supervisor/alerts` |
| Quality | `GET /api/quality/defects` · `GET /api/quality/needs-review` · `GET /api/quality/alerts` · `PATCH /api/quality/alerts/:id/read` · `GET /api/quality/stats/defects-by-type` · `GET /api/quality/inspections/:id` |
| Manager | `GET /api/manager/summary` · `GET /api/manager/daily-report` · `GET /api/manager/trends` · `POST /api/manager/production` · `POST /api/manager/waste` · `POST /api/manager/costs` · `POST /api/manager/revenue` |
| Internal | `GET /api/internal/overview` · `GET /api/internal/query/inspections` · `GET /api/internal/query/stats` · `POST /api/internal/agent/log` · `GET /api/internal/agent/logs` |

> **ملاحظة حرجة:** `POST /api/ingest/inspection` يسجّل نتيجة جاهزة — **لا يشغّل موديل AI**. لرفع صورة وتحليلها من الموبايل يلزم مسار inference معتمد من Backend + CV (أولوية P0).

### 5.3 آلية الربط في الكود

```
تحديث endpoint  →  lib/core/network/api_endpoints.dart
تفعيل الميزة   →  lib/core/config/app_config.dart  (flag واحد)
الميزة تشتغل فورًا بدون إعادة كتابة أي شاشة
```

---

## 6. عقد البيانات الموحد للفحص

| الحقل | المعنى | ملاحظة |
|---|---|---|
| `product_type` | نوع المنتج | `tomato · apple · potato · orange` |
| `status` | نتيجة الفحص | `good` أو `defective` فقط |
| `confidence` | ثقة النموذج | 0.0 → 1.0 — ×100 للعرض فقط |
| `defect_type` | نوع العيب | مطلوب عند `defective` |
| `needs_review` | يحتاج مراجعة بشرية | Boolean · عتبة < 0.7 |
| `line_id` | رقم الخط | integer — افتراضي 1 |
| `batch_id` | رقم الدفعة | اختياري — Backend يربط التلقائي |
| `captured_at` | وقت الالتقاط | ISO 8601 |
| `model_version` | إصدار الموديل | نص — أقصى 50 حرف |
| `size_category` | فئة الحجم | `small · medium · large` (اختياري) |

**قواعد الحقول:**
- أرسل enums بالإنجليزية كما هي — الترجمة في الواجهة فقط
- `defect_rate` يصل كـ fraction (0.2 = 20%) — اضرب ×100 للعرض
- `is_read` في التنبيهات قد يكون 0/1 من SQLite — الكود يقبلها
- `image_url` قد يكون null — اعرض placeholder ولا تبني رابطًا من `image_path` إلا بـ BASE_URL

---

## 7. المطلوب من كل فريق

### 7.1 من Backend — الأعلى أولوية

| # | الأولوية | المطلوب | السبب |
|---|---|---|---|
| 1 | **P0** | تسجيل دخول + JWT + الأدوار الأربعة | الشاشة موجودة ومقفولة — نحتاج Request/Response/Refresh |
| 2 | **P0** | API قرار المراجعة: `POST /api/quality/inspections/:id/review` بـ `decision` + `notes` | دورة الجودة معلقة عند هذه الخطوة |
| 3 | **P0** | مسار inference للموبايل: endpoint يستقبل الصورة ويعيد النتيجة | أهم دورة في التطبيق مقفولة |
| 4 | **P0** | Batch APIs: قائمة + تفاصيل بالمعرف | اختيار الدفعة حاليًا تجريبي |
| 5 | **P1** | قرار نهائي: WebSocket أم Polling فقط؟ لو WebSocket: مسار + Event Names + Payload + Auth + Reconnection | جاهزون للاثنين — ننتظر القرار |
| 6 | **P1** | Push Notifications (FCM) — ومن المسؤول عن إرسالها؟ | التنبيه حاليًا داخل التطبيق فقط |
| 7 | **P1** | User Profile API + Product Catalog | البيانات حاليًا محلية |
| 8 | **P2** | Pagination موحد + فلترة بالتاريخ في السجل | للقوائم الكبيرة |

### 7.2 من AI & Computer Vision

| # | الأولوية | المطلوب |
|---|---|---|
| 1 | **P0** | Endpoint تحليل صورة للموبايل أو عبر Backend: Request + Response (`status · defect_type · confidence · needs_review · model_version`) |
| 2 | **P0** | إجابات أسئلة تكامل الفيديو الـ 12 (قسم 8) |
| 3 | **P1** | تأكيد رسمي لقيم فئات العيوب وعتبة `needs_review` |
| 4 | **P1** | سياسة إدارة إصدار الموديل (`model_version`) |

### 7.3 من Distributed Systems

| # | الأولوية | المطلوب |
|---|---|---|
| 1 | **P0** | قرار نهائي: WebSocket أم Polling؟ لو WebSocket: المسار + Event Names + Payload Schema + Auth + Heartbeat + Reconnection |
| 2 | **P1** | ضمانات Idempotency + سلوك إعادة المحاولة عند فشل الخدمات |
| 3 | **P1** | ملكية بنية Push: من يشغّل FCM ويخزن التوكنات؟ |

### 7.4 من AI Agents & LLM

| # | الأولوية | المطلوب |
|---|---|---|
| 1 | **P0** | عقد خدمة التوليد: endpoint + Request (السؤال + الدور) + Response (answer · sources · generated_at) |
| 2 | **P1** | قائمة الأدوات المعتمدة + تطبيق الصلاحيات حسب الدور + الاستشهاد بالمصدر |
| 3 | **P2** | أسئلة مقترحة جاهزة لكل دور |

### 7.5 من Data Analytics & BI

| # | الأولوية | المطلوب |
|---|---|---|
| 1 | **P0** | اعتماد تعريفات المؤشرات: نسبة الرفض (قرارات بشرية فقط) · الهالك المسجل · `waste_percent` · صافي الربح |
| 2 | **P0** | هل `total_costs` يشمل خسارة الهالك؟ (منع الاحتساب المزدوج) |
| 3 | **P1** | حقول `daily-report` و`trends` + الفلاتر المدعومة (`from/to/product_type`) |
| 4 | **P2** | KPIs إضافية مقترحة للوحة الموبايل |

### 7.6 من Hardware / Simulation

المطلوب فقط: **تأكيد رسمي** — هل الموبايل مطلوب منه عرض حالة الفرز أو إرسال أوامر؟
حاليًا: خارج نطاق الموبايل بالكامل.

---

## 8. أسئلة تكامل الفيديو (للـ Backend + CV)

1. هل يوجد API مخصص للموبايل لرفع الفيديو، أم `bridge-video.js` يعمل على ملفات الخادم فقط؟
2. هل يمكن توفير endpoint يستقبل الفيديو من Flutter ويرجع `job_id`؟
3. شكل Response بدء المعالجة؟
4. شكل Response متابعة حالة الـ Job؟
5. هل الموبايل يتابع الحالة بـ Polling أم بـ WebSocket؟
6. أقصى حجم ومدة مسموحة للفيديو؟
7. الصيغ المدعومة — هل MP4 الأساسية؟
8. النتائج ترجع بعد الاكتمال أم تدريجيًا؟
9. هل كل منتج مكتشف يُسجَّل كـ Inspection منفصل بـ Timestamp؟
10. كيف تُربط نتائج الفيديو بنفس `batch_id` و`line_id`؟
11. طريقة منع تكرار إرسال نتائج نفس الفيديو؟
12. هل يوجد دعم Live Streaming analysis؟

**ما هو جاهز في Flutter:** اختيار فيديو + معاينة + تحقق محلي (MP4/MOV/WEBM ≤ 50 MB) + تسجيل مباشر + شاشة حالة المعالجة — **لن نربط أي زر بـ endpoint غير موثق**.

---

## 9. قواعد مشتركة بين كل الفرق

1. نتيجة النموذج تقدير بصري — **ليست** حكم سلامة غذائية
2. الاشتباه لا يرفض تلقائيًا والرفض لا ينشئ هالكًا تلقائيًا
3. الخسارة المالية من الهالك المسجل فقط (`waste_loss = actual_waste_kg × unit_cost`)
4. لا نخترع أرقامًا أو فئات أو أسماء حقول — كل قيمة من عقد معتمد
5. الصلاحيات تُفرض في Backend دائمًا — الواجهة مجرد طبقة عرض
6. ميزة "مكتملة" = واجهة + منطق + API + اختبار — وجود الواجهة وحدها لا يكفي
7. كل شاشة تدعم: Loading / Empty / Error / Offline + إعادة المحاولة

---

## 10. سجل القرارات المفتوحة

| ID | القرار | الفرق المعنية | الحالة |
|---|---|---|---|
| FG-01 | Authentication وAuthorization | Backend + Mobile | ⏳ معلق |
| FG-02 | API قرار المراجعة البشرية | Backend + Quality + Mobile | ⏳ معلق |
| FG-03 | Mobile Video Upload وJob Status | Backend + CV + Mobile | ⏳ معلق |
| FG-04 | Live Streaming — نطاق وبروتوكول | CV + Distributed + Mobile | ❓ غير محدد النطاق |
| FG-05 | WebSocket أم Polling نهائيًا | Backend + Distributed + Mobile | Polling موثق حاليًا |
| FG-06 | عقد AI Assistant التوليدي | Agent + Backend + Mobile | ⏳ معلق |
| FG-07 | Batch APIs وdورة حياة الخطوط | Backend + Mobile | ⏳ معلق |
| FG-08 | ملكية Push Notifications | Backend + Distributed + Mobile | ⏳ معلق |
| FG-09 | تعريف KPIs الموحد ومنع الازدواجية | BI + Backend + Mobile | ⏳ معلق |

---

## 11. تعريف النجاح النهائي

يكون النظام متكاملًا عندما:

1. المستخدم يلتقط صورة منتج
2. CV يحلّلها ويعيد نتيجة موحدة
3. Backend يتحقق منها ويحفظها مع الخط والدفعة والوقت
4. النتيجة تظهر في شاشة المشرف
5. الحالات المعيبة أو المحتاجة مراجعة تظهر عند مدير الجودة
6. مدير الجودة يحفظ قراره عبر Review API
7. الإدارة تسجّل الإنتاج والهالك والتكاليف والإيرادات
8. BI تعرض مؤشرات مطابقة لسجلات Backend
9. كل رقم يمكن تتبّعه لمصدره وكل عملية لسجلها
