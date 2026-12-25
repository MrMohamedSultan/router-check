# My RTR — تطبيق إدارة الراوتر (Flutter)

تطبيق أندرويد و iOS بيدير راوتر البيت من الموبايل: يعرض الأجهزة المتصلة، يحظر ويفك الحظر، يغيّر اسم الشبكة وكلمة السر، ويقيس السرعة. الواجهة عربي (RTL) وإنجليزي، نهاري وليلي، والتطبيق بيتكلم مع الراوتر مباشرة على الشبكة المحلية فقط (مفيش سيرفر خارجي).

المشروع اسمه `router_check` وحزمة أندرويد `com.myrtr.router_check`.

## اللي شغّال في النسخة دي (0.1.0)

- اكتشاف الراوتر: بيقرا IP الموبايل، يجرّب عناوين الجيت واي المعتادة على نفس الشبكة (`.1`، `.254`، `192.168.100.1`، `192.168.8.1`، …)، ويقرا عنوان صفحة الدخول واسمها ويحاول يتعرّف على الماركة من كلمات الصفحة.
- طبقة محوّلات: واجهة واحدة `RouterAdapter` وكل ماركة في ملف لوحدها (`lib/adapters/brands/`). المعرفة الخاصة بكل موديل (مسارات الصفحات، أسماء الحقول، طريقة تشفير كلمة السر، شكل جدول الأجهزة) موجودة في ملفات JSON في `assets/profiles/` مش في الكود.
- ١١ بروفايل لـ ١٠ ماركات: Tianyi (نسختين: ZTE و Huawei ONT)، TP-Link (المحوّل المرجعي الكامل)، ZTE، Huawei، Tenda، D-Link، Mercusys، Netgear، Xiaomi، Asus، Linksys.
- قائمة الأجهزة: اسم، IP، MAC، ونوع الجهاز (تقدير من الاسم أو بادئة MAC)، مع تحديث تلقائي كل ٢٠ ثانية وتحديث يدوي.
- حظر/فك حظر جهاز، وإضافة MAC يدويًا للحظر حتى لو الجهاز مش متصل.
- تغيير SSID وكلمة السر وإخفاء الشبكة (لو الراوتر بيدعم).
- اختبار سرعة (تنزيل/رفع/بينج) من غير أي مكتبة مدفوعة — بيستخدم سيرفرات Cloudflare العامة.
- شاشة تشخيص: بتطلع تقرير نصي بمسارات الصفحات وأسماء حقول الفورم وأنواعها، من غير أي باسورد أو توكن، ويتشارك كملف.
- وضع تجربة (Demo) ببيانات وهمية عشان تجرب التطبيق من غير راوتر.
- إعلانات AdMob (بانر + بيني) بمكان جاهز لنسخة VIP بدون إعلانات.

## اللي لسه ناقص / حدود معروفة

1. **البروفايلات مبنية على توثيق عام لواجهات الماركات، ومحدش جرّبها على راوتر حقيقي** (مفيش اتصال براوتر من بيئة التطوير). الأرجح إن بعض الموديلات تحتاج ضبط مسارات/حقول — وده بالظبط اللي شاشة التشخيص اتعملت عشانه.
2. **Tianyi أولوية**: البروفايلين بيغطّوا أشهر واجهتين (ZTE `getpage.gch` و Huawei `login.cgi`). لو موديله مختلف، التقرير بيقول المسارات والحقول الحقيقية، وبعدها التعديل بيبقى في JSON في دقايق.
3. الحظر بيتعمل عن طريق قائمة MAC filter في البروفايل. بعض الراوترات بتسميها Blacklist أو Access Control وليها مسار مختلف — بيتظبط من البروفايل.
4. مفيش إعادة تشغيل للراوتر ولا إعدادات WAN/بورت فورواردينج في الـMVP.
5. اختبار السرعة تقديري (سيرفر واحد، من غير ضبط multi-stream زي تطبيقات Ookla).
6. نسخة iOS جاهزة للبناء على ماك (`ios/`)، لكن محتاجة Pods وتوقيع من Xcode — مش اتبنت هنا.

## البنية

