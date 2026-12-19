# CAP ToDo — گزارش تغییرات / Changelog

## 0.1.0+21 — 2026-12-19

- فارسی: سایدبار به حالت آیکونی جمع می‌شود. ترتیب آن تقویم، لیست‌ها، روتین‌ها
  و امتیازهاست و بخش داروها از داخل لیست‌ها باز می‌شود.
- English: Add an icon-only collapsed sidebar. Order destinations as Calendar,
  Lists, Routines and Scores, with medication management inside Lists.
- فارسی: همگام‌سازی کنار عنوان ماه تقویم قرار گرفت و «ورود به حساب» در پایین
  سایدبار قرار دارد. راهنمای میان‌بر و رنگ اولویت در ویندوز، مک و لینوکس
  نمایش داده می‌شود. نوشتهٔ یادآوری و بستن پنجره از پایین صفحه حذف شد.
- English: Move sync beside the calendar month heading and keep account
  sign-in at the bottom of the sidebar. Show shortcuts and the priority
  legend on Windows, macOS and Linux. Remove the reminder footer text.
- فارسی: تم هخامنشی پیش‌فرض شد. ساخت و ویرایش روتین عنوان مشخص دارد و
  تاریخ و ساعت با آیکن تقویم باز می‌شود. اولویت تسک تنها با رنگ انتخاب
  می‌شود. وضعیت‌های تسک به در انتظار، انجام شده و انجام نشده محدود شدند.
  وضعیت «زمان دیگر» از داده‌های قبلی به در انتظار تبدیل می‌شود.
- English: Default to the Achaemenid palette. Use dedicated routine editor
  titles, calendar icon pickers and color-only task priority controls. Tasks
  have three statuses, and legacy deferred tasks load as pending.

- فارسی: هر ۹۲ تست Flutter، از جمله سایدبار جمع‌شده، ناوبری اندروید و
  مهاجرت وضعیت، پاس شدند. تحلیل Dart ایرادی گزارش نکرد.
- English: All 92 Flutter tests passed, including collapsed sidebar, Android
  navigation and status migration. Dart analysis reported no issues.

## 0.0.20+20 — 2026-12-19

- فارسی: دکمهٔ «وارد کردن CSV» در تنظیمات اضافه شد. بکاپ TickTick با
  پیش‌نمایش، پشتیبان‌گیری محلی و جلوگیری از ورود دوباره به لیست‌ها اضافه
  می‌شود. نام لیست، ستون، زیرتسک، وضعیت، اولویت و تاریخ‌های تسک منتقل می‌شوند.
- English: Add a CSV import button in Settings for TickTick backups, with a
  preview, local backup and duplicate detection. Preserve list membership,
  section names, subtasks, statuses, priorities and task dates.
- فارسی: یادداشت‌ها و تسک‌های بدون موعد در لیست خود باقی می‌مانند. ورود
  فایل به‌صورت محلی انجام می‌شود و عملیات همگام‌سازی را اجرا نمی‌کند.
- English: Keep notes and undated tasks in their lists. Import writes to the
  local profile and does not start synchronization.

- فارسی: هر ۹۰ تست Flutter، از جمله نگاشت CSV، پشتیبان‌گیری و ورود مجدد،
  موفق بود و تحلیل Dart خطایی گزارش نکرد.
- English: All 90 Flutter tests passed, including CSV field mapping, local
  backups and reimport behavior. Dart analysis reported no issues.

## 0.0.19+19 — 2026-12-18

- فارسی: شناسهٔ کامل و تأییدشدهٔ اکشن بارگذاری بستهٔ ویندوز ثبت شد. اجرای
  قبلی در مرحلهٔ آماده‌سازی GitHub Actions متوقف شده بود. هر سه گردش‌کار
  از همان شناسهٔ کامل استفاده می‌کنند.
- English: Pin the Windows artifact uploader to the verified full action
  commit. GitHub rejected the truncated reference before any compilation.
  All three workflows now use the same validated uploader reference.

## 0.0.18+18 — 2026-12-18

- فارسی: لیست دلخواه و ۹ دستهٔ آماده برای تسک‌ها اضافه شد. عضویت و وضعیت
  هر تسک در صفحهٔ لیست و تقویم مشترک است. جست‌وجوی تقویم عنوان، یادداشت و
  زیرتسک‌ها را با حفظ رنگ اولویت نمایش می‌دهد.
- English: Add custom task lists and nine category templates. List and calendar
  views share task state. Inline calendar search matches titles, notes, and
  subtasks while showing the original priority colors.
- فارسی: امتیاز اختیاری تسک با تاریخ انجام ثبت می‌شود. گزارش امتیاز هفتگی،
  ماهانه و سالانه برای تاریخ انتخابی در دسترس است و برداشتن تیک امتیاز را
  از جمع کم می‌کند.
- English: Record optional task points on the completion date and show weekly,
  monthly, and yearly totals for the selected date. Undoing completion removes
  the points from the totals.
- فارسی: روتین‌ها یک نمای کارتی با ثبت روزانه، روزهای ثابت یا هدف هفتگی/ماهانه،
  نمایش پیشرفت و مقایسه با ماه قبل دارند. داده‌های قبلی خوانده می‌شوند و
  گزینه‌های جدید در نسخه‌های Google Drive هم ذخیره می‌شوند.
- English: Add a card-based routine view with daily check-ins, fixed weekdays
  or weekly/monthly goals, progress, and previous-month comparison. Preserve
  reads of older data and include the new fields in Drive snapshots.

