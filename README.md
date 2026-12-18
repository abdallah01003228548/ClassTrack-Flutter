# ClassTrack — نظام الحضور والاختبارات الذكي

تطبيق Flutter واحد فيه دورين: **مدرّس (Teacher)** و**طالب (Student)**.
المدرّس بيفتح جلسة حضور لمدة **دقيقتين** من جوه المحاضرة، وبيتسجل مكانه
والنطاق المسموح (Radius، مثلًا 25 متر). الطالب المسجّل في الكلاس يقدر
يتسجل حاضر بس لو الجلسة لسه شغالة وهو جوه النطاق:

- **Mode 1 – Location Punch-In:** الطالب يدوس PUNCH IN، وبيظهر له
  Accepted / Outside the area / Session expired / Already recorded.
- **Mode 2 – Location-Restricted Quiz:** الطالب يجاوب 5 أسئلة اختيار من
  متعدد ويبعت قبل ما الوقت يخلص وهو جوه النطاق، والدرجة من 5 بتتسجل
  مع حالة الحضور.

البيانات بتتخزن في Firebase (Authentication + Cloud Firestore)، وقواعد
الأمان (Firestore Security Rules) بتتحقق تاني على السيرفر: الجلسة شغالة،
الطالب مسجّل في الكلاس، سجل واحد بس لكل طالب، وكل طالب يكتب سجله هو بس.

---

## قبل ما تبدأ

محتاج على جهازك:

- **Flutter SDK** (ومعه Dart) ومتضاف في الـ PATH.
- **VS Code** (ويفضّل إضافة Flutter).
- موبايل Android حقيقي (الأفضل عشان الـ GPS والكاميرا) أو Emulator.
- حساب Firebase جاهز ومشروع Firebase موجود أصلًا هتربط التطبيق بيه.
- **Node.js LTS** لو هتستخدم ملف الـ Setup الجاهز (هو بيحتاجه).

## خطوات التشغيل

### 1) فك الضغط وافتح المشروع

1. فك ضغط ملف المشروع (Unzip) في مكان ثابت، مثلًا `C:\Projects\ClassTrack-Flutter`.
   بلاش مسارات فيها مسافات أو عربي عشان تتجنب مشاكل الأدوات.
2. افتح VS Code واختار **File → Open Folder** واختار فولدر المشروع نفسه
   (اللي فيه `pubspec.yaml`).

### 2) اربط المشروع بـ Firebase

عندك طريقتين، اختار واحدة:

**الطريقة السريعة — ملف الـ Setup الجاهز:**

> ملاحظة: ملف `Setup-Firebase-ClassTrack.bat` مكانه **في روت المشروع**
> (جنب `pubspec.yaml` بالظبط) — المنسّق هيحطه هناك، فاتأكد إنه موجود
> في الروت قبل ما تشغّله.

1. دوس دبل كليك على `Setup-Firebase-ClassTrack.bat` اللي في روت المشروع.
2. الملف هيعمل بالترتيب: تثبيت Firebase CLI، تسجيل الدخول بحساب Google
   صاحب مشروع Firebase (هيفتح المتصفح)، عرض مشاريعك، تثبيت FlutterFire
   CLI، إضافة باكدجات Firebase، وبعدين تشغيل `flutterfire configure`.
3. لما يسألك، اختار **مشروع Firebase الموجود أصلًا** بتاعك، واختار
   منصة **Android** (هي المنصة الأساسية في الأساينمنت ده).
4. في الآخر اتأكد إن ملف `lib/firebase_options.dart` اتعمل/اتحدّث بقيم
   مشروعك الحقيقية (مش قيم `REPLACE_ME`).

**الطريقة اليدوية — FlutterFire CLI:**

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

وفي `flutterfire configure` اختار مشروع Firebase الموجود و Android،
وهو هيولّد `lib/firebase_options.dart` وملفات الإعدادات اللازمة.

> لو شغّلت التطبيق قبل الربط، هتظهر لك شاشة خطأ إعداد بالعربي بتقولك
> تشغّل `flutterfire configure` — ده مقصود، مش كراش.

### 3) فعّل خدمات Firebase من الكونسول