```
lib/
  main.dart                 نقطة البداية: تحميل الإعدادات والبروفايلات ثم تشغيل التطبيق
  app.dart                  MaterialApp، اللغات، الثيم، التبويبات
  core/
    i18n.dart               كل نصوص الواجهة عربي/إنجليزي
    theme.dart              ثيم نهاري/ليلي
    http.dart               طبقة HTTP + كوكيز + Basic auth (dart:io)
    discovery.dart          اكتشاف الجيت واي وتحديد الماركة
    speedtest.dart          قياس البينج والتنزيل والرفع
    diagnostics.dart        بناء تقرير التشخيص (من غير أسرار)
    utils.dart              تحقق MAC/IP وتقدير نوع الجهاز
  data/
    models.dart             RouterDevice, WifiConfig, RouterInfo, AppSettings...
    stores.dart             الإعدادات (SharedPreferences) والدخول (Keychain/Keystore)
    profile_repository.dart تحميل ملفات assets/profiles
  adapters/
    router_adapter.dart     الواجهة المشتركة لكل الماركات
    base_adapter.dart       HTTP مشترك
    model_profile.dart      نماذج قراءة البروفايل من JSON
    profile_engine.dart     المحرّك اللي بينفّذ البروفايل (دخول/أجهزة/حظر/واي فاي)
    registry.dart           اختيار المحوّل المناسب للراوتر
    mock_adapter.dart       بيانات تجريبية
    brands/*.dart           ملف لكل ماركة
  services/
    app_state.dart          حالة التطبيق (ChangeNotifier)
    ads.dart                AdMob
  ui/screens, ui/widgets    الشاشات والمكوّنات
assets/profiles/*.json      إعداد كل موديل (المسارات والحقول)
test/router_test.dart       اختبارات الوحدة
docs/                       سياسة الخصوصية ودليل النشر
```

## إزاي تضيف ماركة جديدة

1. اعمل ملف `lib/adapters/brands/mybrand_adapter.dart`:

```dart
import '../profile_engine.dart';

class MyBrandAdapter extends ProfileBasedAdapter {
  MyBrandAdapter(super.http, super.endpoint, super.profile);
  @override
  String get brand => 'MyBrand';
}
```

2. اعمل ملف بروفايل `assets/profiles/mybrand.json` (نفس شكل الملفات الموجودة)، وأضف مساره في `lib/data/profile_repository.dart` (قائمة `assetPaths`) وسجّل الماركة في `_builders` في `lib/adapters/registry.dart`.
3. ضيف الملف في `pubspec.yaml` تحت `assets:` (المجلد كله متضمّن بالفعل، فمش محتاج خطوة لو الملف جوه `assets/profiles/`).

## إزاي تضيف موديل جديد لنفس الماركة (من غير كود)

1. شغّل شاشة **التشخيص** وانت متصل على شبكة البيت، واضغط **ابدأ التشخيص**، وبعدين **شارك التقرير**.
2. من التقرير هتشوف لكل صفحة: المسار، الحالة، عنوان الصفحة، الفورم وأكشنها، وأسماء الحقول وأنواعها، والجداول وعدد صفوفها.
3. انسخ أقرب بروفايل موجود لنفس الماركة في `assets/profiles/`، غيّر `id` و`label`، وظبّط:
   - `loginPaths` و`login.submitPath` و`login.userField` و`login.passField` و`passEncoding` (`plain` / `sha256` / `md5` / `base64`).
   - لو الصفحة فيها توكن متغيّر: `tokenField` + `tokenPattern` (Regex وفيه group واحد للقيمة).
   - `successMarkers` / `failureMarkers`: نص موجود في الصفحة لما الدخول ينجح أو يفشل.
   - `devices.path` و`parser`:
     - `htmlTable` مع `columns` (اسم/IP/MAC أرقام الأعمدة).
     - `jsArray` مع `jsArrayVar` و`jsRecordSize` و`jsFieldOrder`.
     - `json` مع `jsonListKey` و`jsonFields`.
     - `regex` مع `regexPattern` و`regexGroups`.
   - `block`: `mode: macFilter` مع `pagePath` و`submitPath` و`listPattern` و`listField`، أو `mode: deviceAction` مع `blockPathTemplate` / `unblockPathTemplate` (فيهم `{{mac}}`).
   - `wifi`: `getPath` و`setPath` و`getPatterns` (Regex لكل من ssid/password/hidden) و`setFields`.
4. شغّل التطبيق تاني وجرّب. مفيش حاجة محتاجة إعادة بناء إلا لو أضفت ماركة جديدة بكود.

## البناء

### أندرويد

```bash
flutter pub get
flutter build apk --debug        # APK موقّع بمفتاح الـdebug
flutter build appbundle --release # للنشر على Google Play (محتاج keystore)
```

