# دليل تشغيل وتسليم نسخة البيع — خدمات (Khadamat)

## 1. إعداد Firebase
1. أنشئ مشروعًا جديدًا على Firebase Console وفعّل Authentication (Email/Password + Email Verification) وFirestore Database.
2. ضع ملف `google-services.json` داخل `android/app/` (لا ترفعه في Git أو حزم البيع العامة).
3. ارفع قواعد Firestore:
   ```bash
   firebase deploy --only firestore:rules
   ```
4. عيّن حساب المدير عبر `tools/set_admin.js` بعد تأكيد البريد الإلكتروني للحساب.
5. أضف مستند `appConfig/payment` في Firestore يحتوي على `instapayAddress` و`walletNumber` و`walletName`.

## 2. توقيع نسخة البيع (Android Release)
1. أنشئ ملف keystore خاص بالعميل خارج المستودع أو داخل `android/keystore/`.
2. انسخ `android/key.properties.example` إلى `android/key.properties` واملأ البيانات.
3. شغّل:
   ```bash
   flutter pub get
   flutter analyze
   flutter build appbundle --release
   ```

## 3. ملاحظات معمارية
- النسخة الحالية تعمل على خطة Spark المجانية مع حفظ الصور المضغوطة بصيغة Base64 داخل Firestore ومراجعة التحويلات اليدوية (InstaPay / المحفظة).
- لا توجد أرقام دعم شخصية ثابتة في `AppConfig.supportPhone`.
- تم إصلاح ترميز UTF-8 في الملفات المرفقة وإضافة حراس التحقق من `uid` قبل فتح Streams في الـ Providers.
