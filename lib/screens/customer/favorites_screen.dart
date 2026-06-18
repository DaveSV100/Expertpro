import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/provider_card.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final favorites = app.repo.favoritesFor(me.id);
    final saved = app.repo.db.savedSearches
        .where((s) => s.customerUserId == me.id)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (saved.isNotEmpty) ...[
              const SectionHeader(title: 'Saved searches'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in saved)
                    ActionChip(
                      avatar: const Icon(Icons.search, size: 16),
                      label: Text(s.query),
                      onPressed: () => context.push(
                          '/search?q=${Uri.encodeComponent(s.query)}'),
                    ),
                ],
              ),
            ],
            const SectionHeader(title: 'Favorite pros'),
            if (favorites.isEmpty)
              const EmptyState(
                icon: Icons.favorite_border,
                title: 'No favorites yet',
                subtitle:
                    'Tap the heart on any provider to save them for later.',
              )
            else
              for (final f in favorites)
                if (app.repo.providerProfile(f.providerUserId) != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ProviderCard(
                        profile:
                            app.repo.providerProfile(f.providerUserId)!),
                  ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
