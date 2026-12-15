# انتشار نصیحت‌ها برای همه کاربران / Publishing author advice

همه کاربران متن‌های منتشرشده شما را از `assets/public_advice.json` می‌خوانند.
برنامه در شروع، نسخه تازه را از GitHub دریافت و برای استفاده آفلاین ذخیره می‌کند؛
نسخه داخل بسته برنامه هم یک fallback است. هیچ‌یک از اطلاعات شخصی کاربران در این
فایل عمومی قرار نمی‌گیرد.

The app reads the same public author feed for every user. It fetches the GitHub
version on launch and via Refresh, caches the last valid response, and falls back
to bundled content. The public feed is independent of private Google Drive sync.

## نوشتن و انتشار / Author workflow

1. برای نمایش ابزار نویسنده، `ENABLE_ADVICE_EDITOR` را در فایل تنظیمات محلی
   `config/google_oauth.json` روی `true` بگذارید؛ یا اجرا کنید:

   ```powershell
   & 'C:\src\flutter\bin\flutter.bat' run -d windows --dart-define=ENABLE_ADVICE_EDITOR=true
   ```

2. در «نصیحت‌ها»، پیش‌نویس بنویسید یا ویرایش کنید. تا قبل از انتشار، این‌ها
   فقط پیش‌نویس‌های شما هستند و عمومی نمایش داده نمی‌شوند.
3. «خروجی برای انتشار» را بزنید، JSON را کپی کنید و با دکمه بازکردن فایل انتشار،
   محتوای فایل عمومی را به‌روز کنید. انتشار به حسابی با دسترسی ویرایش ریپازیتوری
   نیاز دارد؛ فعال‌بودن حالت نویسنده به‌تنهایی مجوز انتشار نمی‌دهد.
4. برای حفظ قاعده نسخه‌گذاری پروژه، تغییر فایل عمومی، افزایش patch/build در
   `pubspec.yaml` و گزارش فارسی/انگلیسی همان نسخه را در **یک کامیت** ثبت و پوش کنید.
5. کاربران در اجرای بعدی یا با «دریافت متن‌های تازه» نسخه جدید را می‌بینند.

The author-mode flag is an editing convenience, not an authorization boundary.
GitHub repository permissions enforce publishing rights. The application stores no
GitHub write token and cannot publish drafts silently. Release builds should leave
author mode disabled. A feed URL override is available via `ADVICE_FEED_URL` and
must use HTTPS. The default feed is public, so publish only intended public text.

## قالب فایل / Format

```json
{
  "version": 1,
  "messages": [
    "متن اول شما",
    "متن دوم شما"
  ]
}
```

هر متن حداکثر ۶۰۰ نویسه و فایل حداکثر ۱۰۰۰ متن دارد. کارت مربعی سایدبار تا
پنج خط نمایش می‌دهد؛ متن طولانی در صفحه نصیحت‌ها کامل دیده می‌شود. در شروع یک
متن انتخاب می‌شود و دکمه بعدی، متن دیگری را نمایش می‌دهد. فایل اولیه عمداً خالی
است تا فقط نوشته‌های خود شما منتشر شوند.
