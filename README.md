# 🛡️ Savely – Secure Offline Vault

خزنة رقمية آمنة **100% أوفلين** لحفظ كلمات المرور، الكروت، الملاحظات والملفات بدون إنترنت ولا تتبع.

## التشغيل

```bash
flutter pub get
flutter run
```

## الأمان

- **Master Password**: يُخزّن كـ Hash (SHA-256) فقط، ولا يُحفظ كنص.
- **التشفير**: مفتاح AES يُشتق من كلمة المرور الرئيسية (SHA-256) ويُمسح من الذاكرة عند القفل.
- **Auto Lock**: قفل تلقائي عند تصغير التطبيق؛ أي رجوع يتطلب إدخال Master Password.
- **بدون سيرفرات**: كل البيانات محليّة ومشفّرة (Flutter Secure Storage + AES).

## المكوّنات

| التبويب | الوظيفة |
|--------|---------|
| Passwords | حفظ خدمة / مستخدم / كلمة مرور، إظهار/إخفاء، نسخ، بحث |
| Cards | كروت بنكية مع إخفاء الرقم (**** 1234) |
| Notes | ملاحظات مشفّرة (PINs، رموز استرداد، إلخ) |
| Data | صور وملفات محليّة + نسخة احتياطية مشفّرة |

## التقنيات

- Flutter · Dart
- `flutter_secure_storage` · `encrypt` (AES) · `crypto` (SHA-256)
- `path_provider` · `image_picker`
- State مركزي (`AppState`) + `IndexedStack` للتبويبات

## قيد التطوير (Future)

- Fingerprint / Face ID
- تغيير Master Password
- Time-based Auto Lock
- Export/Import مشفّر
- نشر على المتاجر
