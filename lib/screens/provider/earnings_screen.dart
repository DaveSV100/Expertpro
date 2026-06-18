import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Earnings dashboard: balance, payouts, performance metrics.
class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final profile = app.repo.providerProfile(me.id);
    final payments = app.repo
        .paymentsForUser(me.id)
        .where((p) => p.providerUserId == me.id)
        .toList();
    final released = payments
        .where((p) => p.status == PaymentStatus.released)
        .fold<double>(0, (s, p) => s + p.amount);
    final pending = payments
        .where((p) => p.status == PaymentStatus.held)
        .fold<double>(0, (s, p) => s + p.amount);
    final payouts = app.repo.payoutsForProvider(me.id);
    final paidOut = payouts
        .where((p) => p.status == PayoutStatus.paid)
        .fold<double>(0, (s, p) => s + p.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: AppTheme.navy,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Available for payout',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(moneyCents.format(released - paidOut),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _heroStat('In escrow', moneyCents.format(pending)),
                        _heroStat('Paid out', moneyCents.format(paidOut)),
                        _heroStat('Lifetime', moneyCents.format(released)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (profile != null)
              GridView.count(
                crossAxisCount: Responsive.isMobile(context) ? 2 : 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  StatTile(
                      label: 'Completed jobs',
                      value: '${profile.completedJobs}',
                      icon: Icons.task_alt,
                      color: AppTheme.success),
                  StatTile(
                      label: 'Rating',
                      value: profile.rating.toStringAsFixed(1),
                      icon: Icons.star,
                      color: AppTheme.amber),
                  StatTile(
                      label: 'Completion rate',
                      value: '${(profile.completionRate * 100).round()}%',
                      icon: Icons.verified_outlined),
                  StatTile(
                      label: 'Avg response',
                      value: '${profile.responseMinutes} min',
                      icon: Icons.bolt),
                ],
              ),
            AiCard(
              title: 'AI pricing insight',
              child: Text(
                profile != null
                    ? (app.ai.pricingSuggestion(profile) ??
                        'Add pricing to get market benchmarks.')
                    : '',
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
            const SectionHeader(title: 'Payouts'),
            if (payouts.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No payouts yet'))),
            for (final p in payouts)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_outlined),
                    title: Text(moneyCents.format(p.amount),
                        style:
                            const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(shortDate.format(p.createdAt)),
                    trailing: StatusChip(
                      label: p.status.name,
                      color: p.status == PayoutStatus.paid
                          ? AppTheme.success
                          : AppTheme.amber,
                    ),
                  ),
                ),
              ),
            const SectionHeader(title: 'Earnings history'),
            for (final p in payments)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.south_west,
                        color: AppTheme.success),
                    title: Text(moneyCents.format(p.amount),
                        style:
                            const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        'Booking ${p.bookingId} · ${shortDate.format(p.createdAt)}'),
                    trailing: StatusChip.payment(p.status),
                  ),
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 11.5)),
        ],
      ),
    );
  }
}
