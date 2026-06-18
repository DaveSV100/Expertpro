import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Payments, invoices and receipts for the signed-in user.
class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final payments = app.repo.paymentsForUser(me.id);
    final isProvider =
        me.role == UserRole.provider || me.role == UserRole.company;

    final spentOrEarned = payments
        .where((p) => p.status != PaymentStatus.refunded &&
            p.status != PaymentStatus.failed)
        .fold<double>(
            0,
            (sum, p) => sum +
                (isProvider
                    ? (p.providerUserId == me.id ? p.amount : 0)
                    : (p.customerUserId == me.id ? p.total : 0)));

    return Scaffold(
      appBar: AppBar(title: const Text('Payments')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined,
                        color: AppTheme.navy, size: 32),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(moneyCents.format(spentOrEarned),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w800)),
                        Text(isProvider ? 'Total earned' : 'Total spent',
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeader(title: 'Transactions'),
            if (payments.isEmpty)
              const EmptyState(
                  icon: Icons.receipt_long, title: 'No payments yet'),
            for (final p in payments)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(
                      p.customerUserId == me.id
                          ? Icons.arrow_outward
                          : Icons.south_west,
                      color: p.customerUserId == me.id
                          ? AppTheme.danger
                          : AppTheme.success,
                    ),
                    title: Text(moneyCents.format(
                        p.customerUserId == me.id ? p.total : p.amount),
                        style:
                            const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                        'Booking ${p.bookingId} · ${p.method.name} · ${shortDate.format(p.createdAt)}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        StatusChip.payment(p.status),
                        TextButton(
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact),
                          onPressed: () => _receipt(context, app, p),
                          child: const Text('Receipt',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _receipt(BuildContext context, AppState app, Payment p) {
    final booking = app.repo.bookingById(p.bookingId);
    final service = booking == null
        ? null
        : app.repo.serviceById(booking.serviceId);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Receipt ${p.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(service?.title ?? 'Service',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _line('Service amount', moneyCents.format(p.amount)),
            _line('Platform fee', moneyCents.format(p.fee)),
            if (p.discount > 0)
              _line('Discount (${p.promoCode})',
                  '−${moneyCents.format(p.discount)}'),
            const Divider(),
            _line('Total', moneyCents.format(p.total), bold: true),
            const SizedBox(height: 8),
            Text('Paid via ${p.method.name} on ${fullDate.format(p.createdAt)}',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false}) {
    final style = TextStyle(
        fontWeight: bold ? FontWeight.w800 : FontWeight.w400, fontSize: 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Text(value, style: style),
        ],
      ),
    );
  }
}
