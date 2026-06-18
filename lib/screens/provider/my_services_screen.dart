import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Provider's service catalog management (CRUD + AI tagging).
class MyServicesScreen extends StatelessWidget {
  const MyServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final services = app.repo.db.services
        .where((s) => s.providerUserId == me.id)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My services')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, app, null),
        icon: const Icon(Icons.add),
        label: const Text('Add service'),
      ),
      body: CenteredContent(
        child: services.isEmpty
            ? const EmptyState(
                icon: Icons.design_services_outlined,
                title: 'No services yet',
                subtitle:
                    'Add your first service so customers can find and book you.')
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: services.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final s = services[i];
                  return Card(
                    child: ListTile(
                      onTap: () => _edit(context, app, s),
                      title: Text(s.title,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: s.active
                                  ? null
                                  : TextDecoration.lineThrough)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.description,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          if (s.aiTags.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Wrap(
                                spacing: 4,
                                children: [
                                  const Icon(Icons.auto_awesome,
                                      size: 12, color: AppTheme.aiPurple),
                                  for (final t in s.aiTags.take(4))
                                    Text('#$t',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.aiPurple)),
                                ],
                              ),
                            ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            s.fixedPrice
                                ? money.format(s.price)
                                : '${money.format(s.price)}/hr',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy),
                          ),
                          Switch(
                            value: s.active,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: (v) {
                              s.active = v;
                              app.touch();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  /// Width for the edit dialog: a comfortable 460 on tablets/desktop, but
  /// never wider than the screen (minus dialog insets) on a phone.
  static double _dialogWidth(BuildContext context) =>
      (MediaQuery.sizeOf(context).width - 80).clamp(0.0, 460.0);

  void _edit(BuildContext context, AppState app, Service? existing) {
    final me = app.me!;
    final profile = app.repo.providerProfile(me.id)!;
    final title = TextEditingController(text: existing?.title);
    final description = TextEditingController(text: existing?.description);
    final price = TextEditingController(
        text: existing?.price.toStringAsFixed(0) ?? '');
    var fixed = existing?.fixedPrice ?? false;
    var instant = existing?.instantBooking ?? true;
    var categoryId = existing?.categoryId ??
        profile.categoryIds.firstOrNull ??
        app.repo.categories().first.id;

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(existing == null ? 'Add service' : 'Edit service'),
          content: SizedBox(
            width: _dialogWidth(context),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                      controller: title,
                      decoration:
                          const InputDecoration(labelText: 'Title')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: description,
                      maxLines: 3,
                      decoration:
                          const InputDecoration(labelText: 'Description')),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: categoryId,
                    isExpanded: true,
                    items: [
                      for (final c in app.repo.categories())
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setDialog(() => categoryId = v!),
                    decoration:
                        const InputDecoration(labelText: 'Category'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                      controller: price,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Price (\$)')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fixed price (vs. hourly)'),
                    value: fixed,
                    onChanged: (v) => setDialog(() => fixed = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Instant booking'),
                    value: instant,
                    onChanged: (v) => setDialog(() => instant = v),
                  ),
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
                final p = double.tryParse(price.text) ?? 0;
                if (title.text.trim().isEmpty || p <= 0) return;
                final tags = app.ai
                    .suggestTags('${title.text} ${description.text}');
                if (existing == null) {
                  app.repo.db.services.add(Service(
                    id: app.repo.db.nextId('svc'),
                    providerUserId: me.id,
                    categoryId: categoryId,
                    title: title.text.trim(),
                    description: description.text.trim(),
                    price: p,
                    fixedPrice: fixed,
                    instantBooking: instant,
                    aiTags: tags,
                  ));
                } else {
                  existing
                    ..title = title.text.trim()
                    ..description = description.text.trim()
                    ..price = p
                    ..fixedPrice = fixed
                    ..instantBooking = instant
                    ..aiTags = tags;
                }
                app.touch();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(
                        'Service saved · AI tagged it: ${tags.take(3).map((t) => '#$t').join(' ')}')));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
