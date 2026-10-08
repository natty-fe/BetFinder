import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _scheduleSaved = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 44),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Modern 2-bedroom apartment · Bole Medhanialem',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: context.colors.inkSoft),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 12,
                spacing: 20,
                children: [
                  SizedBox(
                    width: 740,
                    child: Text.rich(
                      TextSpan(
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontSize: 38,
                                ),
                        children: [
                          const TextSpan(text: 'Reminders that '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Color(0xFF4ADE80),
                                  Color(0xFFFACC15),
                                  Color(0xFFFB923C),
                                  Color(0xFFF87171),
                                ],
                              ).createShader(bounds),
                              child: Text(
                                'grow louder',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontSize: 38,
                                    ),
                              ),
                            ),
                          ),
                          const TextSpan(text: ' as time runs out'),
                        ],
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _showSchedule,
                    icon: const Icon(Icons.tune),
                    label: Text(
                      _scheduleSaved ? 'Schedule saved' : 'Manage schedule',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 760;
                  const contract = _ContractWarningCard();
                  const reminders = Column(
                    children: [
                      _RentDueCard(),
                      SizedBox(height: 14),
                      _StopWarningsCard(),
                    ],
                  );
                  if (stacked) {
                    return const Column(
                      children: [
                        contract,
                        SizedBox(height: 14),
                        reminders,
                      ],
                    );
                  }
                  return const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: contract),
                      SizedBox(width: 16),
                      Expanded(flex: 5, child: reminders),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              const _AlertPreviewCard(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSchedule() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => const _ScheduleDialog(),
    );
    if (saved == true && mounted) {
      setState(() => _scheduleSaved = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your reminder schedule was saved.')),
      );
    }
  }
}

class _ContractWarningCard extends StatelessWidget {
  const _ContractWarningCard();

