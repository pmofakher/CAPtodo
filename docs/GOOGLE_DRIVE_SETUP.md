# راه‌اندازی سینک گوگل‌درایو / Google Drive sync setup

کلاینت دسکتاپ در تنظیمات محلی این محیط آماده است؛ اطلاعات آن در گیت ثبت نمی‌شود.
نسخه بدون تنظیمات، ورود غیرفعال دارد. ورود و بازیابی واقعی بین دستگاه‌ها باید
بعد از تکمیل تنظیمات حساب گوگل بررسی شوند.

The sync implementation needs your own Google Cloud OAuth clients. Unconfigured
builds disable sign-in. Real account authorization and device-to-device restore
have not yet been tested with production credentials.

## ۱. پروژه گوگل / Google project

1. در [Google Cloud Console](https://console.cloud.google.com/) یک پروژه بسازید.
2. **Google Drive API** را در همان پروژه فعال کنید.
3. بخش **Google Auth Platform / OAuth consent screen** را با نام CAP ToDo تنظیم کنید.
   برای حالت Testing، آدرس حساب‌های آزمایشی را در Test users اضافه کنید.
4. همه کلاینت‌های ویندوز، لینوکس، مک، اندروید و iOS باید به **همین پروژه** تعلق
   داشته باشند تا به فضای داده اختصاصی مشترک برنامه دسترسی داشته باشند.

Create one Google Cloud project, enable Drive API, configure consent, and add test
users while the app is in Testing. Keep every platform's OAuth client in that same
project. Google can require consent/publishing configuration before broad release;
testing-mode refresh-token lifetimes may also be limited by Google policy.

Only these scopes are requested:

- `https://www.googleapis.com/auth/drive.appdata`
- `https://www.googleapis.com/auth/userinfo.email`

برنامه به کل فایل‌های درایو دسترسی نمی‌خواهد. داده‌ها داخل `appDataFolder` ذخیره
می‌شوند و در فهرست عادی فایل‌های درایو ظاهر نمی‌شوند.

The app uses its private application-data space, not unrestricted Drive access.
See Google's [app-data guide](https://developers.google.com/workspace/drive/api/guides/appdata).

## ۲. ویندوز، مک و لینوکس / Desktop

در Credentials یک **OAuth Client ID** از نوع **Desktop app** بسازید. Client ID و
Client secret همان کلاینت نصب‌شونده را در فایل تنظیمات محلی قرار دهید. از کلاینت
Web یا Service Account برای ورود دسکتاپ استفاده نکنید.

Create a **Desktop app** OAuth client. The app opens the system browser and uses
a temporary IPv4 loopback callback, random state, and PKCE S256. It closes the
listener on completion/cancellation or after three minutes. The installed-app
client secret is not a confidential server credential, but keep the local config
out of source control. OAuth refresh credentials are kept in OS secure storage,
never in calendar JSON, snapshots, or the Git repository.

PowerShell:

```powershell
Copy-Item -LiteralPath 'config/google_oauth.example.json' -Destination 'config/google_oauth.json'
```

فایل جدید را ویرایش کنید؛ مقادیر کلاینت را وارد کنید. سپس:

```powershell
& 'C:\src\flutter\bin\flutter.bat' pub get
& 'C:\src\flutter\bin\flutter.bat' run -d windows --dart-define-from-file=config/google_oauth.json
```

For release builds, use the same `--dart-define-from-file` option with
`flutter build windows`. Windows native builds still need a complete Visual Studio
C++ toolchain, Flutter desktop artifacts, and plugin symlink support. macOS needs
normal signing/keychain capability setup. Linux builds need the secure-storage
plugin's libsecret development/runtime dependencies.

## ۳. اندروید و iOS / Mobile

برای APK امضاشده این پروژه، شناسه package و SHA-1 آماده و مراحل دقیق در
[راهنمای اندروید](ANDROID_BUILD.md#ورود-گوگل) ثبت شده‌اند.

- **Android:** شناسه نهایی package و SHA fingerprint نسخه Debug و Release را
  برای کلاینت Android در همان پروژه ثبت کنید. یک OAuth client نوع Web برای
  `GOOGLE_ANDROID_SERVER_CLIENT_ID` بسازید؛ شناسه عمومی است و server secret را
  داخل برنامه قرار ندهید. تنظیمات [پلاگین Android](https://pub.dev/packages/google_sign_in_android)
  باید کامل شوند. مجوز اینترنت در Manifest اضافه شده است.
- **iOS:** یک کلاینت iOS با bundle identifier نهایی بسازید و `GOOGLE_IOS_CLIENT_ID`
  را تنظیم کنید. URL scheme معکوس Client ID را طبق
  [راهنمای پلاگین iOS](https://pub.dev/packages/google_sign_in_ios) به Runner اضافه
  کنید؛ تنظیمات Keychain و signing را هم طبق
  [secure-storage guide](https://pub.dev/packages/flutter_secure_storage) تکمیل کنید.

Mobile uses the native Google Sign-In SDK, not a desktop loopback callback. The
platform IDs, certificates, reversed iOS URL scheme, signing, and keychain setup
must be supplied before testing real mobile login. The configuration template
does not guess or register these identifiers for you.

## ۴. تست و رفتار تعارض / Test and conflict behavior

1. در دستگاه اول وارد حساب گوگل شوید و «سینک اطلاعات» را بزنید.
2. روی نصب تازه دستگاه دوم، وارد **همان حساب** شوید. اطلاعات دریافت می‌شوند.
3. نسخه دریافت‌شده را تغییر دهید و دوباره سینک کنید؛ سپس دستگاه اول را سینک کنید.
4. اگر هر دو دستگاه مستقل تغییر کرده باشند، برنامه انتخاب نسخه را می‌پرسد.
5. قبل از دریافت، فایل محلی قبلی در `CAPtodo/backups/` زیر پوشه داده برنامه ذخیره
   می‌شود. در خطای دریافت/هش یا تغییر محلی هم‌زمان، جایگزینی انجام نمی‌شود.

Snapshots are immutable Drive files. Parent file IDs detect concurrent branches;
explicit conflict resolution creates a new snapshot without deleting old versions.
No field-level automatic merge is implemented. SHA-256 checks file integrity; it
is **not content encryption**. Delivery receipts stay on each device. The public
author-advice feed is separate; only private author drafts belong to account data.

Official references: [native-app OAuth](https://developers.google.com/identity/protocols/oauth2/native-app),
[Drive app data](https://developers.google.com/workspace/drive/api/guides/appdata).

## رفع خطای Access blocked / 403

پیام «The app is currently being tested, and can only be accessed by
developer-approved testers» یعنی پروژه گوگل در حالت Testing است و جیمیل مورد
استفاده در فهرست آزمایش نیست. تغییر کد یا نصب مجدد برنامه این محدودیت را رفع نمی‌کند.

1. همان پروژه‌ای را در [Google Cloud Console](https://console.cloud.google.com/auth/audience)
   باز کنید که کلاینت دسکتاپ داخل آن ساخته شده است.
2. مسیر **Google Auth Platform → Audience → Test users → Add users** را باز کنید.
3. جیمیلی را که واقعاً برای ورود انتخاب می‌کنید اضافه و **Save** کنید؛ هر آزمایشگر
   باید جداگانه اضافه شود.
4. در برنامه «لغو ورود» را بزنید و دوباره با همان حساب وارد شوید.
5. در **Branding** نام نمایشی گوگل را نیز روی **CAP ToDo** بگذارید؛ تغییر نام
   داخل برنامه، نام صفحه رضایت گوگل را تغییر نمی‌دهد.

برای انتشار عمومی، تنظیمات Audience/Publishing و الزامات بررسی گوگل را تکمیل
کنید. دسترسی `drive.appdata` غیرحساس است؛ افزودن دسترسی کامل Drive برای رفع این
خطا لازم نیست. سیاست حساب سازمانی ممکن است محدودیت جداگانه‌ای داشته باشد.

The quoted 403 is an OAuth Testing allowlist rejection. Add the exact signing-in
account to Google Auth Platform → Audience → Test users in the project owning the
client, save, cancel the pending app login and retry. This is a Cloud Console
setting, not a local code fix. The app cannot change this allowlist. For a public
release, complete Google's applicable publishing/verification requirements.

Sources: [OAuth application states](https://developers.google.com/identity/protocols/oauth2/production-readiness/overview),
[Drive application-data scope](https://developers.google.com/workspace/drive/api/guides/appdata).
