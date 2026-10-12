// SCREEN: Notifications
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/core.dart';
import '../features/notifications/application/notification_dashboard_provider.dart';
import '../widgets/shell.dart';
import '../widgets/water_wave.dart';

// ═════════════════════════ SCREEN 4: NOTIFICATIONS ═════════════════════════
class DialP extends CustomPainter {
  final double pulse;
  DialP(this.pulse);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero), r = s.width / 2 - 16;
    const cols = [C.g, C.g, C.y, C.y, C.o, C.r];
    const gapA = 8 * math.pi / 180, seg = 2 * math.pi / 6;
    for (var i = 0; i < 6; i++) {
      final o = i < 2 ? 1.0 : (i == 2 ? .45 + .55 * pulse : .22);
      final p = Paint()
        ..color = a(cols[i], o)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round;
      c.drawArc(Rect.fromCircle(center: ctr, radius: r),
          -math.pi / 2 + i * seg + gapA / 2 + .08, seg - gapA - .16, false, p);
    }
  }

  @override
  bool shouldRepaint(DialP o) => o.pulse != pulse;
}

class NotifScreen extends StatefulWidget {
  const NotifScreen({
    super.key,
    this.dashboard,
    this.onSaveSchedule,
    this.onStopWarnings,
    this.onMarkNotificationRead,
  });

  final NotificationDashboard? dashboard;
  final Future<void> Function(ReminderPreferences preferences)? onSaveSchedule;
  final Future<void> Function(String contractId)? onStopWarnings;
  final Future<void> Function(String notificationId)? onMarkNotificationRead;

  @override
  State<NotifScreen> createState() => _NotifS();
}