- فارسی: ۸۵ تست Flutter و چهار تست بسته‌بندی اندروید در بررسی محلی موفق
  بودند. گردش‌کار ویندوز، بستهٔ Release را بعد از پوش می‌سازد و فایل‌های
  ضروری برنامه را پیش از بارگذاری بررسی می‌کند.
- English: All 85 Flutter tests and four Android packaging tests passed locally.
  The Windows workflow builds a Release bundle after pushing and verifies the
  required app files before uploading it.

## 0.0.17+17 — 2026-12-16

- فارسی: خواندن اثر انگشت امضا با قالب جدید Build Tools 37 سازگار شد. اجرای
  قبلی APK Release را ساخت و امضا تأیید شد، اما بسته‌بندی برچسب جدید V3.0 Signer
  را نمی‌شناخت. مشکل با همان ابزار محلی بازتولید شد؛ اکنون قالب‌های جدید، قدیمی
  و بازه SDK خوانده و همه گواهی‌ها با کلید اصلی مقایسه می‌شوند.
- English: Support build-tools 37's scheme-labelled certificate output alongside
  numbered and SDK-range labels. The preceding run compiled a signed Release APK
  and passed native signature verification, but packaging could not parse its
  V3.0 Signer label. Reproduced that exact output locally before fixing the parser.
- فارسی: چهار تست پایتون برای قالب واقعی ابزار، قالب‌های قدیمی، تکرار گواهی در
  چند روش امضا و رد گواهی اضافی/اشتباه اضافه شد و در CI اجرا می‌شود. هیچ APK از
  اجرای ناموفق منتشر نشد. خروجی نهایی هر سه سیستم‌عامل هم‌نسخه منتشر می‌شود.
- English: Added four CI tests for real/current and legacy labels, repeated
  schemes, and rejection of missing, extra or incorrect certificates/public-key
  hashes. No APK from a failed run was published. All three final release binaries
  use this same version; native validation results are recorded in Actions.

## 0.0.16+16 — 2026-12-16

- فارسی: راه‌اندازی SDK اندروید در Actions اصلاح شد. نصب بسته قدیمی و حذف‌شده
  tools از پیش‌فرض ابزار کنار گذاشته شد و فقط platform-tools درخواست می‌شود؛
  ابزار خط فرمان و SDK لازم همچنان آماده می‌شوند. اجرای قبلی پیش از بیلد و
  پیش از خواندن کلید امضا متوقف شده بود و APK منتشر نشده است.
- English: Override setup-android's obsolete tools-package default with
  platform-tools. Command-line tools remain installed and Gradle resolves its
  required SDK. The first run failed during SDK setup, before compilation or
  signing configuration; no APK was published from that failed run.
- فارسی: رفتار برنامه و قابلیت‌های نسخه 0.0.15 حفظ شده‌اند. بررسی Flutter و
  هر ۷۷ تست آن نسخه موفق بودند؛ بررسی بیلد و امضای واقعی اندروید و خروجی مک
  در گردش کار این کامیت ثبت می‌شود و ریلیز نهایی فقط فایل‌های تأییدشده را دارد.
- English: Application behavior is unchanged from 0.0.15, whose Flutter analysis
  and all 77 tests passed. Native Android/signature and macOS results are recorded
  in this commit's workflows; final release assets are published after validation.

## 0.0.15+15 — 2026-12-16

- فارسی: گردش کار Build Android در GitHub Actions اضافه شد؛ یک APK جامع Release
  با شناسه ثابت com.pmofakher.captodo و امضای اختصاصی ثابت ساخته می‌شود. کلید
  خصوصی و رمز فقط در فایل‌های محلی خارج از گیت و Secret رمزگذاری‌شده نگهداری
  می‌شوند. در نبود امضا، بیلد Release متوقف می‌شود و به امضای Debug برنمی‌گردد.
- English: Added a GitHub Actions Android Release workflow with a stable package
  identity and persistent signing key. Private signing material remains ignored
  locally and encrypted in GitHub Secrets. Release tasks reject missing signing
  configuration instead of silently using a debug certificate.
- فارسی: امضای APK و گواهی اصلی، نسخه، شناسه، سلامت ZIP و هر سه معماری بررسی
  می‌شوند. تنظیمات APK فقط شناسه Android/Web گوگل را می‌گیرند و secret دسکتاپ
  در آن قرار نمی‌گیرد. راهنمای نصب، نگهداری کلید و ثبت SHA-1 گوگل اضافه شد.
- English: Verify the actual APK signature/certificate, pubspec version, package,
  ZIP integrity and ARM32/ARM64/x86_64 libraries before uploading the artifact.
  Filter Android build defines to avoid embedding desktop OAuth credentials;
  document install, key backup and Android/Web OAuth certificate registration.
- فارسی: لینک ثابت دانلود آخرین ریلیز به README اضافه شد. خروجی‌های ویندوز، مک
  universal و اندروید همین نسخه برای انتشار یکجا با لینک‌های جدا و فایل هش
  آماده می‌شوند. نخستین APK اندروید اعلان پس‌زمینه ندارد و ورود گوگل آن تا
  تکمیل تنظیمات Cloud فعال نیست؛ این محدودیت‌ها در راهنمای دانلود مشخص‌اند.
- English: Added a stable latest-release entry point and prepared categorized
  Windows/macOS/Android downloads with checksums. The first Android build lacks
  background reminders and needs separate Cloud OAuth setup; document these
  limitations rather than claiming desktop notification parity or tested login.
