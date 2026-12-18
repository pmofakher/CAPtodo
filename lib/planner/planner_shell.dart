import '../appearance/app_theme.dart';
import '../appearance/appearance_page.dart';

import 'package:flutter/material.dart';

import '../calendar/calendar_screen.dart';
import '../calendar/calendar_storage.dart';
import '../reminders/desktop_bridge.dart';
import '../reminders/reminder_engine.dart';
import 'planner_controller.dart';
import 'overdue_tasks.dart';
import 'schedule_pages.dart';
import 'task_lists_page.dart';
import 'scores_page.dart';
import 'advice_page.dart';
import 'shortcuts_page.dart';
import 'public_advice.dart';
import '../sync/google_drive_store.dart';
import '../sync/cloud_snapshot.dart';
import '../sync/sync_controller.dart';
import '../sync/sync_page.dart';

class PlannerShell extends StatefulWidget {
  const PlannerShell({
    super.key,
    this.storage,
    this.delivery,
    this.today,
    this.publicAdvice,
    this.drive,
    this.syncPreferences,
  });

  final CalendarStorage? storage;
  final ReminderDelivery? delivery;
  final DateTime? today;
  final PublicAdvice? publicAdvice;
  final CloudDrive? drive;
  final SyncPreferences? syncPreferences;

  @override
  State<PlannerShell> createState() => _PlannerShellState();
}

