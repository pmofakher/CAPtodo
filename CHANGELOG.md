# CAPtodo — گزارش تغییرات / Changelog

## 0.0.1+1 — 2026-12-13

- فارسی: نسخه اولیه در `pubspec.yaml` از مقدار پیش‌فرض Flutter به `0.0.1+1`
  تغییر کرد. این نسخه شروع شماره‌گذاری پروژه است؛ کامیت‌های قبلی بازنویسی نشدند.
- English: Replaced Flutter's default version with `0.0.1+1` in `pubspec.yaml`.
  This establishes the versioning baseline without rewriting previous commits.
- فارسی: قاعده افزایش یک واحد نسخه و شماره ساخت در هر کامیت جدید در `AGENTS.md`
  و README ثبت شد. پوش همان کامیت نسخه را دوباره افزایش نمی‌دهد.
- English: Recorded the per-commit patch and build-number increment policy in
  `AGENTS.md` and README. Pushing the same commit does not increment it again.
- فارسی: این تغییر فقط نسخه و مستندات را به‌روز می‌کند و رفتار برنامه تغییری ندارد.
- English: This update changes version metadata and documentation only; application
  behavior is unchanged.

## 2026-12-13 — راه‌اندازی اولیه / Initial setup

این گزارش تغییرات انجام‌شده در راه‌اندازی پروژه را ثبت می‌کند. در تغییرات بعدی،
یک بخش تازه با تاریخ، قسمت‌های تغییرکرده و نتیجه بررسی‌ها اضافه شود.

This log records the initial project changes. Future updates should add a dated
entry describing affected areas, additions, and validation results.

### کد مشترک / Shared application

- فارسی: پروژه Flutter با نام CAPtodo راه‌اندازی شد. نقطه ورود در `lib/main.dart`
  و ویجت اصلی در `lib/app.dart` قرار گرفت. صفحه اولیه نام برنامه را نمایش می‌دهد.
- English: Initialized the CAPtodo Flutter project with a shared entry point in
  `lib/main.dart` and the application widget in `lib/app.dart`. The initial screen
  displays the application name.
- فارسی: وابستگی‌ها، فایل قفل نسخه‌ها، تنظیمات تحلیل کد و قوانین نادیده‌گرفتن
  فایل‌های محلی و خروجی ساخت اضافه شدند. نمونه شمارنده و تست آن حذف شدند.
- English: Added dependency configuration, the lockfile, analyzer settings, and
  ignore rules for local files and build outputs. Removed the counter demo and
  its generated widget test.

### ویندوز / Windows

- فارسی: اجراکننده C++، تنظیمات CMake، منابع و آیکون پیش‌فرض اضافه شدند.
  عنوان پنجره و نام محصول CAPtodo تنظیم شد.
- English: Added the C++ runner, CMake configuration, resources, and default icon.
  Set the window title and product display name to CAPtodo.

### مک / macOS

- فارسی: پروژه Xcode، اجراکننده Swift، تنظیمات دسترسی و منابع پیش‌فرض اضافه شدند.
  نام محصول CAPtodo تنظیم شد.
- English: Added the Xcode project, Swift runner, entitlements, and default assets.
  Set the product name to CAPtodo.

### لینوکس / Linux

- فارسی: اجراکننده C++ و GTK، تنظیمات CMake و اتصال Flutter اضافه شدند.
  عنوان پنجره CAPtodo تنظیم شد.
- English: Added the C++/GTK runner, CMake configuration, and Flutter integration.
  Set the window title to CAPtodo.

### اندروید / Android

- فارسی: اجراکننده Kotlin، تنظیمات Gradle، مانیفست‌ها، صفحه شروع و آیکون‌های
  پیش‌فرض اضافه شدند. نام نمایشی برنامه CAPtodo تنظیم شد.
- English: Added the Kotlin runner, Gradle configuration, manifests, launch
  resources, and default icons. Set the application display name to CAPtodo.

### آی‌اواس / iOS

- فارسی: پروژه Xcode، اجراکننده Swift، تنظیمات Flutter، صفحه شروع و آیکون‌های
  پیش‌فرض اضافه شدند. نام نمایشی برنامه CAPtodo تنظیم شد.
- English: Added the Xcode project, Swift runner, Flutter configuration, launch
  screen, and default icons. Set the application display name to CAPtodo.

### مستندات و گیت / Documentation and Git

- فارسی: راهنمای ساختار پوشه‌ها و اجرای پروژه در README نوشته شد و این گزارش
  دوزبانه اضافه شد. ریپازیتوری Git محلی برای اتصال به مقصد زیر راه‌اندازی شد.
- English: Documented the folder structure and development commands in README,
  added this bilingual changelog, and initialized local Git for the remote below.
- Repository: https://github.com/pmofakher/CAPtodo

### بررسی‌ها و وضعیت فعلی / Validation and current status

- فارسی: اجرای `flutter analyze` بدون خطا پایان یافت. ساخت ویندوز هنگام دریافت
  ابزارها متوقف شد؛ فایل اجرایی نهایی هنوز تأیید نشده است. سایر پلتفرم‌ها نیز
  هنوز ساخته یا اجرا نشده‌اند.
- English: `flutter analyze` passed with no issues. The Windows build was stopped
  while downloading tools; a final executable has not been verified. Other
  platforms have not been built or run yet.
- فارسی: مدیریت کارها، ذخیره اطلاعات، همگام‌سازی و بسته نصبی هنوز پیاده‌سازی
  نشده‌اند. شناسه‌های پیش‌فرض `com.example.captodo` پیش از انتشار باید تعیین شوند.
- English: Task management, persistence, synchronization, and installers are not
  implemented yet. Default `com.example.captodo` identifiers need to be finalized
  before publication.