- فارسی: بررسی Flutter بدون خطا و هر ۷۷ تست موفق؛ بازبینی مستقل تنظیمات ساخت
  و امضا ایراد بااهمیتی نداشت. نتیجه کامپایل و اعتبارسنجی بومی اندروید و مک در
  گردش کار همین کامیت ثبت می‌شود؛ جزئیات فایل‌های منتشرشده در GitHub Releases است.
- English: Flutter analysis reports no issues and all 77 tests pass. Independent
  signing/workflow review found no material blocker. Actual Android/macOS build
  and artifact validation are recorded in this commit's workflows; published
  binaries and download details are recorded in the associated GitHub Release.

## 0.0.14+14 — 2026-12-16

- فارسی: تسک در انتظار، پس از گذشت ساعتش خودکار به «زمان دیگر» با نشان دایره‌ای
  تبدیل می‌شود؛ تسک بدون ساعت پس از پایان روز. بررسی هنگام اجرا، کنار ساعت و پس
  از بازگشت برنامه انجام می‌شود و به مجوز اعلان وابسته نیست. تسک‌های انجام‌شده
  یا لغوشده حفظ می‌شوند و تغییر وضعیت ذخیره می‌شود.
- English: Automatically defer expired pending tasks, using their round status
  indicator. Untimed tasks expire at the end of their calendar day. A separate
  monitor catches up on launch/resume and runs in the tray without notification
  permission. Completed/cancelled tasks and task metadata remain intact.
- فارسی: قالب ساعت ۱۲/۲۴ ساعته در تنظیمات ذخیره و همگام می‌شود؛ پیش‌فرض ۱۲ ساعته
  است. انتخاب AM/PM در پنجره زمان تسک اضافه شد؛ تقویم، دارو، روتین و متن اعلان‌ها
  قالب انتخابی را رعایت می‌کنند. نیمه‌شب و ظهر زمان اصلی را درست نگه می‌دارند.
- English: Persist and sync a 12/24-hour preference, defaulting to 12-hour AM/PM.
  Task scheduling exposes AM/PM, with matching calendar, recurring schedule and
  notification formatting, preserving canonical minutes including midnight/noon.
- فارسی: دکمه افزودن داخل خانه روز حذف شد و کلیک فضای خالی حفظ شد. دکمه حالت شب
  به نوار تقویم منتقل شد؛ هر پالت نسخه تاریک متناسب با خودش دارد. تغییر پالت
  حالت شب را خاموش نمی‌کند. دکمه نمایش تسک‌های پنهان در صفحه کوتاه موبایل حفظ شد.
- English: Remove day-cell add buttons while preserving blank-day creation and
  overflow access. Move night toggle to the calendar toolbar, derive dark colors
  per palette and retain night selection when switching palettes. Preserve the
  compact overflow button's shrink-wrap touch target on mobile defaults.
- فارسی: بررسی Flutter بدون خطا؛ هر ۷۷ تست موفق و تست نمای کوتاه با اندازه هدف لمس
  موبایل نیز موفق شد. پیش‌نمایش تقویم شب و انتخاب AM/PM بررسی و بازبینی مستقل کد
  انجام شد. ساخت Release ویندوز 0.0.14+14 موفق؛ نتیجه ساخت universal مک در CI
  همین کامیت ثبت می‌شود.
- English: Flutter analysis reports no issues; all 77 tests pass, including new
  overdue/time-format checks. Short six-week layout passes with padded mobile
  targets; inspected dark-calendar and AM/PM previews and completed independent
  review. Windows Release 0.0.14+14 builds successfully; universal macOS validation
  is recorded in this commit's CI run.

## 0.0.13+13 — 2026-12-16

- فارسی: شش پالت تصاویر color combos به تنظیمات اضافه و تم «نشان» حذف شد.
  پالت قرمز/آبی «اسپایدی» و پالت زرد/مشکی «شوالیه تاریکی» نام گرفت؛ شوالیه
  تاریکی با زمینه مشکی و سرمه‌ای تیره اجرا می‌شود. در مجموع ۹ تم قابل انتخاب است.
- English: Added six supplied palettes, removed the emblem preset and named the
  red/blue and yellow/black presets Spidey and Dark Knight. Nine presets remain,
  with Dark Knight using intrinsically dark black/navy surfaces.
- فارسی: شناسه ثابت تم برای حفظ انتخاب‌های قدیمی و جلوگیری از جابه‌جایی فهرست
  اضافه شد. حالت شب قبلی حفظ و رنگ متن کنترل‌ها متناسب با کنتراست انتخاب شد؛
  متن کنترل‌های پُر سبز روشن و زرد مشکی است. رنگ متن لینک و آیکون‌ها برای خوانایی
  روی زمینه‌ها تنظیم می‌شود؛ رنگ پُر دکمه‌ها و پیش‌نمایش‌ها همان پالت اصلی است.
- English: Persisted stable theme IDs with legacy-index migration, preserved the
  separate night mode and selected readable foregrounds for bright accents.
  Semantic foreground tones meet contrast on surface variants while filled
  controls retain literal colors. Preview cards expose the documented swatches.
- فارسی: بررسی Flutter بدون خطا و هر ۶۹ تست موفق؛ مهاجرت انتخاب قبلی، شناسه
  ثابت، انتخاب تم، تیرگی شوالیه تاریکی و کنتراست متن/دکمه‌ها روی زمینه‌های مختلف
  بررسی شدند. پیش‌نمایش سه پالت تازه و بازبینی مستقل کد انجام شد. ساخت Release
  ویندوز 0.0.13+13 موفق شد؛ بررسی ساخت universal مک در CI همین کامیت ثبت می‌شود.
