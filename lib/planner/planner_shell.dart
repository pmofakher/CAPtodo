import '../appearance/app_theme.dart';
import '../appearance/appearance_page.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../calendar/calendar_screen.dart';
import '../calendar/calendar_storage.dart';
import '../reminders/desktop_bridge.dart';
import '../reminders/reminder_engine.dart';
import 'planner_controller.dart';
import 'planner_save_error_banner.dart';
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
  bool _sidebarCollapsed = false;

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
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  static const _sections = <int, (IconData, String)>{
    0: (Icons.calendar_month_rounded, 'تقویم'),
    2: (Icons.repeat_rounded, 'روتین‌ها'),
    3: (Icons.login_rounded, 'ورود به حساب'),
    4: (Icons.keyboard_rounded, 'میان‌برها'),
    5: (Icons.format_quote_rounded, 'پند روز'),
    6: (Icons.settings_outlined, 'تنظیمات'),
    7: (Icons.list_alt_outlined, 'لیست‌ها'),
    8: (Icons.emoji_events_outlined, 'امتیازها'),
  };

  static const _mainSections = [0, 7, 2, 8];

  bool get _showShortcuts => switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.macOS ||
    TargetPlatform.linux => true,
    _ => false,
  };

  List<int> get _utilitySections => [6, if (_showShortcuts) 4, 3];

  void _moreSections(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final section in _utilitySections)
              ListTile(
                leading: Icon(_sections[section]!.$1),
                title: Text(_sections[section]!.$2),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _section = section);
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
    final colors = Theme.of(context).colorScheme;
    final collapsed = _sidebarCollapsed;
    final collapseLabel = collapsed ? 'باز کردن سایدبار' : 'جمع کردن سایدبار';

    Widget navigation(int section) {
      final (icon, label) = _sections[section]!;
      final selected = _section == section;
      void open() => setState(() => _section = section);
      if (collapsed) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: IconButton(
            key: ValueKey('nav-$section'),
            tooltip: label,
            isSelected: selected,
            style: IconButton.styleFrom(
              foregroundColor: colors.onTertiary,
              backgroundColor: selected
                  ? colors.onTertiary.withValues(alpha: .16)
                  : null,
            ),
            icon: Icon(icon, size: 21),
            onPressed: open,
          ),
        );
      }
      return ListTile(
        key: ValueKey('nav-$section'),
        dense: true,
        leading: Icon(icon, color: colors.onTertiary, size: 21),
        title: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.onTertiary, fontSize: 13),
        ),
        selected: selected,
        selectedTileColor: colors.onTertiary.withValues(alpha: .16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: open,
      );
    }

    return SizedBox(
      width: collapsed ? 64 : 220,
      child: Material(
        color: colors.tertiary,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  collapsed ? 8 : 12,
                  12,
                  collapsed ? 8 : 12,
                  8,
                ),
                children: [
                  Row(
                    mainAxisAlignment: collapsed
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      if (!collapsed) ...[
                        Image.asset(
                          'logos/cap-todo-emblem.png',
                          width: 36,
                          height: 36,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'CAP ToDo',
                            maxLines: 1,
                            style: TextStyle(
                              color: colors.onTertiary,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ],
                      IconButton(
                        key: const Key('sidebar-toggle'),
                        tooltip: collapseLabel,
                        color: colors.onTertiary,
                        icon: Icon(
                          collapsed ? Icons.chevron_right : Icons.chevron_left,
                        ),
                        onPressed: () =>
                            setState(() => _sidebarCollapsed = !collapsed),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final section in _mainSections) navigation(section),
                  const SizedBox(height: 16),
                  if (collapsed)
                    navigation(5)
                  else
                    AdviceCard(
                      text: _publicAdvice.currentMessage,
                      onOpen: () => setState(() => _section = 5),
                      onRefresh: _publicAdvice.refresh,
                      refreshing: _publicAdvice.busy,
                    ),
                ],
              ),
            ),
            Divider(color: colors.onTertiary.withValues(alpha: .18), height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(
                collapsed ? 8 : 12,
                6,
                collapsed ? 8 : 12,
                10,
              ),
              child: Column(
                children: [
                  for (final section in _utilitySections) navigation(section),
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
                        PlannerSaveErrorBanner(controller: _controller),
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
                            index: _sections.keys.toList().indexOf(_section),
                            children: [
                              CalendarScreen(
                                storage: _controller,
                                today: widget.today,
                                onSync: () => _quickSync(context),
                                syncBusy: _sync.busy,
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
                        if (_delivery.supported)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  tooltip: 'آزمایش اعلان و صدا',
                                  onPressed: _reminders.test,
                                  icon: const Icon(
                                    Icons.notification_add_outlined,
                                    size: 19,
                                  ),
                                ),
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
                          selectedIndex: !_mainSections.contains(_section)
                              ? _mainSections.length
                              : _mainSections.indexOf(_section),
                          onDestinationSelected: (value) {
                            if (value < _mainSections.length) {
                              setState(() => _section = _mainSections[value]);
                            } else {
                              _moreSections(context);
                            }
                          },
                          destinations: [
                            for (final i in _mainSections)
                              NavigationDestination(
                                icon: Icon(_sections[i]!.$1),
                                label: _sections[i]!.$2,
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
