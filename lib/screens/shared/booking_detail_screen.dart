import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Booking details: status, AI summary, quote handling, timeline, payment,
/// and role-aware actions (accept/reject/start/complete, cancel, review,
/// dispute, chat). Used by customers, providers and companies.
class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final booking = app.repo.bookingById(bookingId);
    if (booking == null) {
      return const Scaffold(
          body: EmptyState(icon: Icons.error_outline, title: 'Booking not found'));
    }
    final me = app.me!;
    final isProvider = me.id == booking.providerUserId;
    final other = app.repo
        .userById(isProvider ? booking.customerUserId : booking.providerUserId);
    final service = app.repo.serviceById(booking.serviceId);
    final quote = app.repo.quoteForBooking(booking.id);
    final payment = app.repo.db.payments
        .where((p) => p.bookingId == booking.id)
        .lastOrNull;
    final timeline = app.repo.timelineFor(booking.id);

    return Scaffold(
      appBar: AppBar(title: Text('Booking ${booking.id}')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(service?.title ?? 'Service',
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                        ),
                        StatusChip.booking(booking.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _info(Icons.person_outline,
                        '${isProvider ? 'Customer' : 'Provider'}: ${other?.name ?? ''}'),
                    _info(Icons.calendar_today,
                        fullDate.format(booking.scheduledAt)),
                    _info(Icons.location_on_outlined, booking.addressText),
                    if (booking.notes.isNotEmpty)
                      _info(Icons.note_outlined, booking.notes),
                    if (booking.attachmentNames.isNotEmpty)
                      _info(Icons.attach_file,
                          booking.attachmentNames.join(', ')),
                    const Divider(height: 22),
                    Text(booking.description,
                        style: const TextStyle(height: 1.45)),
                    if (booking.aiSummary != null) ...[
                      const SizedBox(height: 12),
                      AiCard(
                        title: 'AI job summary',
                        child: Text(booking.aiSummary!,
                            style:
                                const TextStyle(fontSize: 13, height: 1.4)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // ---------------- Quote section ----------------
            if (quote != null && booking.type == BookingType.quote)
              _QuoteSection(booking: booking, quote: quote, isProvider: isProvider),
            // ---------------- Payment section ----------------
            if (payment != null) ...[
              const SectionHeader(title: 'Payment'),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(moneyCents.format(payment.total),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      '${payment.method.name} · ${shortDate.format(payment.createdAt)}'
                      '${payment.promoCode != null ? ' · promo ${payment.promoCode}' : ''}'),
                  trailing: StatusChip.payment(payment.status),
                ),
              ),
            ] else if (booking.price > 0) ...[
              const SectionHeader(title: 'Price'),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(
                      '${moneyCents.format(booking.price)} + ${moneyCents.format(booking.fee)} fee'),
                  trailing: Text(moneyCents.format(booking.total),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
            ],
            // ---------------- Timeline ----------------
            const SectionHeader(title: 'Timeline'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    for (final e in timeline)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            const Icon(Icons.circle,
                                size: 8, color: AppTheme.info),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(e.text,
                                    style: const TextStyle(fontSize: 13.5))),
                            Text(relativeTime(e.at),
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                    if (timeline.isEmpty)
                      const Text('No events yet',
                          style: TextStyle(color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ..._actions(context, app, booking, quote, isProvider),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppTheme.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context, AppState app, Booking booking,
      Quote? quote, bool isProvider) {
    final widgets = <Widget>[];
    void btn(String label, IconData icon, VoidCallback onTap,
        {bool primary = true, Color? color}) {
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: primary
            ? FilledButton.icon(
                onPressed: onTap,
                style: color != null
                    ? FilledButton.styleFrom(backgroundColor: color)
                    : null,
                icon: Icon(icon, size: 18),
                label: Text(label))
            : OutlinedButton.icon(
                onPressed: onTap,
                style: color != null
                    ? OutlinedButton.styleFrom(
                        foregroundColor: color,
                        side: BorderSide(color: color))
                    : null,
                icon: Icon(icon, size: 18),
                label: Text(label)),
      ));
    }

    // Chat is always available.
    btn('Message ${isProvider ? 'customer' : 'pro'}', Icons.chat_bubble_outline,
        () {
      final thread = app.repo.threadBetween(
          booking.customerUserId, booking.providerUserId,
          bookingId: booking.id);
      app.touch();
      context.push('/chat/${thread.id}');
    }, primary: false);

    if (isProvider) {
      switch (booking.status) {
        case BookingStatus.pendingQuote:
          if (quote != null) {
            btn('Send quote (AI-assisted)', Icons.request_quote, () {
              _composeQuote(context, app, booking, quote);
            });
          }
          btn('Decline request', Icons.close, () {
            app.cancelBooking(booking, 'Declined by provider');
          }, primary: false, color: AppTheme.danger);
        case BookingStatus.pendingConfirmation:
          btn('Confirm booking', Icons.check_circle_outline, () {
            app.respondToBooking(booking, BookingStatus.confirmed);
          });
          btn('Reschedule (propose new time)', Icons.schedule, () async {
            final d = await showDatePicker(
                context: context,
                initialDate: booking.scheduledAt,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)));
            if (d != null) {
              booking.scheduledAt = DateTime(d.year, d.month, d.day,
                  booking.scheduledAt.hour, booking.scheduledAt.minute);
              app.repo.addTimelineEvent(
                  booking.id, 'Rescheduled to ${fullDate.format(booking.scheduledAt)}',
                  byUserId: app.me!.id);
              app.touch();
            }
          }, primary: false);
        case BookingStatus.confirmed:
          btn('Start job', Icons.play_arrow, () {
            app.respondToBooking(booking, BookingStatus.inProgress);
          });
        case BookingStatus.inProgress:
          btn('Mark completed', Icons.task_alt, () {
            app.respondToBooking(booking, BookingStatus.completed);
            final payment = app.repo.db.payments
                .where((p) => p.bookingId == booking.id)
                .lastOrNull;
            if (payment != null) payment.status = PaymentStatus.released;
            app.touch();
          }, color: AppTheme.success);
        default:
          break;
      }
    } else {
      // Customer actions
      if (booking.status == BookingStatus.quoted && quote != null) {
        // handled by quote section
      }
      if (booking.status == BookingStatus.completed &&
          !app.repo.hasReviewed(booking.id, app.me!.id)) {
        btn('Leave a review', Icons.star_outline, () {
          context.push('/review/${booking.id}');
        }, color: AppTheme.amber);
      }
      if (booking.status.isActive ||
          booking.status == BookingStatus.pendingQuote ||
          booking.status == BookingStatus.quoted) {
        btn('Cancel booking', Icons.cancel_outlined, () {
          _confirmCancel(context, app, booking);
        }, primary: false, color: AppTheme.danger);
      }
      if ((booking.status == BookingStatus.completed ||
              booking.status == BookingStatus.inProgress) &&
          booking.status != BookingStatus.disputed) {
        btn('Report a problem / open dispute', Icons.flag_outlined, () {
          _openDispute(context, app, booking);
        }, primary: false);
      }
    }
    return widgets;
  }

  void _confirmCancel(BuildContext context, AppState app, Booking booking) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: const Text(
            'Cancelling within 24 hours of the appointment may incur a fee. Held payments are refunded automatically.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keep booking')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              app.cancelBooking(booking, 'Cancelled by customer');
              final payment = app.repo.db.payments
                  .where((p) => p.bookingId == booking.id)
                  .lastOrNull;
              if (payment != null) payment.status = PaymentStatus.refunded;
              Navigator.pop(context);
            },
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
  }

  void _openDispute(BuildContext context, AppState app, Booking booking) {
    final reason = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Open a dispute'),
        content: TextField(
          controller: reason,
          maxLines: 4,
          decoration: const InputDecoration(
              hintText:
                  'Describe what went wrong and what resolution you expect.'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (reason.text.trim().isEmpty) return;
              app.openDispute(booking, reason.text.trim());
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text(
                      'Dispute opened — our resolution team will review within 72h.')));
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _composeQuote(
      BuildContext context, AppState app, Booking booking, Quote quote) {
    final provider = app.repo.providerProfile(booking.providerUserId)!;
    final draft = app.ai.draftQuote(booking, provider);
    final amount =
        TextEditingController(text: draft.amount.toStringAsFixed(0));
    final scope = TextEditingController(text: draft.scope);
    final duration = TextEditingController(text: draft.duration);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send quote'),
        content: SizedBox(
          width: (MediaQuery.sizeOf(context).width - 80).clamp(0.0, 480.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AiCard(
                  title: 'AI draft',
                  child: Text(
                      'Amount, scope and duration were pre-filled by AI from the job description and your pricing. Edit freely before sending.',
                      style: TextStyle(fontSize: 12.5)),
                ),
                const SizedBox(height: 12),
                TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Amount (\$)',
                        prefixIcon: Icon(Icons.attach_money))),
                const SizedBox(height: 10),
                TextField(
                    controller: scope,
                    maxLines: 5,
                    decoration:
                        const InputDecoration(labelText: 'Scope of work')),
                const SizedBox(height: 10),
                TextField(
                    controller: duration,
                    decoration: const InputDecoration(
                        labelText: 'Estimated duration')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final amt = double.tryParse(amount.text) ?? 0;
              if (amt <= 0) return;
              app.sendQuote(quote,
                  amount: amt,
                  scope: scope.text.trim(),
                  duration: duration.text.trim(),
                  aiAssisted: true);
              Navigator.pop(context);
            },
            child: const Text('Send quote'),
          ),
        ],
      ),
    );
  }
}