class _PlannerShellState extends State<PlannerShell>
    with WidgetsBindingObserver {
  late final _controller = PlannerController(
    widget.storage ?? FileCalendarStorage(),
  );
  late final _delivery = widget.delivery ?? DesktopBridge();
  late final _reminders = ReminderEngine(_controller, _delivery);
  late final _overdue = OverdueTaskMonitor(_controller);
  late final CloudDrive _drive = widget.drive ?? GoogleDriveStore();
  late final _sync = SyncController(
    _controller,
    _drive,
    preferences: widget.syncPreferences,
  );
  late final _publicAdvice = widget.publicAdvice ?? PublicAdvice();
  bool _loading = true;
  bool _exiting = false;
  String? _error;
  int _section = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_delivery case final DesktopBridge bridge) {
      bridge.onExitRequested = _exit;
      bridge.onTrayUnavailable = _reminders.unavailable;
    }
    _load();
    _publicAdvice.load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _controller.load();
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      await _overdue.start();
      if (!mounted) return;
      await _reminders.start();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'خواندن اطلاعات ممکن نشد. فایل قبلی بازنویسی نشده است.';
        });
      }
    }
  }

  Future<void> _exit() async {
    if (_exiting) return;
    _exiting = true;
    await _controller.flush();
    if (!mounted) return;
    if (_controller.saveError != null) {
      if (_delivery case final DesktopBridge bridge) await bridge.showWindow();
      if (!mounted) return;
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => Theme(
          data: capTheme(
            _controller.data.themeIndex,
            _controller.data.darkMode,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('تغییرات ذخیره نشده‌اند'),
              content: const Text(
                'با خروج، تغییرات ذخیره‌نشده از دست می‌روند.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('بازگشت'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('خروج بدون ذخیره'),
                ),
              ],
            ),
          ),
        ),
      );
      if (discard != true) {
        _exiting = false;
        return;
      }
    }
    if (_delivery case final DesktopBridge bridge) await bridge.exit();
    _exiting = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _publicAdvice.updateDailyMessage();
      _overdue.tick();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _overdue.dispose();
    _reminders.dispose();
    _sync.dispose();
    if (widget.publicAdvice == null) _publicAdvice.dispose();
    if (widget.drive == null) {
      final drive = _drive;
      if (drive is GoogleDriveStore) drive.session.dispose();
    }
    if (_delivery case final DesktopBridge bridge) bridge.dispose();
    _controller.dispose();
    super.dispose();
  }

  static const _sections = <(IconData, String)>[
    (Icons.calendar_month_rounded, '\u062a\u0642\u0648\u06cc\u0645'),
    (Icons.medication_rounded, '\u062f\u0627\u0631\u0648\u0647\u0627'),
    (Icons.repeat_rounded, '\u0631\u0648\u062a\u06cc\u0646\u200c\u0647\u0627'),
    (Icons.sync_rounded, 'سینک (همگام‌سازی)'),
    (
      Icons.keyboard_rounded,
      '\u0645\u06cc\u0627\u0646\u200c\u0628\u0631\u0647\u0627',
    ),
    (Icons.format_quote_rounded, 'پند روز'),
    (Icons.settings_outlined, 'تنظیمات'),
    (Icons.list_alt_outlined, 'لیست‌ها'),
    (Icons.emoji_events_outlined, 'امتیازها'),
  ];

  void _moreSections(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final i in [7, 8, 6, 4, 3])
              ListTile(
                leading: Icon(
                  _sections[i].$1,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                title: Text(
                  _sections[i].$2,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _section = i);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _quickSync(BuildContext context) async {
    if (!_drive.configured) {
      setState(() => _section = 3);
      return;
    }
    await SyncPage(controller: _sync).connectAndSync(context);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_sync.error ?? _sync.message)));
    }
  }

  Widget _sidebar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget navigation(int i) => ListTile(
      key: ValueKey('nav-$i'),
      dense: true,
      leading: Icon(_sections[i].$1, color: scheme.onTertiary, size: 21),
      title: Text(
        _sections[i].$2,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: scheme.onTertiary, fontSize: 13),
      ),
      selected: _section == i,
      selectedTileColor: scheme.onTertiary.withValues(alpha: .16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: () => setState(() => _section = i),
    );
    return SizedBox(
      width: 220,
      child: Material(
        color: scheme.tertiary,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Image.asset(
                          'logos/cap-todo-emblem.png',
                          width: 44,
                          height: 44,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'CAP ToDo',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onTertiary,
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('quick-sync'),
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onTertiary,
                      ),
                      onPressed: _sync.busy ? null : () => _quickSync(context),
                      icon: _sync.busy
                          ? SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onTertiary,
                              ),
                            )
                          : const Icon(Icons.sync_rounded, size: 19),
                      label: const Text(
                        'همگام‌سازی',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final index in [0, 1, 2, 7, 8]) navigation(index),
                  const SizedBox(height: 16),
                  AdviceCard(
                    text: _publicAdvice.currentMessage,
                    onOpen: () => setState(() => _section = 5),
                    onRefresh: _publicAdvice.refresh,
                    refreshing: _publicAdvice.busy,
                  ),
                ],
              ),
            ),
            Divider(color: scheme.onTertiary.withValues(alpha: .18), height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Column(
                children: [
                  for (final index in [6, 4, 3]) navigation(index),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              FilledButton(onPressed: _load, child: const Text('تلاش دوباره')),
            ],
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller,
        _reminders,
        _sync,
        _publicAdvice,
      ]),
      builder: (context, _) => Theme(
        data: capTheme(_controller.data.themeIndex, _controller.data.darkMode),
        child: Builder(
          builder: (context) => Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final narrow = constraints.maxWidth < 700;
                  final content = Expanded(
                    child: Column(
                      children: [
                        if (_controller.saveError != null)
                          MaterialBanner(
                            content: Text(_controller.saveError!),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    _controller.update(_controller.data),
                                child: const Text('ذخیره مجدد'),
                              ),
                            ],
                          ),
                        if (_reminders.error != null)
                          MaterialBanner(
                            content: Text(_reminders.error!),
                            actions: [
                              TextButton(
                                onPressed: _reminders.start,
                                child: const Text('تلاش مجدد'),
                              ),
                            ],
                          ),
                        Expanded(
                          child: IndexedStack(
                            index: _section,
                            children: [
                              CalendarScreen(
                                storage: _controller,
                                today: widget.today,
                              ),
                              SchedulePage(
                                controller: _controller,
                                medications: true,
                                today: widget.today,
                              ),
                              SchedulePage(
                                controller: _controller,
                                medications: false,
                                today: widget.today,
                              ),
                              SyncPage(controller: _sync),
                              const ShortcutsPage(),
                              AdvicePage(
                                controller: _controller,
                                feed: _publicAdvice,
                              ),
                              AppearancePage(controller: _controller),
                              TaskListsPage(
                                controller: _controller,
                                today: widget.today,
                              ),
                              ScoresPage(
                                controller: _controller,
                                today: widget.today,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _reminders.ready
                                    ? Icons.notifications_active_outlined
                                    : Icons.notifications_off_outlined,
                                size: 15,
                                color: _reminders.ready
                                    ? const Color(0xFF5A8B72)
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _reminders.ready
                                      ? 'یادآوری فعال · بستن پنجره = ادامه کنار ساعت · خروج کامل = توقف یادآوری'
                                      : 'یادآوری سیستم فعال نیست',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'آزمایش اعلان و صدا',
                                onPressed: _reminders.test,
                                icon: const Icon(
                                  Icons.notification_add_outlined,
                                  size: 19,
                                ),
                              ),
                              if (_delivery.supported)
                                IconButton(
                                  tooltip: 'خروج کامل',
                                  onPressed: _exit,
                                  icon: const Icon(
                                    Icons.power_settings_new_rounded,
                                    size: 19,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                  if (narrow) {
                    return Column(
                      children: [
                        content,
                        NavigationBar(
                          selectedIndex: _section < 3 ? _section : 3,
                          onDestinationSelected: (value) {
                            if (value < 3) {
                              setState(() => _section = value);
                            } else {
                              _moreSections(context);
                            }
                          },
                          destinations: [
                            for (var i = 0; i < 3; i++)
                              NavigationDestination(
                                icon: Icon(_sections[i].$1),
                                label: _sections[i].$2,
                              ),
                            const NavigationDestination(
                              icon: Icon(Icons.more_horiz),
                              label: 'بیشتر',
                            ),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      _sidebar(context),
                      const VerticalDivider(width: 1),
                      content,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
