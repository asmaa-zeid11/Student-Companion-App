# Student Companion | نسخة التيم للتجربة على Android وWeb

افتح مجلد **project** اللي فيه `pubspec.yaml` بعد فك الضغط في مكان جديد. احتفظ بنسخة التيم القديمة لأي تعديلات اتعملت بعد إرسال `Project_main_files.zip`. الأرشيف فيه السورس وإعدادات التشغيل. لا يحتوي على APK.

## تشغيل سريع

استخدم Flutter 3.50 أو إصدار متوافق مع Dart 3.13.7، وشغّل الأوامر من جذر المشروع.

```powershell
flutter pub get
flutter devices
```

للتجربة على Chrome شغّل `flutter run -d chrome`. لأندرويد استخدم جهاز مطوّر عليه Android SDK وJDK مناسب لـ Gradle، ووصل موبايل مفعّل عليه USB debugging أو شغّل محاكي Android. شغّل `flutter run` واختار جهاز Android. لبناء نسخة اختبار استخدم `flutter build apk --debug`. نقطة البداية هي `lib/main.dart`.

## لو بتدمج في نسخة أحدث

- تطبيق Android مسجل على مشروع `student-companion-4410f` باسم الحزمة `com.example.flutter_application_1`. إعدادات المتصفح موجودة في نفس الملف. لا تحتاج لتسجيل تطبيق جديد أو مشاركة حساب Google.
- ملفات الربط هي `android/app/google-services.json` و`lib/firebase_options.dart` و`android/settings.gradle.kts` و`android/app/build.gradle.kts`. راجع كمان صلاحية الإنترنت في `android/app/src/main/AndroidManifest.xml` واسم الحزمة في `MainActivity.kt`. عند الدمج احتفظ بأي إعدادات توقيع خاصة بالفريق خارج هذا الأرشيف.
- الأرشيف الأصلي كان فيه ملفات Dart بدون مجلدَي Android وWeb. أُضيف هيكل Flutter لهما مع ملف Gradle المرسل من الفريق وتعديلات الربط. اسم حزمة Dart ما زال `project`.
- تعديلات الملازم بتستخدم رقم صاحب الحساب بدل اسم ثابت، وبتقرأ الملف كبايتات عشان الويب وأندرويد، وبتفتح رابط الملازم في تبويب على الويب. راجع `materials_screen.dart` و`materials_provider.dart` و`materials_service.dart` مع بعض.
- لو حصل خطأ في Gradle ابعت أول رسالة خطأ كاملة مع ناتج `flutter doctor -v` بدون كلمات سر أو بيانات دخول. راجع تطابق الحزمة لو ظهر `No matching client found`.

## الصلاحيات والرفع

**القواعد المرفقة لم تُنشر.** الربط لوحده لا يغيّر صلاحيات قاعدة البيانات. القواعد الحية وقت التجهيز بتغطي البروفايل وقراءة أسماء الكورسات الخمسة فقط. قد يظهر `permission-denied` عند استخدام المهام والجدول والشات والملازم على المشروع الحقيقي.

- `firestore.courses.rules` مقترح للمراجعة قبل أي نشر. المهام والمحاضرات لصاحبها. رسائل الغرف الخمس متاحة للمسجّلين، وصاحب الحساب فقط يكتب باسمه التعريفي. بيانات الملازم للمسجلين والحذف لصاحب الملف. الصور القديمة تفضل موجودة لو اتعدّل باقي البروفايل. الصور الجديدة تتحفظ كروابط Storage في `photoUrl`.
- `storage.rules` مقترح مستقل. الملفات الجديدة تحمل `uploadedBy` في بيانات التخزين وفي Firestore. الملفات القديمة بدون إثبات ملكية قد تحتاج مراجعة صاحب المشروع قبل الحذف. حافظ على خصوصية روابط التحميل اللي فيها رمز مشاركة.
- رفع صور البروفايل والشات والملازم على السحابة يتطلب Cloud Storage مفعّل وخطة Blaze. ما اتفعّلتش فوترة. لو عايزين تجربة مجانية بكل الخدمات استخدموا المحاكي المحلي تحت.
- `firestore.emulator.rules` و`firebase.local.json` مخصّصين للتجربة المحلية فقط. لا تنشروا قواعد المحاكي. لا يوجد أمر نشر ضمن خطوات التشغيل.

## تجربة مجانية محلية على Chrome

استخدموا Firebase CLI وNode.js وJava متوافقة مع المحاكي. اختُبرت القواعد بـ Firebase CLI 15.39 وJava 21. افتحوا نافذتين في مجلد المشروع. في الأولى شغّلوا

```powershell
firebase.cmd emulators:start --config firebase.local.json --project demo-student-companion --only auth,firestore,storage
```

بعد ظهور رسالة الجاهزية شغّلوا في الثانية

```powershell
node seed_courses.cjs
flutter run -d chrome --dart-define=USE_EMULATORS=true
```

أنشئوا حسابات تجريبية جديدة. البيانات محلية ومؤقتة. جرّبوا تعديل البروفايل ورفع صورة وإضافة مهمة ومحاضرة وإرسال رسالة ورفع ملف. وضع المحاكيات ده مخصص لـ Chrome. أوقفوا المحاكيات قبل تشغيل الاختبارات التالية.

## التحقق

اتجمّع كود الويب إلى JavaScript، واتراجعت مطابقة معرّف Android وملف JSON مع Gradle وDart. لم يتم بناء APK أو تشغيل التطبيق على Android في بيئة التجهيز. اختبار Flutter المرفق لم يتم تشغيله بنجاح هنا. شغّلوه على جهاز التطوير بالأمر `flutter test test/firebase_config_test.dart`.

لإعادة اختبارات القواعد محليًا بحسابات وهمية، استخدموا الأمرين التاليين بالتتابع. الأول يختبر القواعد المقترحة للبيئة السحابية على محاكي محلي. الثاني يختبر رفع الملفات والصور وتحويل الصورة القديمة إلى رابط داخل المحاكي.

```powershell
firebase.cmd emulators:exec --config checkCloud.json --project demo-student-companion --only auth,firestore,storage "node seed_courses.cjs && node checkCloud.cjs"
firebase.cmd emulators:exec --config firebase.local.json --project demo-student-companion --only auth,firestore,storage "node emulator_check.cjs"
```
