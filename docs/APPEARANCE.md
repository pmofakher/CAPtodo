# رنگ و آیکون / Appearance and emblem

در «رنگ و ظاهر»، یکی از چهار تم روشن یا حالت شب را انتخاب کنید. تم اول از
سرخ، طلایی و سرمه‌ای لوگو استفاده می‌کند؛ تم دوم سرمه‌ای/نارنجی، سوم
سرخ/سفید/آبی و چهارم یشمی/کرم است. نام‌های ایرانی، الهام طراحی هستند.
حالت شب از پالت اصلی روی زمینه نزدیک به مشکی استفاده می‌کند و انتخاب تم
روشن را برای بازگشت نگه می‌دارد. انتخاب در اطلاعات محلی و نسخه‌های Drive ذخیره
می‌شود. تغییر ظاهر روی اطلاعات قبلی تسک‌ها اثری ندارد.

## Implementation

`lib/appearance/app_theme.dart` defines four palettes and semantic ColorScheme
roles. `AppearancePage` updates PlannerController preferences; PlannerShell scopes
Theme to its body, and dialogs capture the descendant theme. The tray-triggered
exit confirmation explicitly receives that same theme. Non-default appearance
counts as existing local content during a first sync, preventing silent loss.
Legacy schema-3 data defaults to palette zero with night mode off. A renamed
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
