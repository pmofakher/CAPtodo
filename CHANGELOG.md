# CAPtodo — گزارش تغییرات / Changelog

## 0.0.3+3 — 2026-12-13

- فارسی: فایل اصلی `logos/Golden Feather Mountain Emblem.png` به‌عنوان لوگو و
  آیکون رسمی CAPtodo اضافه شد و در سربرگ تقویم نمایش داده می‌شود. تصویر اصلی
  بدون تغییر نگه داشته شد؛ سایر تصاویر پوشه لوگو وارد این کامیت نشدند.
- English: Added `logos/Golden Feather Mountain Emblem.png` as the official CAPtodo
  logo and icon source, displaying it in the calendar header. Preserved the original
  image; other logo-folder images were not included in this commit.
- فارسی: آیکون ویندوز، پنج اندازه اندروید و مجموعه آیکون‌های مک و iOS تولید شد.
  برای لینوکس، تصویر پنجره و فایل‌های آیکون و لانچر برای بسته‌بندی اضافه شدند؛
  ثبت لانچر در سیستم بر عهده بسته نصبی آینده است.
- English: Generated the Windows ICO, five Android densities, and macOS/iOS icon
  catalogs. Added Linux window-icon loading and bundled launcher/icon resources
  for packaging; desktop registration remains the responsibility of a future installer.
- فارسی: تنظیمات تولید آیکون و اسکریپت تکرارپذیر اضافه شد. اسکریپت از تغییر
  ناخواسته تنظیم بولی Xcode توسط ابزار تولید آیکون جلوگیری می‌کند. فایل‌های
  تولیدشده ثبت پلاگین‌های FFI ویندوز و لینوکس هم به‌روز شدند.
- English: Added reproducible icon-generation configuration and a wrapper preserving
  an unrelated Xcode boolean affected by the generator. Refreshed generated Windows
  and Linux FFI plugin registration metadata.
- فارسی: اندازه‌های آیکون‌ها و نبود کانال شفافیت در iOS بررسی شدند. شش تست
  موجود و تحلیل کد بدون خطا گذشتند؛ نمایش آیکون در خروجی‌های نصب‌شده هنوز
  بررسی نشده است.
- English: Verified icon dimensions and opaque iOS assets. All six existing tests
  and static analysis passed. Installed native icon appearance remains unverified.

## 0.0.2+2 — 2026-12-13

### تقویم و تسک‌ها / Calendar and tasks

- فارسی: صفحه تقویم با چیدمان سه‌هفته‌ای مشابه تصویر مرجع اضافه شد. تعداد
  هفته‌های نمایشی بین یک تا چهار قابل انتخاب است؛ اطلاعات تصویر کپی نشده‌اند.
- English: Added a reference-inspired three-week calendar with one to four visible
  weeks. Personal task contents from the reference were not copied.
- فارسی: هر حرکت اسکرول، تقویم را با انیمیشن نرم ۴۲۰ میلی‌ثانیه‌ای یک هفته
  جابه‌جا می‌کند. رویدادهای متوالی ترک‌پد در یک حرکت ادغام می‌شوند. حرکت لمسی،
  دکمه هفته قبل و بعد و بازگشت به امروز هم اضافه شدند.
- English: Added smooth 420 ms weekly scrolling, coalescing trackpad packets into
  one weekly movement per gesture, vertical swipes, previous/next controls, and Today.
- فارسی: نمایش هم‌زمان تاریخ شمسی و میلادی و انتخاب تقویم اصلی اضافه شد.
  روز شروع هفته از تنظیمات قابل تغییر است و پیش‌فرض شنبه است.
- English: Displayed Jalali and Gregorian dates together, with a selectable primary
  calendar and configurable first weekday, defaulting to Saturday.
- فارسی: کلیک روی روز، پنجره ساخت تسک با عنوان اجباری، یادداشت و ساعت اختیاری
  و انتخاب رنگ باز می‌کند. تکمیل تسک و فهرست کامل روزهای شلوغ هم اضافه شدند.
- English: Day clicks open task creation with a required title, optional notes and
  time, and color selection. Added task completion and an overflow day list.

### ذخیره و بررسی‌ها / Storage and validation

- فارسی: ذخیره محلی تسک‌ها و تنظیمات در پوشه استاندارد داده‌های برنامه اضافه شد.
  نوشتن‌ها به ترتیب انجام می‌شوند و فایل موقت جایگزین فایل قبلی می‌شود؛ خطای
  خواندن مانع بازنویسی اطلاعات قبلی است و خطای ذخیره امکان تلاش مجدد دارد.
- English: Added local JSON persistence in the application-support directory,
  serialized writes with temporary-file replacement, non-destructive read-error
  handling, and save-error retry.
- فارسی: وابستگی‌های `shamsi_date` و `path_provider` و شش تست برای مرزهای تاریخ،
  ذخیره و بازیابی، انیمیشن اسکرول، ساخت و تکمیل تسک، تنظیمات در عرض کم و خطای
  ذخیره اضافه شدند. هر شش تست و تحلیل کد بدون خطا گذشتند.
- English: Added `shamsi_date` and `path_provider`, with six passing tests covering
  date boundaries, file persistence, animated weekly scrolling, task creation and
  completion, settings at narrow widths, and save retries. Static analysis passed.
- فارسی: پیش‌نمایش رابط با داده آزمایشی بررسی شد. ساخت اجرایی ویندوز هنوز
  تأیید نشده است: دریافت ابزارهای Flutter تکمیل نشده و استفاده از پلاگین‌ها
  به پشتیبانی symlink نیاز دارد. تنظیمات سیستم تغییر داده نشده‌اند.
- English: Inspected a rendered preview using sample data. Native Windows builds
  remain unverified: Flutter artifact downloads are incomplete and plugin builds
  require symlink support. System settings were not changed.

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
