import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/provider_card.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.categoryId});

  final String categoryId;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  String? _subcategoryId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final category = app.repo.categoryById(widget.categoryId);
    if (category == null) {
      return const Scaffold(body: EmptyState(icon: Icons.error_outline, title: 'Category not found'));
    }
    final subs = app.repo.subcategoriesOf(category.id);
    var providers = app.repo.providersInCategory(category.id);
    if (_subcategoryId != null) {
      final providerIdsWithSub = app.repo.db.services
          .where((s) => s.subcategoryId == _subcategoryId)
          .map((s) => s.providerUserId)
          .toSet();
      providers = providers
          .where((p) => providerIdsWithSub.contains(p.userId))
          .toList();
    }
    providers.sort((a, b) {
      final feat = (b.featured ? 1 : 0) - (a.featured ? 1 : 0);
      return feat != 0 ? feat : b.rating.compareTo(a.rating);
    });

    return Scaffold(
      appBar: AppBar(title: Text(category.name)),
      body: CenteredContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(category.description,
                  style: const TextStyle(color: AppTheme.textSecondary)),
            ),
            if (subs.isNotEmpty)
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _subcategoryId == null,
                      onSelected: (_) =>
                          setState(() => _subcategoryId = null),
                    ),
                    const SizedBox(width: 8),
                    for (final sub in subs)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(sub.name),
                          selected: _subcategoryId == sub.id,
                          onSelected: (sel) => setState(
                              () => _subcategoryId = sel ? sub.id : null),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: providers.isEmpty
                  ? const EmptyState(
                      icon: Icons.person_search,
                      title: 'No providers in this category yet')
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: Responsive.gridColumns(context),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: 176,
                      ),
                      itemCount: providers.length,
                      itemBuilder: (context, i) =>
                          ProviderCard(profile: providers[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