  @override
  Widget build(BuildContext context) {
    return _ReminderCard(
      title: 'CONTRACT-END WARNINGS',
      trailing: const _StatusPill(
        text: 'Contract ends 20 Nov 2026',
        color: Color(0xFF4ADE80),
      ),
      child: Column(
        children: [
          const SizedBox(height: 6),
          SizedBox(
            width: 224,
            height: 224,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const CustomPaint(
                  size: Size.square(220),
                  painter: _ReminderDialPainter(),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '2 of 6',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      'sent',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _LegendPill(
                label: 'Safe · 3 and 2 months',
                color: Color(0xFF4ADE80),
              ),
              _LegendPill(
                label: 'Caution · 1 month, 15 days',
                color: Color(0xFFFACC15),
              ),
              _LegendPill(
                label: 'Urgent · 1 week',
                color: Color(0xFFFB923C),
              ),
              _LegendPill(
                label: 'Critical · last 3 days',
                color: Color(0xFFF87171),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Solid = already sent  ·  pulsing = next  ·  dim = upcoming',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ReminderDialPainter extends CustomPainter {
  const _ReminderDialPainter();

  static const _colors = [
    Color(0xFF4ADE80),
    Color(0xFF4ADE80),
    Color(0xFFFACC15),
    Color(0xFFFACC15),
    Color(0xFFFB923C),
    Color(0xFFF87171),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bounds = rect.deflate(9);
    for (var index = 0; index < _colors.length; index++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..color = _colors[index].withValues(alpha: index < 2 ? 1 : .28);
      final start = -math.pi / 2 + index * math.pi / 3 + .035;
      canvas.drawArc(bounds, start, math.pi / 3 - .07, false, paint);
    }
    final nextPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFFACC15).withValues(alpha: .6);
    canvas.drawArc(
      bounds.deflate(1),
      -math.pi / 2 + 2 * math.pi / 3,
      math.pi / 3,
      false,
      nextPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ReminderDialPainter oldDelegate) => false;
}

class _RentDueCard extends StatelessWidget {
  const _RentDueCard();

  @override
  Widget build(BuildContext context) {
    return _ReminderCard(
      title: 'RENT DUE',
      trailing: const _StatusPill(
        text: 'Sat 10 Oct',
        color: Color(0xFFFACC15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '3',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: const Color(0xFFFACC15),
                      fontSize: 68,
                      height: 1,
                    ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 10, bottom: 9),
                child: Text('days to pay',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text('ETB 14,400 / month',
              style: Theme.of(context).textTheme.titleSmall),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: _DashedDivider(),
          ),
          const Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _ReminderStep('✓  3 days before · sent', Color(0xFFFACC15)),
              _ReminderStep('1 day before · Fri 9 Oct', Color(0xFFFB923C)),
              _ReminderStep('Due day · Sat 10 Oct', Color(0xFFF87171)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Once you pay, the remaining reminders stop',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF4ADE80),
                ),
          ),
        ],
      ),
    );
  }
}

class _StopWarningsCard extends StatelessWidget {
  const _StopWarningsCard();

  @override
  Widget build(BuildContext context) {
    return _ReminderCard(
      child: Row(
        children: [
          const Icon(Icons.lock_outline, color: Color(0xFFFACC15), size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stop warnings is locked',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'Unlocks 13 Nov, once the 1-week warning is sent. 37 days to go.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 9),
                const OutlinedButton(
                  onPressed: null,
                  child: Text('Stop contract warnings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertPreviewCard extends StatelessWidget {
  const _AlertPreviewCard();

  @override
  Widget build(BuildContext context) {
    const alerts = [
      _AlertInfo(
        'SAFE',
        'Your contract ends in 3 months',
        'Plenty of time. Think about renewing or looking for a new place.',
        Color(0xFF4ADE80),
        Icons.eco_outlined,
      ),
      _AlertInfo(
        'CAUTION',
        'Your contract ends in 1 month',
        'Start planning. Ask your owner about renewal terms.',
        Color(0xFFFACC15),
        Icons.event_note_outlined,
      ),
      _AlertInfo(
        'URGENT',
        'Your contract ends in 1 week',
        'Time to decide. Talk to your owner about renewing or moving out.',
        Color(0xFFFB923C),
        Icons.warning_amber_outlined,
      ),
      _AlertInfo(
        'CRITICAL',
        'Last 3 days: contract ends 20 Nov',
        'Confirm your renewal or move-out now so nothing is missed.',
        Color(0xFFF87171),
        Icons.error_outline,
      ),
    ];
    return _ReminderCard(
      title: 'PREVIEW  ·  How the alerts will look',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 880
              ? 4
              : constraints.maxWidth > 550
                  ? 2
                  : 1;
          final itemWidth =
              (constraints.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final alert in alerts)
                SizedBox(
                  width: itemWidth,
                  child: _AlertTile(alert: alert),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AlertInfo {
  final String severity;
  final String title;
  final String description;
  final Color color;
  final IconData icon;

  const _AlertInfo(
    this.severity,
    this.title,
    this.description,
    this.color,
    this.icon,
  );
}

class _AlertTile extends StatelessWidget {
  final _AlertInfo alert;

  const _AlertTile({required this.alert});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 174),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface2,
        borderRadius: BorderRadius.circular(AppRadius.s),
        border: Border.all(color: context.colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(alert.icon, color: alert.color, size: 20),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Yenebet · ${alert.severity.toLowerCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StatusPill(text: alert.severity, color: alert.color),
          const SizedBox(height: 8),
          Text(alert.title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 5),
          Text(alert.description, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;

  const _ReminderCard({this.title, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.colors.surface.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: context.colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null || trailing != null) ...[
            Row(
              children: [
                if (title != null)
                  Expanded(
                    child: Text(
                      title!,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: context.colors.inkSoft,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _ReminderStep extends StatelessWidget {
  final String label;
  final Color color;

  const _ReminderStep(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Text(label,
          style:
              Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 9).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: 4,
              height: 1,
              color: context.colors.line,
            ),
          ),
        );
      },
    );
  }
}

class _ScheduleDialog extends StatefulWidget {
  const _ScheduleDialog();

  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  final Set<int> _enabled = {0, 1, 2, 3, 4, 5, 6, 7, 8};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Notification schedule'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('PAYMENT REMINDERS'),
              _toggle(0, '3 days before'),
              _toggle(1, '1 day before'),
              _toggle(2, 'On the due day'),
              const _CustomReminderInput(
                label: 'days before payment',
                initialValue: '5',
              ),
              const SizedBox(height: 14),
              _sectionTitle('CONTRACT-END WARNINGS'),
              _toggle(3, '3 months'),
              _toggle(4, '2 months'),
              _toggle(5, '1 month'),
              _toggle(6, '15 days'),
              _toggle(7, '1 week'),
              _toggle(8, 'Last 3 days'),
              const _CustomReminderInput(
                label: 'days before contract end',
                initialValue: '45',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() => _enabled
            ..clear()
            ..addAll(List.generate(9, (index) => index))),
          child: const Text('Reset to default'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Save schedule'),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 5),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.colors.primary,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
              ),
        ),
      );

  Widget _toggle(int index, String label) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      value: _enabled.contains(index),
      onChanged: (value) => setState(() {
        if (value) {
          _enabled.add(index);
        } else {
          _enabled.remove(index);
        }
      }),
    );
  }
}

class _CustomReminderInput extends StatelessWidget {
  final String label;
  final String initialValue;

  const _CustomReminderInput({
    required this.label,
    required this.initialValue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: TextFormField(
            initialValue: initialValue,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(isDense: true),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
        TextButton(onPressed: () {}, child: const Text('Add')),
      ],
    );
  }
}