- English: Flutter analysis reports no issues; all 69 tests pass, covering legacy
  selection migration, stable IDs, picker selection, native dark behavior and
  foreground/fill contrast across surface variants. Inspected three rendered
  previews; independent review has no remaining material blocker. Windows Release
  0.0.13+13 builds successfully; universal macOS validation is recorded in CI.

## 0.0.12+12 — 2026-12-16

- فارسی: ترتیب ورودی دستور lipo در بررسی universal اصلاح شد. در اجرای پیشین،
  بررسی کد، هر ۶۵ تست و کامپایل Release روی مک موفق بودند؛ خطای ترتیب آرگومان
  پس از ساخت، جلوی بسته‌بندی و انتشار artifact را گرفته بود. رفتار برنامه تغییر نکرد.
- English: Corrected the lipo verification argument order (input before
  -verify_arch). The preceding Mac run passed analysis, all 65 tests and native
  Release compilation, then failed solely in the packaging command. Application
  behavior is unchanged; final architecture/signature/package checks run in CI.

## 0.0.11+11 — 2026-12-16

- فارسی: پس از باقی‌ماندن ساخت در صف تخصیص runner، میزبان CI مک به
  `macos-15-intel` تغییر کرد. خروجی همچنان universal است و وجود هر دو معماری
  و امضای محلی بررسی می‌شود؛ رفتار برنامه و قابلیت‌های نسخه 0.0.10 حفظ شدند.
- English: Switched the macOS CI host to macos-15-intel after the ARM runner stayed
  queued. The release remains universal with arm64/x86_64 and signature verification;
  application behavior is unchanged from 0.0.10. Prior local analysis and all 65
  tests pass; this commit's macOS build status is recorded in its workflow run.

## 0.0.10+10 — 2026-12-16

- فارسی: نمایش ۲ تا ۶ هفته و دکمه امروز با هفته جاری در وسط نمای سه‌هفته‌ای اضافه
  شد. اول ماه نام ماه نمایش داده می‌شود؛ شماره تاریخ دوم حذف و نام روزهای حالت
  میلادی انگلیسی شد. سطوح اهمیت با انتخاب کاربر «اختیاری، عادی، مهم، حیاتی» شدند.
- English: Added 2–6-week views, a centered three-week Today view, month-start
  labels, English Gregorian weekdays and single day numbering. Renamed priorities
  to optional/normal/important/vital with a subtle optional-task background.
- فارسی: زیرتسک‌های قابل تیک با یک ردیف اولیه و دکمه گرد + به ویرایش تسک اضافه
  شدند. قالب ۴ داده‌های قبلی را می‌خواند؛ زیرتسک‌ها ذخیره و سینک می‌شوند و در
  کپی، شناسه تازه و وضعیت انجام‌نشده دارند. درگ عادی انتقال و Alt+Drag کپی می‌کند.
- English: Added editable checkbox subtasks, schema-4 persistence/legacy reads,
  independent fresh subtask copies and normal drag-to-move alongside Alt-copy.
- فارسی: منوی راست‌کلیک حذف و عبارت «انجام نمی‌دم» برای تسک آینده دارد. تسک‌های
  انجام‌شده و کنارگذاشته‌شده خاکستری و خط‌خورده‌اند و ضربدر حالت دوم حفظ می‌شود.
  فاصله داخلی و گوشه چک‌باکس‌ها اصلاح شد؛ تسک‌های روزهای کوتاه همچنان قابل بازکردن‌اند.
- English: Added deletion/contextual future-abandonment actions, neutral struck
  terminal tasks with distinct X, improved padding/checkbox corners and accessible
  overflow controls even in compact six-week month-start cells.
- فارسی: تنظیمات، میان‌برها و همگام‌سازی پایین سایدبار قرار گرفتند. دکمه پند روز
  از فهرست حذف شد؛ ریلود کارت همان دریافت مجدد پند است. دکمه همگام‌سازی زیر نام
  برنامه، ورود لازم و سپس سینک واقعی با مسیر حل تعارض مشترک را انجام می‌دهد.
- English: Anchored utility navigation at the bottom, removed advice navigation,
  added card feed refresh and a direct connect-then-sync control below branding.
- فارسی: میزبان بومی مک برای اعلان با صدا، نوار منو و حفظ برنامه پس از بستن پنجره
  اضافه شد؛ خروج منو و Cmd+Q ابتدا از مسیر ذخیره عبور می‌کنند. ساخت universal
  مک و بررسی معماری و امضای محلی به GitHub Actions سپرده شد.
- English: Added native macOS UserNotifications/menu-bar lifecycle and guarded
  Quit, plus pinned CI for universal macOS builds with architecture/signature checks.
- فارسی: بررسی Flutter بدون خطا و هر ۶۵ تست موفق. زیرتسک، انتقال و کپی، حذف،
  عنوان وضعیت آینده، نمای امروز، شش هفته در اندازه کوچک، زبان تقویم، ریلود پند
  و ورود-سپس-سینک بررسی شدند. بازبینی مستقل کد ایراد باز بااهمیت ندارد.
  ساخت Release ویندوز 0.0.10+10 موفق شد. بررسی خروجی مک در گردش کار همین کامیت ثبت می‌شود.
- English: Flutter analysis reports no issues; all 65 tests pass. Verified subtasks,
  move/copy/delete, contextual status/strikes, centered Today, compact month overflow,
  Gregorian labels, card refresh and direct connect-then-sync. Independent review
  has no remaining material blocker. Windows Release 0.0.10+10 builds successfully.
  macOS build and artifact checks are recorded by this commit's Build macOS workflow.
  Real Google account authorization and Mac notification permissions need target-device checks.

