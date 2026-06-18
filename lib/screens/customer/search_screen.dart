import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/provider_card.dart';

enum _Sort { bestMatch, rating, priceLow, priceHigh, fastest }

/// Marketplace search with semantic (natural language) matching, filters
/// and sorting — the Amazon/MercadoLibre-style results page.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery, this.initialCategoryId});

  final String? initialQuery;
  final String? initialCategoryId;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _query =
      TextEditingController(text: widget.initialQuery ?? '');
  String? _categoryId;
  double _minRating = 0;
  double _maxRate = 200;
  bool _verifiedOnly = false;
  bool _instantOnly = false;
  _Sort _sort = _Sort.bestMatch;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.initialCategoryId;
  }

  List<ProviderProfile> _results(AppState app) {
    var list = _query.text.trim().isEmpty
        ? app.repo.allProviders()
        : app.ai.semanticSearch(_query.text, userId: app.me?.id);
    if (_categoryId != null) {
      list = list.where((p) => p.categoryIds.contains(_categoryId)).toList();
    }
    list = list
        .where((p) =>
            p.rating >= _minRating &&
            (p.hourlyRate <= _maxRate || _maxRate >= 200) &&
            (!_verifiedOnly || p.isVerified) &&
            (!_instantOnly || p.instantBooking))
        .toList();
    switch (_sort) {
      case _Sort.bestMatch:
        break; // semantic order already applied
      case _Sort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case _Sort.priceLow:
        list.sort((a, b) => a.hourlyRate.compareTo(b.hourlyRate));
      case _Sort.priceHigh:
        list.sort((a, b) => b.hourlyRate.compareTo(a.hourlyRate));
      case _Sort.fastest:
        list.sort((a, b) => a.responseMinutes.compareTo(b.responseMinutes));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final results = _results(app);
    final categories = app.repo.categories();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: widget.initialQuery == null && _categoryId == null,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search naturally: "my AC blows warm air"',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _query.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _query.clear()),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
        toolbarHeight: 72,
      ),
      body: CenteredContent(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: [
                  FilterChip(
                    avatar: const Icon(Icons.tune, size: 16),
                    label: const Text('Filters'),
                    selected: _verifiedOnly || _instantOnly || _minRating > 0,
                    onSelected: (_) => _openFilters(),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(switch (_sort) {
                      _Sort.bestMatch => 'Best match',
                      _Sort.rating => 'Top rated',
                      _Sort.priceLow => 'Price ↑',
                      _Sort.priceHigh => 'Price ↓',
                      _Sort.fastest => 'Fastest reply',
                    }),
                    selected: true,
                    onSelected: (_) => _openSort(),
                  ),
                  const SizedBox(width: 8),
                  for (final cat in categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat.name),
                        selected: _categoryId == cat.id,
                        onSelected: (sel) => setState(
                            () => _categoryId = sel ? cat.id : null),
                      ),
                    ),
                ],
              ),
            ),
            if (_query.text.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AiCard(
                  title: 'Semantic search active',
                  child: Text(
                    _aiSearchExplainer(app),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ),
            Expanded(
              child: results.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off,
                      title: 'No pros match your search',
                      subtitle:
                          'Try different words — the AI understands natural descriptions like "water stain on ceiling".')
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: Responsive.gridColumns(context),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: 176,
                      ),
                      itemCount: results.length,
                      itemBuilder: (context, i) =>
                          ProviderCard(profile: results[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _aiSearchExplainer(AppState app) {
    final scores = app.ai.categoryScores(_query.text);
    if (scores.isEmpty) {
      return 'Matching across provider names, services and skills.';
    }
    final top = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final names = top
        .take(2)
        .map((e) => app.repo.categoryById(e.key)?.name)
        .whereType<String>()
        .join(' and ');
    return 'Your description matches $names. Results are ranked by relevance, rating and trust signals.';
  }

  void _openSort() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in _Sort.values)
              RadioListTile<_Sort>(
                title: Text(switch (s) {
                  _Sort.bestMatch => 'Best match (AI ranking)',
                  _Sort.rating => 'Highest rating',
                  _Sort.priceLow => 'Price: low to high',
                  _Sort.priceHigh => 'Price: high to low',
                  _Sort.fastest => 'Fastest response time',
                }),
                value: s,
                groupValue: _sort,
                onChanged: (v) {
                  setState(() => _sort = v!);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void both(VoidCallback fn) {
            setSheet(fn);
            setState(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filters',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Verified pros only'),
                    value: _verifiedOnly,
                    onChanged: (v) => both(() => _verifiedOnly = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Instant booking only'),
                    value: _instantOnly,
                    onChanged: (v) => both(() => _instantOnly = v),
                  ),
                  Text('Minimum rating: ${_minRating.toStringAsFixed(1)}★'),
                  Slider(
                    value: _minRating,
                    max: 5,
                    divisions: 10,
                    onChanged: (v) => both(() => _minRating = v),
                  ),
                  Text(_maxRate >= 200
                      ? 'Max hourly rate: any'
                      : 'Max hourly rate: \$${_maxRate.round()}'),
                  Slider(
                    value: _maxRate,
                    min: 30,
                    max: 200,
                    divisions: 17,
                    onChanged: (v) => both(() => _maxRate = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => both(() {
                            _verifiedOnly = false;
                            _instantOnly = false;
                            _minRating = 0;
                            _maxRate = 200;
                          }),
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
