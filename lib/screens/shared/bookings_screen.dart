import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Booking list for any role (customers see their hires, providers their jobs).
class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final isProvider =
        me.role == UserRole.provider || me.role == UserRole.company;
    final bookings = isProvider
        ? app.repo.bookingsForProvider(me.id)
        : app.repo.bookingsForCustomer(me.id);

    final upcoming = bookings
        .where((b) =>
            b.status.isActive ||
            b.status == BookingStatus.pendingQuote ||
            b.status == BookingStatus.quoted)
        .toList();
    final past = bookings.where((b) => !upcoming.contains(b)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isProvider ? 'Jobs' : 'My bookings'),
          bottom: TabBar(tabs: [
            Tab(text: 'Active (${upcoming.length})'),
            Tab(text: 'History (${past.length})'),
          ]),
        ),
        body: CenteredContent(
          child: TabBarView(
            children: [
              _list(upcoming, isProvider,
                  'No active bookings', 'New bookings will appear here.'),
              _list(past, isProvider, 'No booking history yet', null),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(List<Booking> bookings, bool isProvider, String emptyTitle,
      String? emptySubtitle) {
    if (bookings.isEmpty) {
      return EmptyState(
          icon: Icons.event_note, title: emptyTitle, subtitle: emptySubtitle);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) =>
          _BookingTile(booking: bookings[i], isProvider: isProvider),
    );
  }
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.booking, required this.isProvider});

  final Booking booking;
  final bool isProvider;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final other = app.repo.userById(
        isProvider ? booking.customerUserId : booking.providerUserId);
    final service = app.repo.serviceById(booking.serviceId);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/bookings/${booking.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(name: other?.name ?? '?', radius: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(service?.title ?? 'Service',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800)),
                        Text(
                            '${isProvider ? 'Customer' : 'Pro'}: ${other?.name ?? ''}',
                            style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                  StatusChip.booking(booking.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.calendar_today,
                      size: 14, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(fullDate.format(booking.scheduledAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    booking.price > 0 ? money.format(booking.total) : 'TBD',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AppTheme.navy),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