من [Firebase Console](https://console.firebase.google.com) وفي مشروعك:

1. **Authentication → Sign-in method:** فعّل **Email/Password**.
2. **Firestore Database:** اعمل قاعدة بيانات (Create database) لو لسه
   مش موجودة. اختار أقرب Region وكمّل الإنشاء.

### 4) انشر قواعد الأمان (Firestore Rules)

ملف `firestore.rules` موجود في روت المشروع وهو اللي بيفرض التحقق على
السيرفر (جلسة شغالة + طالب مسجّل + سجل واحد + كل طالب يكتب سجله بس).

- يا إما تنسخ محتوى الملف وتلزقه في **Firestore Database → Rules** في
  الكونسول وتدوس **Publish**.
- أو تنشره من التيرمنال بـ Firebase CLI لو المشروع مربوط بيه:

```powershell
firebase deploy --only firestore:rules
```

> من غير نشر القواعد، التطبيق مش هيشتغل صح: يا إما كل حاجة مفتوحة
> (خطر) أو كل حاجة مقفولة (الطلبات هتترفض).

### 5) نزّل الباكدجات وشغّل

من التيرمنال جوه فولدر المشروع:

```powershell
flutter pub get
flutter run
```

واختار الموبايل أو الـ Emulator. أول مرة التطبيق هيطلب إذن الموقع
(Location) — وافق عليه، ولو هتجرب مسح الـ QR هيطلب إذن الكاميرا كمان.

### 6) شغّل التيستات

```powershell
flutter test
```

التيستات بتستخدم Fake Repositories مكتوبة يدويًا، فمش محتاجة Firebase
ولا إنترنت ولا GPS حقيقي. ولو عايز تقرير تغطية (Coverage):

```powershell
flutter test --coverage
```

وهيطلع ملف `coverage/lcov.info`.

---

## تجربة الديمو (مدرّس + طالب)

> هتحتاج حسابين: حساب مدرّس وحساب طالب. الجلسة دقيقتين بس، فالأسهل
> تجرب على جهازين (موبايل + Emulator مثلًا)، أو تبدّل الحسابات بسرعة
> على نفس الجهاز. على الـ Emulator تقدر تظبط الموقع من
> **Extended controls → Location**.

**كمدرّس:**

1. اعمل حساب جديد (Sign up) واختار دور **Teacher**.
2. اعمل كلاس جديد (اسم + مادة). هيظهر لك **Join Code** و **QR Code**
   بتوع الكلاس — دول اللي الطالب هينضم بيهم.
3. افتح الكلاس واختار وضع الجلسة:
   - **Mode 1 Punch-In:** ظبط الـ Radius (من 10 لـ 100 متر، الافتراضي 25).
   - **Mode 2 Quiz:** افتح Quiz Builder الأول واكتب 5 أسئلة (كل سؤال
     4 اختيارات وحدد الإجابة الصح)، احفظ، وبعدين ارجع ابدأ الجلسة.
4. دوس **Start session**. هيتسجل موقعك الحالي ووقت البداية، والجلسة
   هتخلص بعد دقيقتين بالظبط. هتتنقل للوحة المتابعة (Live Dashboard)
   فيها عدّاد دائري وقائمة الحضور بتتحدث لحظيًا (Present / Rejected
   ودرجة الكويز لو Mode 2).

**كطالب:**

1. اعمل حساب جديد واختار دور **Student** واكتب الرقم الجامعي والسكشن.
2. انضم للكلاس بإدخال الـ Join Code، أو دوس Scan QR وامسح كود المدرّس.
3. لما الجلسة تبدأ هيظهر بانر **Session Active** مع العدّاد التنازلي.
4. افتح الجلسة:
   - **Mode 1:** دوس **PUNCH IN**. لو إنت جوه النطاق هتتسجل Present،
     ولو بره هتظهر رسالة Outside the area ويتسجل المحاولة Rejected.
     المحاولة الواحدة بس هي اللي بتتسجل — لو دوست تاني هيظهر
     Already recorded.
   - **Mode 2:** جاوب الـ 5 أسئلة (زرار Submit مش هيتفعّل غير لما
     تجاوب الخمسة) وابعت قبل ما الوقت يخلص وإنت جوه النطاق. الدرجة
     من 5 وحالة الحضور هيتخزنوا وهيظهروا لك في شاشة النتيجة.
5. لو الوقت خلص قبل ما تبعت، هتظهر رسالة Session expired ومش هيتسجل
   سجل جديد.

**حالات مهمة تجربها:** رفض إذن الموقع، قفل الـ GPS، الطالب بره النطاق،
انتهاء الجلسة، ومحاولة التسجيل مرتين. كل حالة ليها رسالة واضحة في
التطبيق بدل ما يكراش.

---

## ميزة الذكاء الاصطناعي (AI)

الميزة المختارة هي **مسح QR Code على الجهاز نفسه (On-device)** باستخدام
**ML Kit Barcode Scanning** عن طريق باكدج `mobile_scanner`: الطالب
يمسح QR الكلاس اللي المدرّس عارضه، والتطبيق يقرأ الـ Join Code ويضمّه
للكلاس.

- المعالجة كلها على الموبايل، فمفيش **API Key** أصلًا ومفيش حاجة سرية
  تتسرب من الكود، وبتشتغل من غير إنترنت (الانضمام نفسه بس هو اللي
  محتاج إنترنت عشان يكتب في Firestore).
- إذن الكاميرا بيُطلب بس لما الطالب يفتح شاشة المسح.

## بنية المشروع (Feature-based زي shop_app + MVVM + Repository)

```
lib/
  core/
    theme/        app_theme (الألوان والثيم)
    utils/        attendance_rules (Radius/Expiry/Score)
    error/        app_exception
    widget/       state_card (ودجت مشتركة)
    common/ constants/ di/ dialogs/ enum/ extensions/
    logger/ network/ storage_helper/   (محجوزة زي shop_app)
  feature/
    auth/
      data/model/app_user_dto
      data/repo/auth_repo_imp
      domain/entities/app_user_entity
      domain/repo/auth_repo_interface
      domain/use_case/
      presentation/view/screens/auth_screen
      presentation/view/widget/
      presentation/view_model/auth_view_model
    classes/      نفس التقسيمة: create/teacher/student classes
                  + qr_scanner + class_card widget
    attendance/   start session, punch-in, live dashboard, states
                  + countdown_ring, session_active_banner
                  + teacher/student view models
                  + session/location repo interface + imp
    quiz/         quiz + quiz builder screens, quiz_question_dto
    profile/      result + profile screen
    app_section/  view/app_section_screen (التنقل الرئيسي)
  app.dart        توصيل الـ Providers والـ ViewModels (MultiProvider)
  main.dart       تهيئة Firebase وتشغيل التطبيق
test/
  fakes.dart                  Fake Repositories مكتوبة يدويًا
  attendance_rules_test.dart  Unit tests للمنطق النقي
  view_model_test.dart        ViewModel tests بالـ Fakes
  widget_test.dart            Widget tests للشاشات
firestore.rules   قواعد أمان Firestore (التحقق على السيرفر)
docs/             توثيق التغطية والأمان (coverage-and-security.md)
```

القاعدة الأساسية: مفيش كود Firestore أو Location جوه الـ Widgets.
الشاشة بتكلم الـ ViewModel، والـ ViewModel بيكلم الـ Repository، وعشان
كده التيستات تقدر تستبدل الـ Repositories الحقيقية بـ Fakes.

## ملاحظة صريحة عن حالة المشروع

الكود والتيستات والتوثيق جاهزين في المشروع ده، لكن الحاجات دي لسه لازم
تتعمل من جهازك وتتضاف للتقرير بنفسك، ومش موجودة هنا:

- **Screenshots** من التطبيق وهو شغال عندك (ولازم يظهر اسمك أو رقمك
  الجامعي، مثلًا في شاشة البروفايل)، بما فيها Screenshot ناتج
  `flutter test` وهو ناجح.
- **قياسات الأداء** (Frame rate / Jank من DevTools أو Performance
  Overlay، وزمن استجابة ميزة الـ AI على 10 مرات) ونسبة الـ Coverage
  الفعلية من `flutter test --coverage`.
- **التقرير نفسه** (R1–R10) وإجابات الـ 16 سؤال بخط الإيد، ولينك
  GitHub وفيديو الديمو.

مفيش أي أرقام أو نتائج أو لينكات متلفقة في المشروع — أي حاجة من دول
هتتكتب في التقرير لازم تيجي من تشغيلك وقياسك إنت.