class _QuoteSection extends StatelessWidget {
  const _QuoteSection(
      {required this.booking, required this.quote, required this.isProvider});

  final Booking booking;
  final Quote quote;
  final bool isProvider;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Quote'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quote.status == QuoteStatus.requested
                            ? 'Awaiting quote from the pro'
                            : moneyCents.format(quote.amount),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusChip(
                      label: quote.status.name,
                      color: switch (quote.status) {
                        QuoteStatus.accepted => AppTheme.success,
                        QuoteStatus.declined ||
                        QuoteStatus.expired =>
                          AppTheme.danger,
                        _ => AppTheme.amber,
                      },
                    ),
                  ],
                ),
                if (quote.scopeOfWork.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(quote.scopeOfWork,
                      style: const TextStyle(fontSize: 13.5, height: 1.45)),
                ],
                if (quote.estimatedDuration.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Estimated duration: ${quote.estimatedDuration}',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary)),
                ],
                if (quote.aiAssisted)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 14, color: AppTheme.aiPurple),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text('Drafted with AI assistance',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.aiPurple)),
                        ),
                      ],
                    ),
                  ),
                if (!isProvider && quote.status == QuoteStatus.sent) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.danger,
                              side:
                                  const BorderSide(color: AppTheme.danger)),
                          onPressed: () => app.declineQuote(quote),
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            app.acceptQuote(quote);
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Quote accepted — waiting for the pro to confirm.')));
                          },
                          child: const Text('Accept quote'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
