# تقرير حالة مشروع FreshGuard

**النطاق الحالي:** فحص جودة البرتقال وربط Mobile وBackend وAI وDistributed Systems.  
**AI Agent:** خارج نطاق هذه النسخة مؤقتًا حتى يسلّم فريقه الكود.  
**Hardware:** لا يوجد تحكم فعلي في سير ناقل أو محركات؛ أوامر الفرز رسائل منطقية فقط.

## ما هو موجود في المشروع

- تطبيق Flutter لإرسال صورة الفحص وقراءة سجلات الـBackend.
- Backend مبني بـExpress وSQLite لاستقبال الصور، واستدعاء خدمة AI، وحفظ الفحوصات والمراجعات والتنبيهات والتحليلات.
- خدمة FastAPI ونموذج تصنيف صور البرتقال.
- MQTT Broker باستخدام Mosquitto.
- Decision Engine وAlert Service وDatabase Service وAPI Bridge.
- Streamlit Dashboard لعرض بيانات MQTT المحلية.
- WebSocket موثق على Backend لعرض تحديثات المراجعات الحية.

## تحسينات Distributed Systems في هذه النسخة

- توحيد قواعد القرار والتحقق من حقول رسالة AI.
- إرسال `freshguard/decision` و`freshguard/sorting/command` من Decision Engine.
- تحويل قرارات الرفض والمراجعة إلى تنبيهات ذات `alert_id` ثابت.
- حفظ التنبيهات والفحوصات في قاعدة البيانات المحلية مع منع التكرار.
- إضافة حقول confidence/status/defect/review/model إلى قاعدة البيانات المحلية.
- جعل API Bridge يستخدم تحققًا من العقد، وmanual acknowledgement لرسائل QoS 1، وإعادة محاولة بتأخير تصاعدي عند تعطل Backend، وتسجيل الأخطاء الدائمة في `freshguard/errors/api_bridge`.
- تحديث Dashboard لعرض قرارات الفحص والتنبيهات.
- إضافة اختبارات وحدات لعقد الرسائل وقواعد القرار وتحويل بيانات Backend.

## الاختبارات المنفذة في بيئة إعداد هذه النسخة

- اجتازت اختبارات عقد Distributed Systems: **11 اختبارًا ناجحًا، 0 فشل**.
- تم فحص الترجمة النحوية لملفات Python المعدّلة.
- لم يتم تشغيل Mosquitto أو FastAPI أو Backend أو Flutter على جهاز فعلي ضمن هذه البيئة؛ لذلك لا ندّعي نجاح اختبار End-to-End.
- يلزم إعادة تشغيل Backend test suite بعد التعديلات، وتشغيل اختبارات Flutter وAI على جهاز التطوير.
- يلزم اختبار صورة حقيقية من الموبايل إلى الـBackend والـAI ثم MQTT والـDashboard والتطبيق.

## خطوات ما قبل التسليم

1. تثبيت اعتماديات Backend وAI وDistributed Systems وFlutter.
2. ضبط ملفات `.env` وعناوين IP.
3. تشغيل الخدمات حسب `DEMO_RUNBOOK.md`.
4. تنفيذ اختبارات Backend وFlutter وAI.
5. تجربة End-to-End على موبايل حقيقي.
6. مراجعة توثيق النتائج وإضافة AI Agent بعد تسلّم كوده.
