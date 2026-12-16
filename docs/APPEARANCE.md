# رنگ و آیکون / Appearance and emblem

در «تنظیمات»، ۹ تم قابل انتخاب است؛ «نشان» حذف شده و شش پالت ارسالی
پوشه `color combos` اضافه شده‌اند. «شوالیه تاریکی» ذاتاً تیره است و کنترل‌های
زرد آن متن مشکی خوانا دارند. دکمه حالت شب روی صفحه تقویم است؛ هر تم زمینه‌های تیره متناسب با رنگ‌های خودش دارد.
با تغییر تم، انتخاب حالت شب حفظ می‌شود. قالب ساعت در تنظیمات ۱۲ یا ۲۴ ساعته است؛
پیش‌فرض ۱۲ ساعته و انتخاب AM/PM در پنجره زمان تسک است.

| تصویر ارسالی | نام تم | رنگ‌های استخراج‌شده |
| --- | --- | --- |
| Screenshot_51.png | سرمه‌ای و فیروزه‌ای | #011627 · #FDFFFC · #2EC4B6 |
| Screenshot_52.png | زرشکی و استخوانی | #1E1E24 · #92140C · #FFF8F0 |
| Screenshot_53.png | مرجانی و زغالی | #F6F7EB · #E94F37 · #393E41 |
| Screenshot_54.png | سبز نئونی | #00D632 · #000000 · #F8F9FA |
| Screenshot_55.png | اسپایدی | #12318C · #B02322 · #0A0A3C · #FEFDF9 |
| Screenshot_56.png | شوالیه تاریکی | #000000 · #787A7A · #E6F10C · #03084E · #09012B |

سرمه‌ای/نارنجی، سرخ/آبی هخامنشی و یشمی/کرم قبلی نیز باقی مانده‌اند.

## Implementation

`lib/appearance/app_theme.dart` defines nine selectable palettes and semantic ColorScheme
roles. `AppearancePage` updates PlannerController preferences; PlannerShell scopes
Theme to its body, and dialogs capture the descendant theme. The tray-triggered
exit confirmation explicitly receives that same theme. Non-default appearance
counts as existing local content during a first sync, preventing silent loss.
Palette preferences now persist a stable `themeId`. Legacy numeric selections map
to the same retained theme; the deleted emblem selection falls back to navy/orange.
Unknown IDs fall back safely. Each preset derives its own night surfaces; the
calendar toolbar toggles night mode and palette selection preserves that choice.
Literal swatches remain in previews and light-mode filled-button backgrounds; semantic
primary/secondary foreground tones are adjusted to meet 4.5:1 contrast on all
surface variants, including selected containers. A renamed
Windows application-support folder falls back to the old calendar file only when
the new file is absent; the old file is never overwritten by that fallback.

## Generated asset

- Supplied source, preserved: `logos/Golden Feather Mountain Emblem.png`.
- Active asset: `logos/cap-todo-emblem.png`, RGBA with transparent surrounding space.
- Tool: built-in image_gen via the imagegen skill, editing the supplied source.
- Native sizes generated using the project's flutter_launcher_icons configuration.
- Windows/macOS preserve transparency. Android uses a transparent adaptive
  foreground with navy background. iOS uses an opaque navy launcher background.
- After regeneration, verify the three iOS
  `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` values remain `YES`;
  the current generator can incorrectly replace some values with `AppIcon`.

Exact generation prompt:

> Edit target: existing CAP ToDo logo. Preserve the recognizable red and gold feather/checkmark above angular navy and gold mountain peaks with the fine golden circular arc behind them. Remove the entire cream square/rounded-square tile, beige field, diffuse glow, ground shadow, and all background. Deliver one professional standalone application emblem on genuinely transparent alpha, centered in a square canvas, suitable for a native Windows .ico and macOS app icon. Refine the silhouette to sharp clean finite edges and simplify tiny surface texture for legibility at 32px while retaining the original composition and premium red, metallic gold, deep navy colors. The arc and feather and mountains are opaque; surrounding negative space and space between the arc and motif are fully transparent. No square tile, no badge container, no lettering, no mockup, no checkerboard drawn into image. Single emblem filling about 86 percent of canvas with clean padding.