class _NotifS extends State<NotifScreen> with SingleTickerProviderStateMixin {
  late final AnimationController pc = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat(reverse: true);
  bool mg = false;
  late final List<bool> pay = List.filled(3, true);
  late final List<bool> con = List.filled(6, true);
  String _billDaysInput = '5';
  String _contractDaysInput = '45';
  int? _customBillDays;
  int? _customContractDays;
  bool _resettingDefaults = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences(widget.dashboard?.preferences);
  }

  @override
  void didUpdateWidget(covariant NotifScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dashboard != widget.dashboard) {
      _loadPreferences(widget.dashboard?.preferences);
    }
  }

  void _loadPreferences(ReminderPreferences? preferences) {
    if (preferences == null) return;
    const billLabels = ['3d', '1d', 'due'];
    for (var i = 0; i < pay.length; i++) {
      pay[i] = preferences.enabledBillOffsets.contains(billLabels[i]);
    }
    const contractLabels = ['3m', '2m', '1m', '15d', '7d'];
    for (var i = 0; i < contractLabels.length; i++) {
      con[i] = preferences.enabledContractOffsets.contains(contractLabels[i]);
    }
    con[5] = preferences.contractFinalEnabled;
    _customBillDays = preferences.customBillDaysBefore;
    _customContractDays = preferences.customContractDaysBefore;
    _billDaysInput = (_customBillDays ?? 5).toString();
    _contractDaysInput = (_customContractDays ?? 45).toString();
  }

  Future<void> _saveSchedule() async {
    final previous =
        widget.dashboard?.preferences ?? const ReminderPreferences();
    const billLabels = ['3d', '1d', 'due'];
    const contractLabels = ['3m', '2m', '1m', '15d', '7d'];
    final preferences = ReminderPreferences(
      enabledBillOffsets: [
        if (_resettingDefaults)
          ...billReminderOffsets
        else
          ...previous.enabledBillOffsets.where(
            (offset) => !billLabels.contains(offset),
          ),
        for (var i = 0; i < billLabels.length; i++)
          if (pay[i]) billLabels[i],
      ],
      enabledContractOffsets: [
        for (var i = 0; i < contractLabels.length; i++)
          if (con[i]) contractLabels[i],
      ],
      customBillDaysBefore: _customBillDays,
      customContractDaysBefore: _customContractDays,
      contractFinalEnabled: con[5],
      preferredTime: previous.preferredTime,
      channels: previous.channels,
      language: previous.language,
    );
    try {
      await widget.onSaveSchedule?.call(preferences);
      if (!mounted) return;
      setState(() {
        mg = false;
        _resettingDefaults = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your reminder schedule was saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  void _resetSchedule() {
    setState(() {
      pay.fillRange(0, pay.length, true);
      con.fillRange(0, con.length, true);
      _customBillDays = null;
      _customContractDays = null;
      _billDaysInput = '5';
      _contractDaysInput = '45';
      _resettingDefaults = true;
    });
  }

  void _addCustomDays({required bool contract}) {
    final input = contract ? _contractDaysInput : _billDaysInput;
    final days = _validCustomDay(input);
    if (days == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a number of days from 1 to 365.')),
      );
      return;
    }
    setState(() {
      if (contract) {
        _customContractDays = days;
      } else {
        _customBillDays = days;
      }
      _resettingDefaults = false;
    });
  }

  int? _validCustomDay(String value) {
    final days = int.tryParse(value.trim());
    return days != null && days >= 1 && days <= 365 ? days : null;
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthName(date.month)} ${date.year}';

  String _monthName(int month) => const [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ][month - 1];

  String _offsetLabel(String offset) => switch (offset) {
        '3d' => '3 days before',
        '1d' => '1 day before',
        'due' => 'Due day',
        'overdue_1' => '3 days overdue',
        'overdue_2' => '6 days overdue',
        'overdue_3' => '9 days overdue',
        'overdue_4' => '12 days overdue',
        'overdue_5' => '15 days overdue',
        _ when offset.startsWith('custom_') =>
          '${offset.substring(7, offset.length - 1)} days before',
        _ => offset,
      };

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Widget card(Widget child, {Gradient? grad}) => Glass(child,
      r: 28,
      blur: 22,
      op: .56,
      bd: C.line,
      grad: grad,
      pad: const EdgeInsets.all(26));

  Widget alert(Color c, IconData ic, String when, String badge, String title,
          String text, double bgA, double bdA,
          {bool pulse = false, VoidCallback? onTap}) =>
      Hov(
        r: 22,
        lift: 4,
        glow: true,
        onTap: onTap,
        b: (hv) {
          final box = Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                gradient: lg([a(c, bgA), a(C.card, .6)]),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: a(c, bdA))),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                AnimatedBuilder(
                  animation: pc,
                  builder: (_, __) => Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: a(c, pulse ? .25 : .2),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: pulse
                              ? [
                                  BoxShadow(
                                      color: a(C.r, .4 * (1 - pc.value)),
                                      spreadRadius: 10 * pc.value)
                                ]
                              : null),
                      child: Icon(ic, size: 22, color: c)),
                ),
                gw(12),
                Expanded(child: Text(when, style: mn(12, w: w7, c: C.t2))),
                pill(badge,
                    bg: a(c, .22),
                    fg: c,
                    w: w8,
                    fs: 11,
                    pad:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3)),
              ]),
              gap(12),
              Text(title, style: mn(17, w: w8)),
              gap(12),
              Text(text, style: mn(14, c: C.body, h: 1.6)),
            ]),
          );
          return pulse
              ? WaterWave(hovering: hv, child: box)
              : box; // critical contract-end panel ripples like water when hovered a while
        },
      );

  Widget tr(String t, bool v, ValueChanged<bool> on) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
              color: C.raise,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line)),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(t, style: mn(15)),
            GestureDetector(
              onTap: () => setState(() => on(!v)),
              child: AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  width: 46,
                  height: 26,
                  decoration: BoxDecoration(
                      color: v ? C.g : C.line,
                      borderRadius: BorderRadius.circular(99)),
                  child: AnimatedAlign(
                      duration: const Duration(milliseconds: 380),
                      alignment:
                          v ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                          margin: const EdgeInsets.all(3),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: v ? const Color(0xFF052E16) : C.tx)))),
            ),
          ]),
        ),
      );

  Widget add(
    String v,
    String t, {
    required ValueChanged<String> onChanged,
    required VoidCallback onAdd,
  }) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          SizedBox(
            width: 76,
            height: 44,
            child: TextFormField(
                key: ValueKey(v),
                initialValue: v,
                onChanged: onChanged,
                keyboardType: TextInputType.number,
                style: mn(15, w: w7),
                decoration: InputDecoration(
                    filled: true,
                    fillColor: C.raise,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: C.line)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: C.mint)))),
          ),
          gw(10),
          Expanded(child: Text(t, style: mn(14, c: C.t2))),
          Btn('Add', on: onAdd),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final wide = !narrow(context);
    final contract = widget.dashboard?.upcomingContract;
    final bill = widget.dashboard?.upcomingBill;
    final now = DateTime.now();
    final daysLeft = contract?.endDate.difference(now).inDays;
    final contractReminders = widget.dashboard?.reminders
            .where((reminder) =>
                reminder.kind == 'contract_end' &&
                reminder.status == 'sent' &&
                reminder.scheduledFor.isBefore(contract?.endDate ?? now))
            .length ??
        0;
    final billReminders = widget.dashboard?.reminders
        .where((reminder) =>
            reminder.kind == 'bill' &&
            reminder.status != 'skipped' &&
            reminder.status != 'cancelled')
        .toList()
      ?..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
    final contractReminderCount = widget.dashboard?.reminders
            .where((reminder) =>
                reminder.kind == 'contract_end' &&
                reminder.status != 'skipped' &&
                reminder.status != 'cancelled')
            .length ??
        0;
    final dial = card(Stack(children: [
      Positioned(
          top: 90,
          left: 0,
          right: 0,
          child: Center(
              child: Container(
                  width: 380,
                  height: 380,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                          colors: [a(C.mint, .14), a(C.mint, 0)],
                          stops: const [.3, 1]))))),
      Column(children: [
        Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    lbl('CONTRACT-END WARNINGS'),
                    gap(4),
                    h2('$contractReminders of $contractReminderCount sent')
                  ])),
              pin(contract == null
                  ? 'No active contract'
                  : 'Contract ends ${_formatDate(contract.endDate)}'),
            ]),
        gap(16),
        Hov(
          r: 150,
          scale: 1.03,
          glow: false,
          b: (_) => SizedBox(
            width: 300,
            height: 300,
            child: AnimatedBuilder(
                animation: pc,
                builder: (_, __) => CustomPaint(
                    painter: DialP(pc.value),
                    child: Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${daysLeft?.clamp(0, 999) ?? 0}',
                          style: fr(56, h: 1)),
                      Text('days left', style: mn(14, c: C.t2))
                    ])))),
          ),
        ),
        gap(16),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              pin('Safe · 3 and 2 months', C.g),
              pin('Caution · 1 month, 15 days', C.y),
              pin('Urgent · 1 week', C.o, .14, .55),
              pin('Critical · last 3 days', C.r, .14, .6)
            ]),
        gap(16),
        Text('Solid = already sent · pulsing = next · dim = upcoming',
            textAlign: TextAlign.center, style: mn(13, c: C.t2)),
      ]),
    ]));

    final rent = card(
        grad: lg([const Color(0xFF1B4E80), C.card], 160, const [0, .65]),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            lbl('RENT DUE'),
            pin(bill == null ? 'No upcoming bill' : _formatDate(bill.dueDate))
          ]),
          gap(16),
          Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                    '${bill == null ? 0 : bill.dueDate.difference(now).inDays.clamp(0, 999)}',
                    style: fr(76, c: C.y, h: 1)),
                gw(12),
                Text('days to pay', style: mn(20, w: w7))
              ]),
          gap(16),
          Text.rich(TextSpan(children: [
            TextSpan(
                text: 'ETB ${bill?.amount.toString() ?? '0'}',
                style: mn(26, w: w8)),
            TextSpan(text: ' / month', style: mn(15, c: C.t2))
          ])),
          gap(22),
          SizedBox(
              height: 2,
              child: Stack(clipBehavior: Clip.none, children: const [
                Positioned(
                    left: -26,
                    right: -26,
                    top: 0,
                    bottom: 0,
                    child: CustomPaint(painter: Dash(C.line, line: true)))
              ])),
          gap(16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final reminder
                in (billReminders ?? const <ScheduledReminder>[]).take(3))
              pin(
                '${_offsetLabel(reminder.offsetLabel)} · ${reminder.status == 'sent' ? 'sent' : _formatDate(reminder.scheduledFor)}',
                reminder.status == 'sent' ? C.y : C.o,
                reminder.status == 'sent' ? .14 : .14,
                reminder.status == 'sent' ? .55 : .55,
              ),
            if (billReminders?.isEmpty ?? true)
              pin('No scheduled payment reminders', C.t2),
          ]),
          gap(16),
          Row(children: [
            const Icon(Icons.check_circle_outline, size: 18, color: C.g),
            gw(8),
            Expanded(
                child: Text('Once you pay, the remaining reminders stop',
                    style: mn(14, w: w7, c: C.g)))
          ]),
        ]));

    final lock =
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        SizedBox(
            width: 64,
            height: 64,
            child: Stack(alignment: Alignment.center, children: [
              Icon(Icons.notifications_off_outlined,
                  size: 40, color: a(C.t2, .5)),
              const Positioned(
                  right: 4,
                  bottom: 4,
                  child: Icon(Icons.lock, size: 22, color: C.t2))
            ])),
        gw(16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              (daysLeft ?? 999) <= 3
                  ? 'Stop warnings is available'
                  : 'Stop warnings is locked',
              style: mn(17, w: w8)),
          gap(4),
          Text(
              contract == null
                  ? 'An active contract is needed to stop warnings.'
                  : (daysLeft ?? 999) <= 3
                      ? 'Your contract is ending soon. You can stop its remaining warnings.'
                      : 'Unlocks ${_formatDate(contract.endDate.subtract(const Duration(days: 7)))}, once the 1-week warning is sent. ${((daysLeft ?? 7) - 7).clamp(0, 999)} days to go.',
              style: mn(14, c: C.t2, h: 1.5))
        ])),
      ]),
      gap(16),
      Btn('Stop contract warnings',
          dis: contract == null || (daysLeft ?? 999) > 3,
          full: true,
          on: contract == null || widget.onStopWarnings == null
              ? null
              : () async {
                  try {
                    await widget.onStopWarnings!(contract.id);
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error.toString())));
                  }
                }),
    ]));

    final preview =
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              lbl('PREVIEW'),
              gap(4),
              h2('How the alerts will look')
            ]),
            Text('Four levels, each with its own icon and label',
                style: mn(14, c: C.t2)),
          ]),
      gap(16),
      gridN(
          context,
          4,
          widget.dashboard?.notifications.isNotEmpty == true
              ? widget.dashboard!.notifications
                  .take(4)
                  .toList()
                  .asMap()
                  .entries
                  .map((entry) {
                  final notification = entry.value;
                  final style = [
                    (C.g, Icons.check_circle_outline, 'SAFE'),
                    (C.y, Icons.schedule, 'CAUTION'),
                    (C.o, Icons.warning_amber_rounded, 'URGENT'),
                    (C.r, Icons.error_outline, 'CRITICAL'),
                  ][entry.key];
                  return alert(
                    style.$1,
                    style.$2,
                    'Yenebet · ${_formatDate(notification.createdAt)}',
                    notification.readAt == null ? 'NEW' : style.$3,
                    notification.title,
                    notification.body,
                    .14,
                    .45,
                    pulse: notification.readAt == null && entry.key == 3,
                    onTap: notification.readAt == null &&
                            widget.onMarkNotificationRead != null
                        ? () => _markNotificationRead(notification.id)
                        : null,
                  );
                }).toList()
              : [
                  alert(
                      C.g,
                      Icons.check_circle_outline,
                      'Yenebet · 3 months',
                      'SAFE',
                      'Your contract ends in 3 months',
                      'Plenty of time. Think about renewing or looking for a new place.',
                      .14,
                      .4),
                  alert(
                      C.y,
                      Icons.schedule,
                      'Yenebet · 1 month',
                      'CAUTION',
                      'Your contract ends in 1 month',
                      'Start planning. Ask your owner about renewal terms.',
                      .14,
                      .45),
                  alert(
                      C.o,
                      Icons.warning_amber_rounded,
                      'Yenebet · 1 week',
                      'URGENT',
                      'Your contract ends in 1 week',
                      'Time to decide. Talk to your owner about renewing or moving out.',
                      .16,
                      .5),
                  alert(
                      C.r,
                      Icons.error_outline,
                      'Yenebet · last 3 days',
                      'CRITICAL',
                      'Last 3 days: contract ends 20 Nov',
                      'Confirm your renewal or move-out now so nothing is missed.',
                      .2,
                      .6,
                      pulse: true),
                ],
          g: 14),
    ]));

    final scrim = Positioned.fill(
        child: IgnorePointer(
            ignoring: !mg,
            child: GestureDetector(
                onTap: () => setState(() => mg = false),
                child: AnimatedOpacity(
                    opacity: mg ? 1 : 0,
                    duration: const Duration(milliseconds: 550),
                    child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: Container(
                            color: a(const Color(0xFF050E1A), .55)))))));

    final drawer = Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !mg,
        child: AnimatedSlide(
          offset: Offset(mg ? 0 : 1.05, 0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          child: Container(
            width: math.min(420, MediaQuery.of(context).size.width * .92),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
                color: a(C.card, .96),
                border: Border(left: BorderSide(color: a(C.mint, .35))),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0xCC000000),
                      blurRadius: 60,
                      offset: Offset(-30, 0),
                      spreadRadius: -20)
                ]),
            child: Material(
              color: Colors.transparent,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                              child:
                                  Text('Notification schedule', style: fr(28))),
                          roundBtn(Icons.close,
                              on: () => setState(() => mg = false))
                        ]),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              gap(8),
                              lbl('PAYMENT REMINDERS'),
                              for (var i = 0; i < 3; i++)
                                tr(
                                    [
                                      '3 days before',
                                      '1 day before',
                                      'On the due day'
                                    ][i],
                                    pay[i],
                                    (v) => pay[i] = v),
                              add(_customBillDays?.toString() ?? _billDaysInput,
                                  'days before payment',
                                  onChanged: (value) => _billDaysInput = value,
                                  onAdd: () => _addCustomDays(contract: false)),
                              gap(14),
                              lbl('CONTRACT-END WARNINGS'),
                              for (var i = 0; i < 6; i++)
                                tr(
                                    [
                                      '3 months before',
                                      '2 months before',
                                      '1 month before',
                                      '15 days before',
                                      '1 week before',
                                      'Last 3 days'
                                    ][i],
                                    con[i],
                                    (v) => con[i] = v),
                              add(
                                  _customContractDays?.toString() ??
                                      _contractDaysInput,
                                  'days before contract end',
                                  onChanged: (value) =>
                                      _contractDaysInput = value,
                                  onAdd: () => _addCustomDays(contract: true)),
                            ]),
                      ),
                    ),
                    gap(14),
                    Row(children: [
                      Expanded(
                          child: Btn('Reset to default', on: _resetSchedule)),
                      gw(10),
                      Expanded(
                          flex: 14,
                          child:
                              Btn('Save schedule', p: true, on: _saveSchedule)),
                    ]),
                  ]),
            ),
          ),
        ),
      ),
    );

    return Shell(
      active: 'notif',
      notif: true,
      over: [scrim, drawer],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Rise(
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: 16,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      contract == null
                          ? 'No active rental contract'
                          : '${contract.propertyTitle} · ${_formatDate(contract.endDate)}',
                      style: mn(14, c: C.t2)),
                  gap(6),
                  Builder(builder: (_) {
                    const g = LinearGradient(colors: [C.g, C.y, C.o, C.r]);
                    return Text.rich(TextSpan(style: fr(40), children: [
                      const TextSpan(text: 'Reminders that '),
                      TextSpan(
                          text: 'grow louder',
                          style: GoogleFonts.fraunces(
                              fontSize: 40,
                              fontWeight: w6,
                              height: 1.1,
                              foreground: Paint()
                                ..shader = g.createShader(
                                    const Rect.fromLTWH(0, 0, 220, 44)))),
                      const TextSpan(text: ' as time runs out'),
                    ]));
                  }),
                ]),
                Btn('Manage schedule',
                    p: true,
                    ic: Icons.tune,
                    on: () => setState(() => mg = true)),
              ]),
        ),
        gap(20),
        Rise(
          d: 80,
          wide
              ? IntrinsicHeight(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                      Expanded(flex: 115, child: dial),
                      gw(20),
                      Expanded(
                          flex: 100,
                          child: Column(
                              children: [Expanded(child: rent), gap(20), lock]))
                    ]))
              : Column(children: [dial, gap(20), rent, gap(20), lock]),
        ),
        gap(20),
        Rise(d: 320, preview),
        gap(24),
      ]),
    );
  }

  Future<void> _markNotificationRead(String notificationId) async {
    try {
      await widget.onMarkNotificationRead?.call(notificationId);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }
}