ملاحظات البيئة: اتبنى بنجاح بـ Flutter 3.50.4 و JDK 17 و Android SDK 36 (compileSdk من Flutter) وminSdk 24. لو الجهاز اللي بتبني عليه ذاكرته قليلة، خلي `android/gradle.properties` زي ما هو (`-Xmx1280m`) عشان Gradle ميتقتلش.

### iOS

```bash
cd ios && pod install && cd ..
flutter build ios --release
```

محتاج ماك + Xcode + حساب Apple Developer. الـInfo.plist فيه بالفعل:
`NSLocalNetworkUsageDescription` (مطلوب للوصول للراوتر المحلي)، `NSAppTransportSecurity` للسماح بـHTTP المحلي، `NSUserTrackingUsageDescription` و`GADApplicationIdentifier` للإعلانات.

## الإعلانات و VIP

- كل الأماكن بتستخدم **معرّفات جوجل التجريبية** حاليًا:
  - بانر: `ca-app-pub-3940256099942544/6300978111`
  - بيني: `ca-app-pub-3940256099942544/1033173712`
  - App ID: `ca-app-pub-3940256099942544~3347511713`
- قبل النشر: اعمل حساب AdMob، اعمل وحدتين إعلان للتطبيق، وغيّر الأربعة أرقام في `lib/services/ads.dart` و`android/app/src/main/AndroidManifest.xml` و`ios/Runner/Info.plist`.
- `AdsService.countAction()` بيعدّ الأحداث المهمة (حظر/فك حظر/تبديل تبويب) وبيعرض بيني كل ٤ أحداث.
- VIP: `settings.vip` بيطفي الإعلانات بالكامل (البانر مش بيتبني أصلًا). الشاشة فيها عنصر "إزالة الإعلانات (VIP)" بحالة "قريبًا" — لما تجهز الاشتراك، اربط `vip` بحالة الشراء (in_app_purchase) بدل الـplaceholder.

## النشر على المتجرين

### Google Play
1. غيّر `applicationId` لو حبيت (الافتراضي `com.myrtr.router_check`)، وزوّد `version` في `pubspec.yaml`.
2. اعمل keystore: `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`، وحط `key.properties` وربطه في `android/app/build.gradle.kts` (متسجّلش الملفات دي في git).
3. `flutter build appbundle --release`.
4. في Play Console: App content → Data safety:
   - بيجمع: Device or other IDs (Advertising ID) — للإعلانات، مش مشفّر، بيتشارك مع Google AdMob.
   - مش بيجمع: موقع، جهات اتصال، رسايل، صور.
   - بيانات الراوتر (IP/SSID/الأجهزة) بتتعالج على الجهاز ومش بتتبعت لأي سيرفر — اذكر ده في الوصف.
5. محتاج **سياسة خصوصية منشورة على لينك عام** (استخدم `docs/privacy-policy-ar.md` أو الإنجليزي، وانشرها على GitHub Pages أو موقعك).
6. Ads declaration: "contains ads" = نعم. Target audience: 13+ (أو حسب سياستك) عشان إعلانات AdMob.
7. لو هتستهدف الاتحاد الأوروبي: لازم Consent Management Platform (UMP SDK) قبل جمع الـAdvertising ID.

### App Store
1. Bundle ID منفصل، وتوقيع Distribution، وArchive من Xcode.
2. App Privacy (Nutrition Label): Identifiers → Device ID (للإعلانات)، Usage Data لو هتضيف analytics.
3. `NSUserTrackingUsageDescription` موجود، واطلب ATT قبل تهيئة الإعلانات المخصصة.
4. سياسة الخصوصية بنفس اللينك.

## الأمان

- مفيش أي بيانات دخول راوتر في الكود أو في الريبو. البروفايلات فيها أسماء حقول بس.
- كلمة السر بتتخزن فقط لو المستخدم فعّل "احفظ بيانات الدخول"، وبتتحفظ في Android Keystore / iOS Keychain عن طريق `flutter_secure_storage`، مش في SharedPreferences.
- تقرير التشخيص بيستثني قيم الحقول والكوكيز والتوكنات.
- التطبيق بيفتح HTTP محلي (cleartext) للراوتر فقط؛ ده مطلوب لأن معظم الراوترات مالهاش شهادة TLS صالحة.

## الاختبارات

```bash
flutter test
```

بتغطي: تحقق MAC/IP، تقدير نوع الجهاز، قراءة البروفايل، ودورة كاملة على المحوّل التجريبي (دخول/أجهزة/حظر/فك حظر/واي فاي).

## الترخيص

خاص — كل الحقوق محفوظة.
