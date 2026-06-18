import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Portfolio management: galleries with media, captions and AI tags.
class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final portfolios = app.repo.portfoliosFor(me.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Portfolio')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newPortfolio(context, app),
        icon: const Icon(Icons.add),
        label: const Text('New gallery'),
      ),
      body: CenteredContent(
        child: portfolios.isEmpty
            ? const EmptyState(
                icon: Icons.photo_library_outlined,
                title: 'Show off your best work',
                subtitle:
                    'Profiles with portfolio photos get 2x more bookings. Before/after shots convert best.')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final pf in portfolios) ...[
                    SectionHeader(
                      title: pf.title,
                      actionLabel: 'Add media',
                      onAction: () => _addMedia(context, app, pf),
                    ),
                    if (pf.description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(pf.description,
                            style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13)),
                      ),
                    _MediaGrid(portfolioId: pf.id),
                  ],
                  const SizedBox(height: 80),
                ],
              ),
      ),
    );
  }

  void _newPortfolio(BuildContext context, AppState app) {
    final title = TextEditingController();
    final description = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New gallery'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 10),
            TextField(
                controller: description,
                decoration: const InputDecoration(
                    labelText: 'Description (optional)')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (title.text.trim().isEmpty) return;
              app.repo.db.portfolios.add(Portfolio(
                id: app.repo.db.nextId('pf'),
                providerUserId: app.me!.id,
                title: title.text.trim(),
                description: description.text.trim(),
              ));
              app.touch();
              Navigator.pop(context);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _addMedia(BuildContext context, AppState app, Portfolio pf) {
    final caption = TextEditingController();
    var beforeAfter = false;
    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Add media'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'In the MVP this attaches a demo image; production wires this to camera/gallery upload.',
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 10),
              TextField(
                  controller: caption,
                  decoration:
                      const InputDecoration(labelText: 'Caption')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Before / after'),
                value: beforeAfter,
                onChanged: (v) => setDialog(() => beforeAfter = v),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final tags = app.ai.suggestTags(caption.text);
                app.repo.db.portfolioMedia.add(PortfolioMedia(
                  id: app.repo.db.nextId('pm'),
                  portfolioId: pf.id,
                  type: MediaType.image,
                  url:
                      'https://picsum.photos/seed/${pf.id}${DateTime.now().millisecondsSinceEpoch % 1000}/640/420',
                  caption: caption.text.trim(),
                  isBeforeAfter: beforeAfter,
                  aiTags: tags,
                ));
                app.touch();
                Navigator.pop(context);
                if (tags.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(
                          '✨ AI tagged: ${tags.map((t) => '#$t').join(' ')}')));
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaGrid extends StatelessWidget {
  const _MediaGrid({required this.portfolioId});
  final String portfolioId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final media = app.repo.mediaFor(portfolioId);
    if (media.isEmpty) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No media yet — add your first photo.')));
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: Responsive.isMobile(context) ? 2 : 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.4,
      ),
      itemCount: media.length,
      itemBuilder: (context, i) {
        final m = media[i];
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                m.url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppTheme.navy.withValues(alpha: 0.08),
                  child:
                      const Icon(Icons.image, color: AppTheme.navy, size: 36),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: InkWell(
                  onTap: () {
                    app.repo.db.portfolioMedia.remove(m);
                    app.touch();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delete_outline,
                        size: 16, color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  color: Colors.black.withValues(alpha: 0.55),
                  child: Text(
                    '${m.isBeforeAfter ? '↔ ' : ''}${m.caption}'
                    '${m.aiTags.isNotEmpty ? '\n✨ ${m.aiTags.take(3).map((t) => '#$t').join(' ')}' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: Colors.white, fontSize: 10.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
