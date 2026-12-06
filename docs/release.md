# إصدار نسخة release (التوقيع والنسخ)

هاد الملف بيشرح كيف تعمل مفتاح التوقيع (keystore) مرة وحدة، وكيف تبني نسخة release موقّعة.

> **مهم جداً:** المفتاح وكلمات السر **ما بينحطّوا بالـ git أبداً** (الريبو عام).
> `.gitignore` أصلاً بيتجاهل `*.jks` و `*.keystore` و `key.properties`.

## ليش بدنا مفتاح؟

أندرويد ما بيقبل تحديث تطبيق إلا إذا كان موقّع **بنفس المفتاح** اللي انوقّعت فيه النسخة المثبّتة.
لو بنيت release بدون `key.properties`، Gradle بيطبع تحذير وبيوقّع بمفتاح الـ debug
(مفتاح عشوائي خاص بكل جهاز). هاد منيح للتجربة، بس:
- نسخة موقّعة بمفتاح debug من جهاز ما بتقدر تحدّث نسخة من جهاز تاني.
- Google Play ما بيقبلها.

## ١. اعمل المفتاح (مرة وحدة بالعمر)

`keytool` بيجي مع الـ JDK (موجود مع Android Studio). من PowerShell:

```powershell
# لو keytool مش بالـ PATH، استخدم اللي جوا Android Studio:
# & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" ...
keytool -genkeypair -v `
  -keystore "$env:USERPROFILE\keys\daab-upload.jks" `
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 `
  -alias upload
```

(على macOS/Linux نفس الأمر بس بـ `\` بدل `` ` `` و `~/keys/daab-upload.jks`.)

رح يسألك كلمة سر للـ keystore وكم سؤال (الاسم وغيره، مش لازم يكونوا دقيقين).
**خلّي الملف برّا مجلد المشروع** (مثلاً `~/keys/`) عشان ما ينرفع بالغلط.

## ٢. اعمل `android/key.properties`

ملف نصي جنب `android/build.gradle.kts` (هو gitignored):

```properties
storePassword=<كلمة سر الـ keystore>
keyPassword=<كلمة سر المفتاح، غالباً نفسها>
keyAlias=upload
storeFile=C:/Users/<اسم المستخدم>/keys/daab-upload.jks
```

- `storeFile` ممكن يكون مسار كامل (الأفضل) أو نسبي لمجلد `android/app/`.
- على Windows استخدم `/` أو `\\` بالمسار، مش `\` لحالها.
- لو أي مفتاح من الأربعة ناقص، البناء بيوقف برسالة واضحة.

## ٣. ابنِ

```bash
flutter build apk --release --dart-define-from-file=env/dev.json
# أو لـ Google Play:
flutter build appbundle --release --dart-define-from-file=env/dev.json
```

لو ما شفت التحذير `android/key.properties not found`، يعني انوقّع بمفتاحك.
للتأكد:

```bash
keytool -printcert -jarfile build/app/outputs/flutter-apk/app-release.apk
```

## ٤. النسخ الاحتياطي (أهم خطوة)

لو ضاع المفتاح أو كلمة السر، **ما في طريقة** ترجّعهم، ولازم تنشر التطبيق من جديد كتطبيق تاني
(والمستخدمين بيخسروا التحديثات). فـ:

1. خزّن ملف `daab-upload.jks` بمكانين على الأقل برّا اللابتوب (مثلاً Google Drive + فلاشة).
2. خزّن كلمات السر بمدير كلمات سر (Bitwarden / 1Password / Google Password Manager)، **مش** بنفس مكان الملف.
3. اكتب الـ alias (`upload`) مع كلمة السر.
4. جرّب الاسترجاع مرة: انسخ الملف من النسخة الاحتياطية وابنِ فيه.

لو رح تنشر على Google Play: فعّل **Play App Signing**. ساعتها هاد المفتاح بيصير
"upload key" بس، ولو ضاع بتقدر تطلب من Google تبدله.

## ٥. لاحقاً: التوقيع من CI

الفكرة (مش مفعّلة لسا، شوف [`TODO.md`](TODO.md)): workflow بيشتغل على tag `v*`، بياخد الـ keystore
من GitHub Secrets كـ base64:

```bash
# محلياً، مرة وحدة (الملف الناتج gitignored، امسحه بعد ما تنسخه للـ secret):
base64 -w0 daab-upload.jks > daab-upload.jks.base64
```

وبيحط الـ secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`، وبيكتب `key.properties` وقت البناء.

## النسخ (version)

`versionName` و `versionCode` بيجوا من سطر `version:` بـ `pubspec.yaml`:

```yaml
version: 2.0.0+2   # versionName = 2.0.0 ، versionCode = 2
```

- **`versionCode` (الرقم بعد `+`) لازم يزيد مع كل نسخة بتنثبّت فوق القديمة**، وإلا أندرويد بيرفض التحديث.
- `versionName` للعرض بس (استخدم semver: كبير.متوسط.صغير).
- ممكن تتجاوزهم وقت البناء بدون تعديل الملف:
  `flutter build apk --release --build-name=2.0.0 --build-number=2`.
- قبل إصدار v2: غيّر `pubspec.yaml` لـ `2.0.0+2` (أو أكبر).

## R8 (تصغير الكود)

نسخة الـ release فيها `isMinifyEnabled` و `isShrinkResources`. القواعد اللي بتحمي
الـ plugins اللي بتستخدم reflection موجودة بـ `android/app/proguard-rules.pro`.
بعد أي بناء release جديد جرّب يدوياً:
- تنبيه مجدول بيوصل (وبعد إعادة تشغيل الجهاز كمان).
- مهمة workmanager الخلفية بتشتغل.
- ويدجت الشاشة الرئيسية بيتحدّث.

لو شي اشتغل بالـ debug وانكسر بالـ release، غالباً R8 شال class، ضيف `-keep` له.
