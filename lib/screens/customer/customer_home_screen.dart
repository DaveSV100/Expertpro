import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/provider_card.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.me!;
    final categories = app.repo.categories();
    final featured = app.repo.featuredProviders();
    final recommended = app.ai.recommendedFor(user.id);
    final suggestions = app.repo.suggestionsFor(user.id);
    final activeBookings = app.repo
        .bookingsForCustomer(user.id)
        .where((b) => b.status.isActive || b.status == BookingStatus.quoted)
        .toList();

    return Scaffold(
      body: SafeArea(
        child: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  UserAvatar(name: user.name, radius: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hi, ${user.name.split(' ').first} 👋',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        const Text('What do you need done today?',
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.textSecondary)),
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
              // Search bar → search results
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/search'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.search, color: AppTheme.textSecondary),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Try "leaking water heater"…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppTheme.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // AI assistant entry point
              AiCard(
                title: 'Not sure what you need?',
                onTap: () => context.push('/assistant'),
                trailing: const Icon(Icons.chevron_right,
                    size: 18, color: AppTheme.aiPurple),
                child: const Text(
                  'Describe your problem in plain words and the AI assistant will find the right category and the best pros for it.',
                  style: TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 12),
                AiCard(
                  title: suggestions.first.title,
                  child: Text(suggestions.first.body,
                      style: const TextStyle(fontSize: 13, height: 1.4)),
                ),
              ],
              if (activeBookings.isNotEmpty) ...[
                SectionHeader(
                  title: 'Your active bookings',
                  actionLabel: 'See all',
                  onAction: () => context.go('/bookings'),
                ),
                for (final b in activeBookings.take(2))
                  _ActiveBookingTile(booking: b),
              ],
              SectionHeader(
                title: 'Browse categories',
                actionLabel: 'All',
                onAction: () => context.push('/search'),
              ),
              SizedBox(
                height: 116,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final cat = categories[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push('/categories/${cat.id}'),
                      child: Container(
                        width: 92,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(categoryIcon(cat.iconName),
                                color: AppTheme.navy, size: 28),
                            const SizedBox(height: 8),
                            Flexible(
                              child: Text(cat.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600)),
                            ),
                            if (cat.trending)
                              const Text('🔥 Trending',
                                  style: TextStyle(fontSize: 9)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SectionHeader(title: 'Featured pros'),
              _providerGrid(context, featured),
              const SectionHeader(title: 'Recommended for you'),
              AiCard(
                title: 'Personalized by AI',
                child: Text(
                  'Based on your bookings and interests in '
                  '${app.repo.customerProfile(user.id)?.preferredCategoryIds.map((id) => app.repo.categoryById(id)?.name).whereType<String>().join(', ') ?? 'your area'}.',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              const SizedBox(height: 10),
              _providerGrid(context, recommended),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _providerGrid(BuildContext context, List<ProviderProfile> providers) {
    final cols = Responsive.gridColumns(context);
    if (cols == 1) {
      return Column(
        children: [
          for (final p in providers.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ProviderCard(profile: p),
            ),
        ],
      );
    }
    return GridView.count(
      crossAxisCount: cols,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.9,
      children: [
        for (final p in providers.take(cols * 2)) ProviderCard(profile: p),
      ],
    );
  }
}

class _ActiveBookingTile extends StatelessWidget {
  const _ActiveBookingTile({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final provider = app.repo.userById(booking.providerUserId);
    final service = app.repo.serviceById(booking.serviceId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: () => context.push('/bookings/${booking.id}'),
          leading: UserAvatar(name: provider?.name ?? '?', radius: 20),
          title: Text(service?.title ?? 'Service',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(provider?.name ?? ''),
          trailing: StatusChip.booking(booking.status),
        ),
      ),
    );
  }
}
