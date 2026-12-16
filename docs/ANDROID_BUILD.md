# نسخه اندروید / Android release

فایل APK در [آخرین ریلیز](https://github.com/pmofakher/CAPtodo/releases/latest)
برای نصب مستقیم قرار می‌گیرد. APK جامع است و برای گوشی‌های ARM و دستگاه‌های
Android با پردازنده x86_64 به انتخاب فایل جداگانه نیاز نیست. هنگام نصب، در صورت
درخواست اندروید، اجازه نصب از همان مرورگر یا فایل‌منیجر را بدهید.

این اولین خروجی اندروید است: تقویم، تسک، زیرتسک، دارو، روتین، تم و ذخیره محلی
از کد مشترک استفاده می‌کنند. **اعلان صوتی و یادآوری پس‌زمینه اندروید هنوز
پیاده نشده‌اند.** ورود گوگل نیز تا تکمیل تنظیمات Android/Web در پروژه گوگل
فعال نیست. ساخته‌شدن APK به معنای آزمایش روی گوشی واقعی نیست.

## بیلد در GitHub Actions

گردش کار **Build Android** روی main یا با Run workflow اجرا می‌شود:

1. Java 21، Android SDK و Flutter 3.47.9 آماده می‌شوند.
2. بررسی کد و تست‌های Flutter اجرا می‌شوند.
3. کلید امضای ثابت از Secret رمزگذاری‌شده `CAPTODO_ANDROID_SIGNING_JSON` خوانده
   می‌شود؛ نبود کلید باعث توقف بیلد Release می‌شود و Debug جایگزین آن نمی‌شود.
4. یک APK Release برای arm64-v8a، armeabi-v7a و x86_64 ساخته می‌شود.
5. امضا، گواهی امضاکننده، شناسه برنامه، نسخه و سلامت APK بررسی می‌شوند.
6. APK، هش و اطلاعات گواهی عمومی در artifact با نام `CAP-ToDo-Android` قرار می‌گیرند.

Application ID ثابت: `com.pmofakher.captodo`

نسخه و شماره ساخت از `pubspec.yaml` خوانده می‌شوند. هر آپدیت باید همین شناسه
برنامه و همین کلید امضا را حفظ کند تا روی نصب قبلی نصب شود.

## نگهداری کلید امضا

کلید خصوصی محلی در `android/signing/captodo-release.jks` و رمز آن در
`config/android_signing_credentials.json` نگهداری می‌شوند؛ هر دو و همچنین
`android/key.properties` از گیت خارج‌اند. از کلید و رمز در محل امن دیگری هم
نسخه پشتیبان بگیرید؛ این فایل‌ها را در ریلیز، لاگ یا گیت عمومی قرار ندهید.
Secret گیت‌هاب شامل `keystoreBase64`، `password` و `alias` همان کلید است.

برای ساخت محلی، Android SDK و Java را نصب و فایل `android/key.properties`
را مطابق کلید موجود تنظیم کنید؛ سپس:

```sh
flutter pub get
flutter build apk --release --dart-define-from-file=config/google_android.json
```

فایل محلی تنظیمات Android فقط باید `GOOGLE_ANDROID_SERVER_CLIENT_ID` را داشته
باشد؛ برای بیلد آفلاین مقدار آن می‌تواند خالی باشد. کلید یا secret دسکتاپ
در APK اندروید قرار نمی‌گیرد.

## ورود گوگل

در همان پروژه Google Cloud که نسخه دسکتاپ استفاده می‌کند:

1. OAuth Client از نوع **Android** با package بالا و SHA-1 زیر ثبت کنید.
2. OAuth Client از نوع **Web application** بسازید؛ فقط Client ID آن را در
   `GOOGLE_ANDROID_SERVER_CLIENT_ID` از JSON تنظیمات محلی و Secret موجود
   `CAPTODO_GOOGLE_OAUTH_JSON` قرار دهید. Web client secret به APK نیاز ندارد.
3. پس از تنظیم، گردش کار Android را مجدداً اجرا کنید. در حالت Testing، حساب
   ورود باید در فهرست Test users همان پروژه باشد.

اثر انگشت گواهی عمومی Release:

```text
SHA-1: E8:3C:DB:B4:FF:9F:F6:A4:E1:CC:97:70:FF:D1:3D:68:11:8E:C0:0F
SHA-256: FE:92:59:43:EE:54:85:8F:FE:88:FE:67:AC:1A:85:6F:DF:6B:20:4C:88:C9:0A:D7:C3:0F:58:17:E6:32:FF:FF
```

## English

The first Android APK shares calendar/task/subtask/theme/local-storage code.
Android background/audio reminders are not implemented. Native Google sign-in
requires Android certificate registration plus a Web server client ID in the
same Cloud project as desktop; no desktop secret is embedded in the Android build.
The workflow builds a signed universal APK, verifies its certificate against the
original keystore, validates package/version/ABIs and uploads a download artifact.
Compilation and widget tests do not establish physical-device behavior.

References: [Flutter Android deployment](https://docs.flutter.dev/deployment/android),
[Android Google sign-in setup](https://pub.dev/packages/google_sign_in_android).
