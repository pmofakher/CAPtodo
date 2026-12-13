import 'package:flutter/material.dart';

import '../calendar/calendar_screen.dart';
import '../calendar/calendar_storage.dart';
import '../reminders/desktop_bridge.dart';
import '../reminders/reminder_engine.dart';
import 'planner_controller.dart';
import 'schedule_pages.dart';

class PlannerShell extends StatefulWidget {
  const PlannerShell({super.key, this.storage, this.delivery, this.today});

  final CalendarStorage? storage;
  final ReminderDelivery? delivery;
  final DateTime? today;

  @override
  State<PlannerShell> createState() => _PlannerShellState();
}

class _PlannerShellState extends State<PlannerShell> {
  late final _controller = PlannerController(
    widget.storage ?? FileCalendarStorage(),
  );
  late final _delivery = widget.delivery ?? DesktopBridge();
  late final _reminders = ReminderEngine(_controller, _delivery);
  bool _loading = true;
  bool _exiting = false;
  String? _error;
  int _section = 0;

  @override
  void initState() {
    super.initState();
    if (_delivery case final DesktopBridge bridge) {
      bridge.onExitRequested = _exit;
      bridge.onTrayUnavailable = _reminders.unavailable;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _controller.load();
      if (!mounted) return;
      setState(() => _loading = false);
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
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تغییرات ذخیره نشده‌اند'),
            content: const Text('با خروج، تغییرات ذخیره‌نشده از دست می‌روند.'),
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
  void dispose() {
    _reminders.dispose();
    if (_delivery case final DesktopBridge bridge) bridge.dispose();
    _controller.dispose();
    super.dispose();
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
      listenable: Listenable.merge([_controller, _reminders]),
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFFF8F9FD),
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
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF727C92),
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
                      selectedIndex: _section,
                      onDestinationSelected: (value) =>
                          setState(() => _section = value),
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.calendar_month_rounded),
                          label: 'تقویم',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.medication_rounded),
                          label: 'داروها',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.repeat_rounded),
                          label: 'روتین‌ها',
                        ),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  NavigationRail(
                    backgroundColor: const Color(0xFFEEF1F9),
                    selectedIndex: _section,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (value) =>
                        setState(() => _section = value),
                    leading: Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 20),
                      child: Image.asset(
                        'logos/Golden Feather Mountain Emblem.png',
                        width: 44,
                        height: 44,
                      ),
                    ),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.calendar_month_rounded),
                        label: Text('تقویم'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.medication_rounded),
                        label: Text('داروها'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.repeat_rounded),
                        label: Text('روتین‌ها'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  content,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
