# CAPtodo repository instructions

## Versioning

- The initial version is `0.0.1+1` in `pubspec.yaml`.
- For every subsequent new commit, increment the patch version and Flutter build
  number by exactly one, including documentation-only commits. For example:
  `0.0.1+1` -> `0.0.2+2` -> `0.0.3+3`.
- Include the version update in the same commit as the changes. Do not create a
  separate version-bump commit or rewrite existing history to renumber it.
- Pushing an existing commit does not increment the version again. If a push
  contains multiple new commits, each commit must contain its own increment.
- Keep `pubspec.yaml` as the source of truth for all five target platforms.
- Add a dated entry for each new version to `CHANGELOG.md`, describing additions,
  changes, and validation status in both Persian and English.
- Include the version in the commit subject, for example:
  `chore(v0.0.2): describe the actual changes`.
- Before committing, compare against the version in `HEAD:pubspec.yaml` to avoid
  skipping or double-incrementing a version.

## فارسی

- نسخه شروع پروژه `0.0.1+1` است. در هر کامیت جدید، بخش آخر نسخه و شماره ساخت
  هر کدام یک واحد افزایش پیدا کنند؛ حتی اگر تغییر فقط مربوط به مستندات باشد.
- تغییر نسخه همراه همان تغییرات کامیت شود. پوش مجدد همان کامیت افزایش نسخه
  ندارد و تاریخچه قبلی برای شماره‌گذاری مجدد بازنویسی نشود.
- نسخه هر پنج پلتفرم از `pubspec.yaml` خوانده شود. گزارش هر نسخه با تاریخ و
  توضیح تغییرات و بررسی‌ها به فارسی و انگلیسی در `CHANGELOG.md` ثبت شود.