## 0.0.9+9 — 2026-12-15

- فارسی: چهار تم «نشان»، «سرمه‌ای و نارنجی»، «سرخ و آبی هخامنشی» و «یشمی و کرم»
  به بخش تازه «رنگ و ظاهر» اضافه شدند. حالت شب با سرخ، طلایی، سرمه‌ای و زمینه
  نزدیک مشکی ساخته شد؛ سایدبار، تقویم، پنجره‌ها و کارت‌ها رنگ‌های تیره و روشن
  متفاوت دارند. انتخاب تم و حالت شب ذخیره و همراه تنظیمات سینک می‌شود.
- English: Added four light palettes, an emblem-inspired dark mode and a sidebar
  Appearance page. Applied contrasting semantic surfaces to calendar, task picker,
  dialogs, medication/routine cards, sync and daily advice. Persisted preferences
  survive unrelated changes and participate in sync conflict detection.
- فارسی: نسخه شفاف لوگو با حفظ پر سرخ و طلایی و کوه سرمه‌ای ساخته شد؛ آیکون‌های
  Windows/macOS و موبایل بازتولید شدند. اندروید آیکون تطبیقی و iOS زمینه سرمه‌ای
  متناسب با الزام پلتفرم دارد؛ فایل اصلی لوگو دست‌نخورده باقی ماند.
- English: Generated a transparent adaptation of the supplied emblem and rebuilt
  native icons, including Android adaptive foreground and opaque iOS background.
  Preserved the original source and documented the prompt and generator caveat.
- فارسی: دکمه کوچک + برای هر روز و نمایش روز هفته در پنجره ساخت تسک اضافه شد؛
  کلیک با موس در فضای خالی روز همان پنجره تاریخ‌دار را باز می‌کند. خواندن داده
  قدیمی پس از تغییر نام پوشه ویندوز، بدون بازنویسی داده جدید، پشتیبانی شد.
- English: Added per-day + controls and weekday labels in task dialogs, verified
  blank-day mouse creation, and added a safe legacy Windows calendar fallback.
- فارسی: راهنمای خطای ورود 403 در برنامه و مستندات اضافه شد. پیام گزارش‌شده
  مربوط به فهرست Test users پروژه گوگل است؛ تنظیم واقعی کنسول و ورود حساب هنوز
  باید توسط صاحب پروژه بررسی شود.
- English: Added Google OAuth Testing/403 guidance in-app and in documentation.
  The reported allowlist rejection needs a Cloud Console Test users change;
  no claim of changing the project's live Google settings or completing sign-in.
- فارسی: بررسی Flutter بدون خطا و هر ۵۶ تست موفق؛ ذخیره/اعمال تم، کنتراست،
  پنجره تاریک، کلیک موس، دکمه روز، چیدمان باریک، کپی گروهی و حفظ انتخاب تم در
  سینک بررسی شدند. پیش‌نمایش هر چهار تم و حالت شب و بازبینی مستقل کد انجام شد.
  ساخت Release ویندوز 0.0.9+9 و صحت ZIP تأیید شد؛ آلفای لوگو و آیکون ویندوز/مک،
  زمینه مات iOS و XMLها بررسی شدند. ورود واقعی گوگل و ساخت بومی غیر ویندوز تأیید نشده‌اند.
- English: Flutter analysis reports no issues; all 56 tests pass, covering persisted
  themes, live application to dialogs, contrast, mouse/day-button creation, narrow
  layouts, group copies, legacy storage fallback and appearance sync conflicts.
  Rendered and inspected four palettes plus night mode; independent review has no
  remaining material blockers. Windows Release 0.0.9+9 and all ZIP file hashes
  verified; checked emblem/native icon alpha, opaque iOS background and platform
  XML. Live Google authorization and non-Windows native builds remain unverified.

## 0.0.8+8 — 2026-12-15

- فارسی: نام نمایشی برنامه به «CAP ToDo» تغییر کرد؛ عنوان برنامه و پنجره،
  سایدبار، اعلان‌ها، آیکون کنار ساعت و منوی آن، صفحه بازگشت ورود گوگل و نام
  نمایشی هر پنج پلتفرم به‌روز شدند. ارجاع‌های محصول و تست میزبان macOS با نام
  جدید هماهنگ شدند. شناسه‌ها و مسیرهای ذخیره‌سازی قبلی برای حفظ اطلاعات ثابت ماندند.
- English: Renamed the application to CAP ToDo across the Flutter interface,
  Windows title/product metadata/tray, reminders, OAuth return page, Android/iOS
  labels, Linux desktop/window labels, and macOS product/scheme/test-host paths.
  Preserved package IDs, storage locations, sync keys and the shared Windows
  instance lock to retain existing data and prevent duplicate processes.
- فارسی: بررسی Flutter بدون خطا؛ هر ۴۹ تست موفق. ساخت Release ویندوز و
  مشخصات نام و نسخه فایل اجرایی تأیید شد؛ بسته ZIP نیز بررسی صحت شد. فایل‌های
  XML پلتفرم‌ها معتبرند؛ ساخت بومی چهار پلتفرم دیگر در این محیط انجام نشده است.
- English: Flutter analysis reports no issues; all 49 tests pass. Windows Release
  build succeeds with verified CAP ToDo product metadata and version 0.0.8+8;
  verified ZIP integrity. Platform XML parses successfully. Other native platform
  builds were not run on this Windows host.

## 0.0.7+7 — 2026-12-15

