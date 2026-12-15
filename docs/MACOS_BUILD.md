# CAP ToDo برای مک / macOS build

خروجی `.app` از همان کد مشترک Flutter ساخته می‌شود. در GitHub Actions، گردش کار
**Build macOS** نسخه Release را روی runner مک Intel با macOS 15 و Flutter 3.47.9 می‌سازد، تست‌ها را
اجرا می‌کند و وجود هر دو معماری Apple Silicon و Intel و امضای محلی را بررسی می‌کند.
خروجی در artifact با نام `CAP-ToDo-macOS-universal` قرار می‌گیرد؛ ZIP داخل آن،
خود پوشه `CAP ToDo.app` را با ساختار و مجوزهای مک نگه می‌دارد.

## اجرای نسخه آزمایشی

1. ZIP برنامه را در مک استخراج و `CAP ToDo.app` را به Applications منتقل کنید.
2. این خروجی آزمایشی امضای محلی دارد؛ برای انتشار رسمی، امضای Developer ID و
   notarization اپل هنوز تنظیم نشده‌اند. برای نسخه‌ای که خودتان از همین پروژه
   ساخته‌اید، اجازه بازکردن را طبق تنظیمات Privacy & Security مک بدهید.
3. مجوز اعلان را هنگام درخواست بدهید؛ صدا و بنر از تنظیمات اعلان‌های مک پیروی می‌کنند.
4. با بستن پنجره، برنامه از نوار منو قابل دسترسی می‌ماند. **Exit completely**
   و Quit/Cmd+Q از مسیر ذخیره اطلاعات و خروج کامل عبور می‌کنند.
5. ورود گوگل از مرورگر سیستم و همان تنظیمات OAuth دسکتاپ استفاده می‌کند.
   خطای Testing/403 نیاز به اضافه‌شدن حساب در Test users پروژه گوگل دارد.

## تنظیمات ساخت

کلید `CAPTODO_GOOGLE_OAUTH_JSON` در Secrets ریپازیتوری، تنظیمات OAuth دسکتاپ را
برای runner فراهم می‌کند؛ مقدار آن در کد یا لاگ چاپ نمی‌شود. برای ساخت محلی،
Flutter و Xcode را نصب و تنظیمات محلی را مطابق `GOOGLE_DRIVE_SETUP.md` آماده کنید:

```sh
flutter pub get
flutter test
flutter build macos --release --dart-define-from-file=config/google_oauth.json
```

The shared source provides identical calendar/task/subtask/theme/sync behavior.
The macOS host adds UserNotifications with sound and a menu-bar status item;
closing hides the window, while full exit routes through Dart's save protection.
Permission prompts and real account sync require testing on the target Mac.
The CI artifact is ad-hoc signed, not Apple-notarized or App Store distributed.

References: [Flutter macOS deployment](https://docs.flutter.dev/deployment/macos),
[GitHub hosted runners](https://docs.github.com/en/actions/reference/runners/github-hosted-runners).
