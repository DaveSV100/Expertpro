import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Dashboard for providers AND companies (companies get an extra team card).
class ProviderHomeScreen extends StatelessWidget {
  const ProviderHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final profile = app.repo.providerProfile(me.id);
    if (profile == null) {
      return const Scaffold(
          body: EmptyState(
              icon: Icons.error_outline, title: 'Profile not found'));
    }
    final company = app.repo.companyProfile(me.id);
    final bookings = app.repo.bookingsForProvider(me.id);
    final leads = bookings
        .where((b) => b.status == BookingStatus.pendingQuote)
        .toList();
    final upcoming = bookings.where((b) => b.status.isActive).toList();
    final payments = app.repo
        .paymentsForUser(me.id)
        .where((p) =>
            p.providerUserId == me.id &&
            p.status != PaymentStatus.refunded &&
            p.status != PaymentStatus.failed)
        .toList();
    final earnings =
        payments.fold<double>(0, (sum, p) => sum + p.amount);
    final suggestions = app.repo.suggestionsFor(me.id);
    final advice = app.ai.profileAdvice(profile);

    return Scaffold(
      body: SafeArea(
        child: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  UserAvatar(name: me.name, radius: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(me.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800)),
                            ),
                            if (profile.isVerified) ...[
                              const SizedBox(width: 6),
                              const VerifiedBadge(compact: true),
                            ],
                          ],
                        ),
                        Text(
                            company != null
                                ? 'Company dashboard'
                                : 'Provider dashboard',
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () => context.push('/notifications'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // KPI row
              GridView.count(
                crossAxisCount:
                    Responsive.isMobile(context) ? 2 : 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  StatTile(
                      label: 'Earnings',
                      value: money.format(earnings),
                      icon: Icons.payments_outlined,
                      color: AppTheme.success),
                  StatTile(
                      label: 'Rating',
                      value:
                          '${profile.rating.toStringAsFixed(1)}★ (${profile.reviewCount})',
                      icon: Icons.star_outline,
                      color: AppTheme.amber),
                  StatTile(
                      label: 'Completion rate',
                      value: '${(profile.completionRate * 100).round()}%',
                      icon: Icons.task_alt),
                  StatTile(
                      label: 'Response rate',
                      value: '${(profile.responseRate * 100).round()}%',
                      icon: Icons.bolt),
                ],
              ),
              // AI profile coach
              const SizedBox(height: 12),
              AiCard(
                title: 'AI profile coach — score ${advice.score}/100',
                onTap: () => context.push('/assistant'),
                trailing: const Icon(Icons.chevron_right,
                    size: 18, color: AppTheme.aiPurple),
                child: Text(
                  advice.tips.isEmpty
                      ? 'Excellent profile! Ask me about pricing or how to win more leads.'
                      : advice.tips.first,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
              for (final s in suggestions.take(2)) ...[
                const SizedBox(height: 10),
                AiCard(
                  title: s.title,
                  trailing: IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close,
                        size: 16, color: AppTheme.aiPurple),
                    onPressed: () {
                      s.dismissed = true;
                      app.touch();
                    },
                  ),
                  onTap: s.targetId != null
                      ? () => context.push('/bookings/${s.targetId}')
                      : null,
                  child: Text(s.body,
                      style: const TextStyle(fontSize: 13, height: 1.4)),
                ),
              ],
              if (company != null) ...[
                const SectionHeader(title: 'Company'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(company.legalName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(
                            'Team of ${company.teamSize} · founded ${company.foundedYear}',
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final id in company.teamMemberUserIds)
                              if (app.repo.userById(id) != null)
                                Chip(
                                  avatar: UserAvatar(
                                      name: app.repo.userById(id)!.name,
                                      radius: 12),
                                  label:
                                      Text(app.repo.userById(id)!.name),
                                ),
                            ActionChip(
                              avatar: const Icon(Icons.person_add_alt,
                                  size: 16),
                              label: const Text('Invite member'),
                              onPressed: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(const SnackBar(
                                      content: Text(
                                          'Invite link copied — share it with your team member.'))),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              SectionHeader(
                title: 'New leads (${leads.length})',
                actionLabel: 'All jobs',
                onAction: () => context.go('/bookings'),
              ),
              if (leads.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'No new quote requests. Keep your response time low to rank higher in search.'),
                  ),
                ),
              for (final b in leads) _LeadTile(booking: b),
              SectionHeader(title: 'Upcoming jobs (${upcoming.length})'),
              if (upcoming.isEmpty)
                const Card(
                    child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No upcoming jobs scheduled.'))),
              for (final b in upcoming.take(4)) _LeadTile(booking: b),
              const SectionHeader(title: 'Manage'),
              GridView.count(
                crossAxisCount: Responsive.isMobile(context) ? 2 : 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.4,
                children: [
                  _manageTile(context, Icons.design_services_outlined,
                      'Services', '/my-services'),
                  _manageTile(context, Icons.calendar_month_outlined,
                      'Availability', '/availability'),
                  _manageTile(context, Icons.photo_library_outlined,
                      'Portfolio', '/portfolio'),
                  _manageTile(context, Icons.bar_chart_outlined,
                      'Earnings', '/earnings'),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _manageTile(
      BuildContext context, IconData icon, String label, String route) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const Icon(Icons.chevron_right,
                  size: 18, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeadTile extends StatelessWidget {
  const _LeadTile({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final customer = app.repo.userById(booking.customerUserId);
    final service = app.repo.serviceById(booking.serviceId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () => context.push('/bookings/${booking.id}'),
          leading: UserAvatar(name: customer?.name ?? '?', radius: 20),
          title: Text(service?.title ?? 'Request',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            booking.aiSummary ?? booking.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5),
          ),
          trailing: StatusChip.booking(booking.status),
        ),
      ),
    );
  }
}
