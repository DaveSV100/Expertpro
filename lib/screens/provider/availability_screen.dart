import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Weekly availability rules + blackout dates.
class AvailabilityScreen extends StatelessWidget {
  const AvailabilityScreen({super.key});

  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    var rules = app.repo.availabilityFor(me.id);
    // New providers start with a default Mon–Fri schedule.
    if (rules.isEmpty) {
      for (var d = 1; d <= 7; d++) {
        app.repo.db.availabilityRules.add(AvailabilityRule(
          id: app.repo.db.nextId('avail'),
          providerUserId: me.id,
          weekday: d,
          startHour: 8,
          endHour: 18,
          enabled: d <= 5,
        ));
      }
      rules = app.repo.availabilityFor(me.id);
    }
    final blackouts = app.repo.blackoutsFor(me.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Availability')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SectionHeader(title: 'Weekly schedule'),
            Card(
              child: Column(
                children: [
                  for (final r in rules)
                    SwitchListTile(
                      title: Text(_days[r.weekday - 1],
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(r.enabled
                          ? '${r.startHour}:00 – ${r.endHour}:00'
                          : 'Unavailable'),
                      value: r.enabled,
                      onChanged: (v) {
                        r.enabled = v;
                        app.touch();
                      },
                      secondary: r.enabled
                          ? IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _editHours(context, app, r),
                            )
                          : null,
                    ),
                ],
              ),
            ),
            SectionHeader(
              title: 'Blackout dates',
              actionLabel: 'Add',
              onAction: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 1)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (d != null) {
                  app.repo.db.blackoutDates.add(BlackoutDate(
                    id: app.repo.db.nextId('bo'),
                    providerUserId: me.id,
                    date: d,
                    reason: 'Unavailable',
                  ));
                  app.touch();
                }
              },
            ),
            if (blackouts.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                          'No blackout dates. Add days you cannot work — they are removed from instant booking.'))),
            for (final b in blackouts)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_busy,
                      color: AppTheme.danger),
                  title: Text(fullDate.format(b.date).split(' · ').first),
                  subtitle: Text(b.reason),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      app.repo.db.blackoutDates.remove(b);
                      app.touch();
                    },
                  ),
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _editHours(BuildContext context, AppState app, AvailabilityRule rule) {
    var start = rule.startHour.toDouble();
    var end = rule.endHour.toDouble();
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text('Hours — ${_days[rule.weekday - 1]}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${start.round()}:00 – ${end.round()}:00',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              RangeSlider(
                values: RangeValues(start, end),
                min: 5,
                max: 23,
                divisions: 18,
                onChanged: (v) => setDialog(() {
                  start = v.start;
                  end = v.end;
                }),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                // AvailabilityRule hours are final-free fields via new rule
                app.repo.db.availabilityRules.remove(rule);
                app.repo.db.availabilityRules.add(AvailabilityRule(
                  id: rule.id,
                  providerUserId: rule.providerUserId,
                  weekday: rule.weekday,
                  startHour: start.round(),
                  endHour: end.round(),
                  enabled: rule.enabled,
                ));
                app.touch();
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
