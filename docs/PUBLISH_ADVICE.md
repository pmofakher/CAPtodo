# انتشار پند روز برای همه کاربران / Publishing author advice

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

2. در «پند روز»، پیش‌نویس بنویسید یا ویرایش کنید. تا قبل از انتشار، این‌ها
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

هر متن حداکثر ۶۰۰ نویسه و فایل حداکثر ۱۰۰۰ متن دارد. ۱۲۸ پند فایل
`CAP_Planning.docx` با حفظ ترتیب و متن، بدون علامت گلوله، وارد فایل عمومی شده‌اند.
کارت مربعی سایدبار تا پنج خط و صفحه «پند روز» همان پند را کامل نمایش می‌دهد.

## پند روز / Daily rotation

هر روز ساعت ۴ صبح به وقت تهران (UTC+03:30) پند بعدی، به ترتیب فایل، نمایش
داده می‌شود و تا ۴ صبح فردا ثابت می‌ماند. مبدأ گردش، ۱۵ دسامبر ۲۰۲۶ ساعت ۴
صبح برای اولین متن است؛ پس از آخرین متن، چرخه از اول شروع می‌شود. انتخاب تصادفی
و دکمه بعدی حذف شده‌اند. تغییر ساعت منطقه دستگاه تأثیری بر برنامه ندارد.
تایمر، نمایش را در برنامه باز به‌روز می‌کند؛ هنگام بازگشت برنامه از پس‌زمینه
هم روز دوباره بررسی می‌شود. آفلاین نیز انتخاب از متن‌های ذخیره‌شده انجام می‌شود.
دریافت متن‌های تازه، پند انتخاب‌شده امروز در برنامه باز را تغییر نمی‌دهد.
برای حفظ ترتیب گردش، متن‌های جدید را به انتهای فهرست اضافه کنید.

One message is selected in feed order per Tehran civil day, from 04:00 to 04:00
(UTC+03:30), independently of the device timezone. The first entry is anchored to
2026-12-15 at 04:00; the list wraps after its final entry. Both surfaces display
the same message, and the full page exposes its complete text. There is no random
selection or Next button. A boundary timer and resume check update running apps;
offline operation uses cached/bundled messages. Refresh keeps the running app's
current daily selection. Restarting with the same feed selects the same entry.
Append new entries to preserve publication order. Changing the feed length or
order can change the selection on subsequent launches; keep published entries
stable when coordinating updates across devices.