- فارسی: ۱۲۸ پند از CAP_Planning با حفظ متن و ترتیب به فهرست عمومی اضافه شد.
  نام بخش به «پند روز» تغییر کرد؛ سایدبار و صفحه کامل، هر روز یک پند یکسان دارند.
  تعویض به ترتیب فهرست ساعت ۴ صبح تهران است؛ انتخاب تصادفی و دکمه بعدی حذف شدند.
  تایمر و بررسی هنگام بازگشت برنامه، تعویض روز را اعمال می‌کنند. دریافت مجدد
  متن‌ها، پند امروز در برنامه باز را عوض نمی‌کند؛ انتخاب آفلاین نیز فعال است.
- English: Published 128 author entries from CAP_Planning in document order.
  Renamed the section to «پند روز» and display the same daily entry in the sidebar
  and full page. Replaced random/manual rotation with a 04:00 Tehran schedule,
  automatic boundary timer, resume checks, and offline selection. Refresh retains
  the running app's selected daily message. Documented the publication schedule.
- فارسی: بررسی Flutter بدون خطا و هر ۴۹ تست موفق؛ مرز دقیق ساعت ۴ صبح، گردش
  فهرست، ثبات پس از اجرای مجدد و دریافت مجدد، تایمر و نمایش تنها پند روز بررسی شد.
  تطبیق هر ۱۲۸ متن با سند اصلی تأیید شد. ساخت اجرایی ویندوز همچنان به نصب ATL نیاز دارد.
- English: Flutter analysis reports no issues; all 49 tests pass, including the
  04:00 boundary, ordered wraparound, restart/refresh stability, automatic timer,
  and daily-only presentation. Verified all 128 entries against the source DOCX.
  Native Windows executable build remains blocked by missing Visual Studio ATL.

## 0.0.6+6 — 2026-12-15

### تسک و رابط / Tasks and interface

- فارسی: سایدبار به بخش‌های سینک، میان‌برها و نصیحت‌ها مجهز شد. فونت استعداد
  با وزن‌های متناسب در رابط Flutter اعمال شد؛ وزن‌های معمولی، متوسط و نیمه‌ضخیم
  از فونت متغیر ارسالی استخراج و فایل‌های موردنیاز داخل پروژه ثبت شدند.
- English: Added Sync, Shortcuts, and Advice sidebar sections. Applied Estedad
  throughout the Flutter UI, generating missing regular/medium/semibold TTFs from
  the supplied variable font and bundling appropriate weights.
- فارسی: چهار اهمیت خاکستری معمولی، آبی کمی مهم، زرد مهم و قرمز خیلی مهم اضافه
  شد. کلیک روی تسک، ویرایش عنوان، یادداشت، اهمیت، وضعیت و زمان را باز می‌کند.
  وضعیت انجام‌شده، انجام‌نشده و زمان دیگر با نمادهای تیک، ضربدر و دایره در
  کنار حالت اولیه در انتظار اضافه شد. زمان دیگر، انتخاب روز و ساعت را باز می‌کند.
- English: Added neutral/blue/yellow/red task priorities, task editing, and
  done/abandoned/deferred outcomes alongside pending. Deferral opens date/time
  selection. Right-click exposes task outcomes directly.
- فارسی: تقویم کوچک شمسی/میلادی با جابه‌جایی نرم ماه، روز شروع هفته قابل تنظیم
  و انتخاب ساعت و دقیقه اضافه شد. یادآوری تسک در موعد یا قبل از آن قابل انتخاب
  است و در انجام‌شده/انجام‌نشده غیرفعال می‌شود. رنگ‌های قبلی و داده‌های نسخه‌های
  ۱ و ۲ در قالب جدید نسخه ۳ با حفظ معنی منتقل می‌شوند.
- English: Added a smooth dual-calendar month picker with configurable week start
  and time controls, plus task lead-time reminders. Done/abandoned tasks suppress
  reminders; rescheduling changes delivery identity. Schema 3 migrates schemas
  1/2 and preserves prior color meanings. Alt-drag copies retain reminder settings.

### سینک و نصیحت عمومی / Sync and public author advice

- فارسی: مسیر ورود گوگل دسکتاپ با مرورگر سیستم، callback محلی، state و PKCE
  و مسیر SDK موبایل اضافه شد. توکن‌ها در ذخیره امن سیستم نگهداری می‌شوند.
  سینک در فضای اختصاصی برنامه در Drive، با هش SHA-256 و فایل‌های نسخه‌ای جدا
  انجام می‌شود. هش بررسی صحت است و رمزگذاری محتوا نیست.
- English: Added desktop browser OAuth with loopback/state/PKCE and native mobile
  Google SDK authorization, OS-secure credential storage, and Drive app-data
  snapshots with SHA-256 integrity checks. Hashing does not encrypt the content.
- فارسی: نصب تازه می‌تواند اطلاعات را دریافت کند؛ تعارض دو دستگاه نیاز به
  انتخاب نسخه دارد. نسخه‌های ابری قبلی حذف نمی‌شوند و پیش از دریافت از فایل
  محلی پشتیبان گرفته می‌شود. تغییر محلی هم‌زمان و فایل خراب مانع جایگزینی می‌شوند.
  شناسه‌های ثبت اعلان مخصوص هر دستگاه از سینک کنار گذاشته شدند.
- English: Added new-device restore, explicit conflict resolution, retained cloud
  history, pre-restore local backups, concurrent-edit checks, and corruption checks.
  Device-specific delivery receipts stay local. Immutable parent file IDs detect forks.
