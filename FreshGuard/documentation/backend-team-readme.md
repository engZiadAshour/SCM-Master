# FreshGuard AI

التوجيه الكامل لتطوير تطبيق الموبايل، تشغيل الـ API، وربط CV والصور والفيديو موجود في:

- [دليل Backend وواجهات الموبايل](backend/README.md)
- [دليل بنية المشروع](PROJECT_GUIDE.md)

التشغيل الأساسي:

```powershell
cd backend
Copy-Item .env.example .env
npm install
npm run init-db
npm start
```

عنوان الموبايل الافتراضي على نفس الشبكة:

```text
http://<PC-IP>:3000
```

Swagger:

```text
http://<PC-IP>:3000/docs
```

للتفاصيل الكاملة لكل endpoints وحالات الطلب والاستجابة والقيم المسموحة وشاشات Supervisor وQuality وManager وربط CV، افتح `backend/README.md`.
