import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Customer profile: contact info, addresses, history, saved pros and
/// quick links to payments/support/settings.
class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final addresses = app.repo.addressesFor(me.id);
    final bookings = app.repo.bookingsForCustomer(me.id);
    final payments = app.repo
        .paymentsForUser(me.id)
        .where((p) => p.customerUserId == me.id)
        .toList();
    final completed =
        bookings.where((b) => b.status == BookingStatus.completed).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: [
          IconButton(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push('/settings')),
        ],
      ),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    UserAvatar(name: me.name, radius: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(me.name,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(me.email,
                              style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13)),
                          if (me.phone != null)
                            Text(me.phone!,
                                style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editProfile(context, app),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: StatTile(
                        label: 'Bookings', value: '${bookings.length}',
                        icon: Icons.event_note)),
                const SizedBox(width: 10),
                Expanded(
                    child: StatTile(
                        label: 'Completed', value: '$completed',
                        icon: Icons.task_alt, color: AppTheme.success)),
                const SizedBox(width: 10),
                Expanded(
                    child: StatTile(
                        label: 'Favorites',
                        value: '${app.repo.favoritesFor(me.id).length}',
                        icon: Icons.favorite, color: AppTheme.danger)),
              ],
            ),
            const SectionHeader(title: 'Addresses'),
            for (final a in addresses)
              Card(
                child: ListTile(
                  leading: Icon(
                      a.label == 'Home' ? Icons.home_outlined : Icons.work_outline),
                  title: Text(a.label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(a.full),
                  trailing: a.isDefault
                      ? const StatusChip(
                          label: 'Default', color: AppTheme.info)
                      : null,
                ),
              ),
            TextButton.icon(
              onPressed: () => _addAddress(context, app),
              icon: const Icon(Icons.add),
              label: const Text('Add address'),
            ),
            const SectionHeader(title: 'Recent payments'),
            if (payments.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No payments yet'))),
            for (final p in payments.take(3))
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(moneyCents.format(p.total),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(shortDate.format(p.createdAt)),
                  trailing: StatusChip.payment(p.status),
                  onTap: () => context.push('/payments'),
                ),
              ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.favorite_outline),
              title: const Text('Saved pros & searches'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/favorites'),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_outlined),
              title: const Text('All payments & receipts'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/payments'),
            ),
            ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Support & disputes'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/support'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _editProfile(BuildContext context, AppState app) {
    final me = app.me!;
    final name = TextEditingController(text: me.name);
    final phone = TextEditingController(text: me.phone);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 10),
            TextField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'Phone')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              me.name = name.text.trim();
              me.phone = phone.text.trim();
              app.touch();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addAddress(BuildContext context, AppState app) {
    final label = TextEditingController(text: 'Home');
    final line1 = TextEditingController();
    final city = TextEditingController(text: 'Austin');
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add address'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: label,
                decoration: const InputDecoration(labelText: 'Label')),
            const SizedBox(height: 10),
            TextField(
                controller: line1,
                decoration:
                    const InputDecoration(labelText: 'Street address')),
            const SizedBox(height: 10),
            TextField(
                controller: city,
                decoration: const InputDecoration(labelText: 'City')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (line1.text.trim().isEmpty) return;
              app.repo.db.addresses.add(Address(
                id: app.repo.db.nextId('addr'),
                userId: app.me!.id,
                label: label.text.trim(),
                line1: line1.text.trim(),
                city: city.text.trim(),
                state: 'TX',
                zip: '78701',
              ));
              app.touch();
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