- فارسی: مطابق درخواست تکمیلی، نصیحت‌ها عمومی هستند و از فایل نویسنده در
  ریپازیتوری برای همه خوانده می‌شوند؛ کارت مربعی تا پنج خط با انتخاب متن بعدی
  اضافه شد. پیش‌نویس نویسنده خصوصی است و انتشار به دسترسی GitHub نیاز دارد.
  فایل عمومی فعلاً خالی است تا فقط متن‌های خود نویسنده منتشر شوند.
- English: Public author advice uses a shared HTTPS repository feed, a square
  five-line sidebar card, next-message control, and offline fallback/cache. Author
  drafts remain private until published via repository permissions. The initial
  feed is intentionally empty; no author text was invented or published.

### بررسی و راه‌اندازی / Validation and setup

- فارسی: ۴۷ تست شامل سینک، هش، بازیابی، تعارض، backup، PKCE و state در callback
  آزمایشی، مهاجرت داده، وضعیت، انتخاب تاریخ/ساعت، یادآوری و نصیحت عمومی پاس شدند.
  تحلیل کد و پیش‌نمایش با فونت واقعی استعداد هم بررسی شدند.
- English: All 47 tests passed, including mocked Drive sync, checksums, restore,
  conflicts, file backups, local OAuth PKCE/state/cancellation, migration, task
  outcomes, date/time editing, reminders, and public advice. Static analysis passed;
  rendered previews were inspected using real Estedad fonts.
- فارسی: طبق پاسخ کاربر، پروژه و OAuth Client گوگل هنوز ساخته نشده‌اند؛ ورود
  در نسخه بدون تنظیمات غیرفعال است و راهنمای تنظیم و انتشار نصیحت‌ها اضافه شد.
  تست حساب واقعی گوگل و انتقال واقعی بین دستگاه‌ها، تنظیمات SDK موبایل و
  کامپایل بومی/صدای واقعی ویندوز همچنان نیاز به تکمیل پیش‌نیازها دارند.
- English: As confirmed by the user, Google OAuth clients do not exist yet.
  Unconfigured login is disabled; setup and publishing guides are included.
  Real Google account/device-to-device tests, mobile SDK configuration, native
  Windows compilation, and real notification sound remain unverified pending setup.

## 0.0.5+5 — 2026-12-13

- فارسی: انتخاب چند تسک عادی با Ctrl و کلیک اضافه شد. موارد انتخاب‌شده کادر
  مشخص دارند؛ کلیک مجدد با Ctrl انتخاب را برمی‌دارد. انتخاب با Esc یا دکمه
  لغو انتخاب پاک می‌شود و هنگام جابه‌جایی بین هفته‌ها حفظ می‌شود.
- English: Added Ctrl-click multi-selection for ordinary calendar tasks, selection
  outlines, Ctrl-click deselection, Escape/clear controls, and selection across weeks.
- فارسی: با نگه‌داشتن Alt و درگ، یک تسک یا گروه انتخاب‌شده روی روز مقصد کپی
  می‌شود. پس از انتخاب، می‌توان Ctrl را رها کرد یا همراه Alt نگه داشت. اگر
  درگ از تسکی خارج از گروه شروع شود، فقط همان تسک کپی می‌شود.
- English: Added Alt-drag duplication of a single task or selected group. Ctrl can
  be released after selecting or kept held with Alt. Dragging an unselected task
  copies that task alone.
- فارسی: روز مقصد بر اساس تسکی است که درگ از آن شروع شده؛ فاصله روزهای سایر
  تسک‌ها، ساعت، یادداشت و رنگ حفظ می‌شوند. نسخه‌های تازه شناسه یکتا دارند و
  تیک انجام آن‌ها خاموش است. تسک‌های اصلی جابه‌جا یا حذف نمی‌شوند.
- English: Anchored destination placement to the grabbed task, preserving each
  member's day offset, time, notes, and color. Copies get unique IDs and start
  unchecked; originals remain intact.
- فارسی: پیش‌نمایش شناور تعداد تسک‌ها و مشخص‌کردن روزهای مقصد اضافه شد. اسکرول
  هفته‌ها حین درگ کار می‌کند، حتی اگر هفته مبدأ از صفحه خارج شود. رهاکردن Alt
  پیش از رهاکردن موس، زدن Esc هنگام درگ یا رهاکردن خارج از جدول کپی را لغو می‌کند.
  کلیک با Ctrl روی چک‌باکس هم به جای ثبت انجام، انتخاب را تغییر می‌دهد.
- English: Added floating group feedback and destination-day highlights. Weekly
  scrolling works during drags even when the source week is disposed. Alt release,
  Escape, and outside-grid drops cancel copying. Ctrl-clicking a checkbox changes
  selection instead of completion.
- فارسی: این میان‌برها برای تسک‌های عادی هستند؛ برنامه داروها و روتین‌ها از
  بخش‌های مستقل مدیریت می‌شود. ذخیره نسخه‌های جدید از مسیر ذخیره قبلی انجام
  می‌شود و در خطای ذخیره، امکان تلاش مجدد باقی می‌ماند.
- English: Scoped copying to ordinary tasks, preserving separate medication and
  routine definitions. Copies use the existing persistence and save-retry flow.
- فارسی: ۱۰ تست جدید برای انتخاب، کپی تکی و گروهی، حفظ اطلاعات و مرز سال،
  لغو عملیات، اسکرول حین درگ و تلاش مجدد ذخیره اضافه شدند. هر ۲۸ تست و تحلیل
  کد پاس شدند. بررسی روی فایل اجرایی ویندوز همچنان به تکمیل ابزار ساخت نیاز دارد.
- English: Added 10 tests covering selection, single/group copying, metadata/year
  boundaries, cancellation, dragging across scrolled weeks, and save retries. All
  28 tests and static analysis passed. Native Windows verification still requires
  completing the local build toolchain.

