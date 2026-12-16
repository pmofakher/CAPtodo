# CAP ToDo

A Flutter planner with Windows and universal macOS builds and an early Android APK.
Linux and iOS platform scaffolds are included.

**[Download the latest release — Windows / macOS / Android](https://github.com/pmofakher/CAPtodo/releases/latest)**

Windows: extract the complete ZIP and run `captodo.exe`. macOS: extract the ZIP
and copy `CAP ToDo.app` to Applications; this build is ad-hoc signed, not notarized.
Android: install the single APK. Android background/audio reminders are not yet
implemented; Google sign-in needs separate Android/Web OAuth setup.
See [Android build and sign-in setup](docs/ANDROID_BUILD.md).

See [CHANGELOG.md](CHANGELOG.md) for the Persian and English change history.

## Versioning

Versioning starts at `0.0.1+1` in `pubspec.yaml`. Every new commit increments the
patch version and build number once: `0.0.2+2`, `0.0.3+3`, and so on. Pushing the
same commit does not increment it again. Each version receives a Persian and
English changelog entry. See `AGENTS.md` for the repository workflow.

## Structure

- `windows/`: Windows runner and native integrations (C++).
- `macos/`: macOS runner and native integrations (Swift).
- `linux/`: Linux runner and native integrations (C++).
- `android/`: Android runner and native integrations (Kotlin).
- `ios/`: iOS runner and native integrations (Swift).
- `lib/`: shared Dart UI and application logic for all five platforms.
- `lib/main.dart`: shared entry point.
- `lib/app.dart`: application widget.
- `lib/planner/`: shared medication/routine models, occurrence expansion, sidebar,
  forms, tables, and application state.
- `lib/reminders/`: reminder scheduling and the desktop delivery interface.
- `lib/sync/`: Google OAuth, immutable Drive snapshots, checksum validation, and conflict handling.
- `assets/public_advice.json`: author text published to all users.
- `estedad fonts/`: bundled Estedad font weights.
- `pubspec.yaml`: shared package dependencies and asset declarations.

Keep shared UI, models, storage logic, and services in `lib/`. Put native code
and platform configuration in the corresponding platform folder. All platform
folders use the shared Dart application; do not copy it between them. Prefer
plugins supporting all target platforms.

## Calendar

- Three-week calendar by default, with a choice of one to four visible weeks.
- Smooth 420 ms movement by one week per wheel gesture, plus vertical swipes,
  previous/next buttons, and a Today button.
- Jalali and Gregorian dates shown together; choose the primary calendar in settings.
- Configurable first weekday, defaulting to Saturday.
- Click a day to create a task with title, optional notes/time, and a color.
- Click an ordinary task to edit it. The calendar button opens a smooth dual-date
  month picker with hour/minute controls, using the configured first weekday.
- Priorities are neutral (normal), blue (slightly important), yellow (important),
  and red (very important). Existing task colors migrate by meaning.
- Task outcomes are check (done), X (abandoned), and circle (another time), with
  an initial pending state. Choose them in the editor or via right-click. Choosing
  another time opens the calendar/time picker; cancelling leaves the task intact.
- Timed tasks can remind at the scheduled time or 5/10/15/30/60/1440 minutes before;
  reminders can also be disabled. Completed/abandoned tasks do not notify.
- Check tasks off in the grid. Overflow opens the full day's task list.
- Ctrl-click ordinary task tiles to select/deselect a group. Selection is outlined
  and retained across weeks; Escape or the clear-selection button clears it.
- Hold Alt and drag an ordinary task onto a day to duplicate it. Dragging a selected
  task copies the whole selected group; dragging an unselected task copies only
  that task. Ctrl may be released after selecting or held along with Alt.
- The grabbed task anchors the drop day. Other selected tasks keep their relative
  calendar-day offsets, hours, notes, and colors. Originals stay intact and each
  copy gets a fresh ID and starts unchecked. The preview highlights destination
  days, and scrolling remains available during a drag.
- Keep Alt held until releasing the mouse. Releasing Alt before dropping, pressing
  Escape during the drag, or dropping outside the grid cancels the copy. These
  shortcuts apply to ordinary tasks; medication/routine schedules remain managed
  in their own sections.
- Tasks and settings persist in `CAPtodo/calendar.json` under the operating system's
  application-support directory. Writes are serialized and use a temporary file
  before replacement. Read errors preserve existing data; failed writes offer retry.

Calendar UI, models, and storage live in `lib/calendar/`. Data stays local unless
the user connects Google Drive and syncs. Task deletion and installers are not implemented.
Generated application identifiers still use `com.example.captodo`; select
production identifiers before publishing.

## Medications and routines

- The sidebar opens separate Calendar, Medications, and Routines sections.
- Medication courses have a pill/occurrence count, a start date, one or more daily
  times, and an interval in calendar days. Each occurrence represents one pill.
  The finite schedule ends after the specified number of occurrences, including
  a partial final day when needed. Merely reaching a scheduled time never consumes
  stock: check off a specific dose to decrement inventory and advance the progress
  bar. Undoing that check restores it. Missed doses are not automatically rescheduled.
- Routines have their own table, chosen weekdays, start date, time, icon, estimated
  duration, and per-date completion. They remain separate from ordinary tasks.
- The calendar's three-dot menu switches between tasks (including medications) and
  tasks plus routines. This preference persists and does not disable reminders.
- Both sections support reminder toggles, pausing, and confirmed deletion.
- Storage schema 3 retains schema 1/2 tasks and settings on load. Occurrences are
  generated from definitions, avoiding duplicate stored calendar tasks.

## Windows reminders and background operation

The Windows runner uses the `captodo/desktop` method channel and native
`Shell_NotifyIcon` notification-area notifications. It uses the system notification
sound, respecting Windows quiet mode, notification settings, and system volume.
The bottom bar includes a notification/sound test and explicit full exit.

Once the tray is initialized, closing the window hides it while the Dart scheduler
continues running. Click the tray icon or select **Open CAP ToDo** to restore it;
**Exit completely** flushes pending writes before exiting. Explorer restarts recreate
the tray icon; if recovery fails, the window reopens and reports the failure.
Windows single-instance protection prevents duplicate reminders and file writers.

Reminder delivery checks wall-clock times once per second, groups simultaneous
items, persists delivery receipts to avoid duplicate notifications after restarting,
and retries transient failures. After sleep/resume, only reminders from the last
five minutes are considered, avoiding a flood of stale notifications. Reminders
do not run after full exit, while the computer is off, or before the app is opened
after login; automatic startup is not configured. Background notifications on
macOS, Linux, Android, and iOS are not implemented in this Windows-first release;
those platforms explicitly report notification unavailability.

The shared scheduling/UI/storage behavior is covered by automated tests using a
fake delivery endpoint. Native tray behavior and actual sound still require a
Windows build and manual verification. The local Visual Studio Build Tools install
is currently incomplete, so native compilation has not been verified.

## Sync, shortcuts, public advice, and typography

The left sidebar includes Google Drive sync, a plain-language shortcut guide,
and the author's public advice. The advice card is square and shows up to five
lines. «پند روز» rotates in document order every day at 04:00 Tehran time
(UTC+03:30), with one daily message shared by the sidebar and full page. The
128 bundled entries come from CAP_Planning; the cycle repeats after the last
entry. Refresh retains today's selected message. Public text comes from the same GitHub HTTPS
feed for all users, is cached for offline use, and is separate from private user
data. Author drafts require an author-mode build; publishing is controlled by
GitHub repository permissions. See [publishing instructions](docs/PUBLISH_ADVICE.md).

Drive sync uses `appDataFolder`, SHA-256 integrity hashes, immutable versions,
conflict selection, and a local backup before cloud restore. It does not silently
merge conflicting records or encrypt snapshot contents. Desktop login uses the
system browser with loopback/state/PKCE; mobile uses the native Google SDK.
Credentials use OS secure storage. OAuth credentials are supplied through an ignored local configuration; an
unconfigured build disables login. See [Google setup](docs/GOOGLE_DRIVE_SETUP.md)
for the same-project desktop/mobile clients and device-to-device test steps.
Real Google sign-in/restore and native platform builds remain unverified.

The whole Flutter UI uses Estedad, with text weights 400/500, section headings
600/700, and heavier branding weights. Missing 400/500/600 TTFs were generated
from the supplied variable WOFF2 using `tool/generate_fonts.py`; native builds
use the committed font files without requiring Python. Reminder times follow
each device's local wall clock.

## Development

### Branding

The official source logo is `logos/Golden Feather Mountain Emblem.png`. This exact
file is bundled for the calendar header and used to generate Windows, macOS,
Android, and iOS icons. Regenerate from the project root after `flutter pub get`:

```sh
dart run tool/generate_icons.dart
```

The wrapper preserves an unrelated Xcode boolean setting that the icon generator
would otherwise overwrite. Linux bundles the current emblem PNG as `data/captodo.png`
for the GTK window, plus a desktop entry and icon under `share/` for packaging.
The Linux launcher needs the bundle executable on PATH and its desktop/icon files
installed in standard desktop locations by a future package installer. Native
platform icon appearance has not yet been verified in installed builds.

Run from this directory with Flutter on PATH:

```sh
flutter pub get
flutter run -d windows
flutter analyze
flutter test
```

Build Windows with `flutter build windows`. Distribute the complete release
bundle, including its DLLs and data directory.

On Windows, Flutter plugins require symlink support (Developer Mode or an
appropriately privileged development shell). The Windows SDK/engine artifacts
must also finish downloading before a native build can be verified.

Build Windows on Windows, Linux on Linux, and macOS/iOS on macOS with Xcode.
Android needs the Android SDK. Platform scaffolds do not imply that each target
has been built or tested.

## Appearance and native icons

Choose **تنظیمات** in the sidebar for nine color presets and 12/24-hour time
(default: 12-hour AM/PM). Toggle night mode directly from the calendar toolbar;
each preset has matching dark surfaces and switching presets preserves the toggle. Presets include Spidey, the intrinsically dark Dark Knight, and the six
supplied reference palettes. Choices persist in local calendar settings and
accompany Drive snapshots using stable theme IDs. Surfaces, calendar days,
dialogs, medications, routines and advice use semantic theme roles. Clicking empty day space opens a date-specific task dialog with the weekday shown.
The day-cell + button has been removed; the toolbar add control remains.
Pending timed tasks automatically become «زمان دیگر» after their scheduled instant;
untimed tasks change after the end of their day. The round status indicator updates
while running in the tray, independently of notification permission, and catches up
after restart or resume. Completed and cancelled tasks are preserved.

The current emblem is `logos/cap-todo-emblem.png`, a transparent cutout adaptation
of the supplied logo. Windows/macOS icons use its alpha channel; Android includes
an adaptive foreground on navy, while iOS launcher icons use an opaque navy
background as required by that platform. See [appearance and asset notes](docs/APPEARANCE.md).

If Google reports **Access blocked / 403** while the app is in Testing, the project
owner must add the signing-in Gmail in **Google Auth Platform → Audience → Test
users**. This Cloud Console allowlist cannot be changed by installing another app
build. See [Google setup](docs/GOOGLE_DRIVE_SETUP.md).

## Calendar and task improvements (0.0.10)

- Display 2–6 weeks; Today resets to three weeks with the current week centered.
- Optional / normal / important / vital priorities (اختیاری / عادی / مهم / حیاتی).
- Editable checkbox subtasks in every task; schema 4 reads legacy schemas 1–3.
- Drag to move; hold Alt from drag start through drop to copy. Ctrl selects groups.
- Contextual future abandonment, deletion, and gray struck-through terminal tasks.
- Month-start labels and English weekdays in Gregorian mode; single calendar day number.
- Bottom settings/shortcuts/sync navigation; direct sync button below branding.
- Daily-advice card refresh fetches the feed while retaining today's selection.

macOS universal release builds run in GitHub Actions on a Mac host; menu-bar
background operation, sound notifications and guarded full exit have native macOS
support. See [Mac build and distribution notes](docs/MACOS_BUILD.md). The testing
artifact is ad-hoc signed; Apple notarization is a separate release step.

## Additional palettes (0.0.13)

Settings offers nine presets. The emblem preset was removed; six supplied color
combinations were added, including Spidey (اسپایدی) and the intrinsically dark
Dark Knight (شوالیه تاریکی). Bright primary/secondary colors receive a contrasting
black or white foreground. Saved choices use stable theme IDs, with migration
for the original numeric catalog. See [palette colors](docs/APPEARANCE.md).