## 0.0.4+4 — 2026-12-13

### داروها و روتین‌ها / Medications and routines

- فارسی: سایدبار با بخش‌های تقویم، داروها و روتین‌ها اضافه شد؛ در عرض کم،
  ناوبری پایین صفحه نمایش داده می‌شود.
- English: Added Calendar, Medications, and Routines sidebar destinations, with
  bottom navigation at narrow widths.
- فارسی: دوره دارو با تعداد قرص، تاریخ شروع، ساعت‌های متعدد و فاصله تکرار
  قابل انتخاب اضافه شد. هر نوبت یک قرص است؛ دوره به تعداد تعیین‌شده در تقویم
  نمایش داده می‌شود و موجودی فقط با ثبت مصرف کم می‌شود. نوار پیشرفت، فهرست
  نوبت‌ها، بازگرداندن مصرف، توقف و حذف دوره اضافه شدند. نوبت ازدست‌رفته به‌طور
  خودکار جابه‌جا نمی‌شود و رسیدن ساعت به‌تنهایی به معنای مصرف نیست.
- English: Added finite medication courses with pill count, start date, multiple
  times, and a calendar-day interval. Each occurrence represents one pill. Added
  inventory/progress, dose lists, consumption/undo, pause, and deletion. Reaching
  a time does not consume stock; missed occurrences are not automatically shifted.
- فارسی: جدول مستقل روتین‌ها با عنوان، آیکون، روزهای تکرار، ساعت یادآوری،
  مدت تخمینی و ثبت انجام روزانه اضافه شد. منوی سه‌نقطه تقویم، نمایش تسک‌ها
  و داروها یا نمایش همراه با روتین‌ها را انتخاب و ذخیره می‌کند.
- English: Added a separate routines table with title, icon, weekdays, reminder
  time, estimated duration, and per-day completion. The calendar three-dot menu
  persists task/medication-only versus combined routine visibility.

### یادآوری و ذخیره / Reminders and persistence

- فارسی: اتصال بومی اعلان ویندوز با صدای سیستم، آیکون کنار ساعت، بازکردن
  دوباره پنجره و خروج کامل اضافه شد. مطابق انتخاب کاربر، ضربدر پنجره بعد از
  آماده‌شدن آیکون، برنامه را کنار ساعت نگه می‌دارد. دکمه آزمایش اعلان و وضعیت
  یادآوری هم اضافه شدند. صدا و نمایش از تنظیمات اعلان و سکوت ویندوز پیروی می‌کنند.
- English: Added native Windows notification-area delivery with system sound,
  tray restore/full exit, a notification test, and delivery status. As requested,
  closing the initialized window keeps the application in the tray. Delivery and
  audio respect Windows notification/quiet settings.
- فارسی: بررسی ساعت، ادغام اعلان‌های هم‌زمان، جلوگیری از اعلان تکراری پس از
  بازکردن دوباره برنامه و تلاش مجدد پس از خطا اضافه شدند. پس از بیدارشدن سیستم،
  فقط موعدهای پنج دقیقه اخیر بررسی می‌شوند. اجرای هم‌زمان دو نسخه در ویندوز
  محدود شد و بازیابی آیکون پس از راه‌اندازی دوباره Explorer اضافه شد.
- English: Added wall-clock checks, grouped simultaneous reminders, persisted
  duplicate suppression, retry, five-minute resume catch-up, Windows single-instance
  protection, and tray recovery after Explorer restarts.
- فارسی: قالب ذخیره به نسخه ۲ ارتقا یافت و داده‌های قبلی نسخه ۱ حفظ می‌شوند.
  داروها و روتین‌ها جدا ذخیره و نوبت‌های تقویم از روی برنامه ساخته می‌شوند.
  بازسازی صفحه در تغییر اندازه پنجره، آخرین اطلاعات را حفظ می‌کند.
- English: Upgraded storage to schema 2 with schema 1 compatibility. Definitions
  remain separate from ordinary tasks and generate calendar occurrences on demand.
  Recreated screens retain the latest application snapshot.

### بررسی‌ها و محدودیت‌ها / Validation and limits

- فارسی: ۱۸ تست شامل تعداد و مرز دوره، پیشرفت مصرف، روزهای روتین، مهاجرت و
  بازخوانی فایل، ثبت اعلان، تلاش مجدد، نیمه‌شب، ازسرگیری، فیلتر و گردش رابط
  پاس شدند. تحلیل کد و پیش‌نمایش تصویری صفحه‌ها هم بررسی شدند.
- English: All 18 tests passed, covering finite schedules, consumption, weekdays,
  migration/file reload, delivery receipts/retry, midnight/resume, filters, and UI
  flows. Static analysis passed and rendered page previews were inspected.
- فارسی: تست‌های ارسال از مقصد آزمایشی استفاده می‌کنند. کامپایل بومی، آیکون
  کنار ساعت و صدای واقعی هنوز تأیید نشده‌اند؛ نصب Visual Studio Build Tools
  این دستگاه ناقص است. یادآوری پس از خروج کامل یا خاموش‌شدن رایانه فعال نیست؛
  شروع خودکار با ورود به ویندوز تنظیم نشده و اعلان سایر سیستم‌عامل‌ها هنوز
  پیاده‌سازی نشده است.
- English: Delivery tests use a fake endpoint. Native compilation, tray behavior,
  and real sound remain unverified because local Visual Studio Build Tools is
  incomplete. Reminders stop on full exit/power-off; login autostart and notification
  delivery on other operating systems are not implemented.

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
