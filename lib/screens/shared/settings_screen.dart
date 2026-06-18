import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushBookings = true;
  bool _pushMessages = true;
  bool _pushPromos = false;
  bool _aiPersonalization = true;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    // During sign-out the router rebuilds this screen for one frame before it
    // redirects to /login; `me` is momentarily null, so bail out gracefully.
    final me = app.me;
    if (me == null) return const SizedBox.shrink();
    final isProvider =
        me.role == UserRole.provider || me.role == UserRole.company;
    final profile = isProvider ? app.repo.providerProfile(me.id) : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: UserAvatar(name: me.name, radius: 20),
                title: Text(me.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${me.role.label} · ${me.email}'),
              ),
            ),
            const SectionHeader(title: 'Notifications'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Booking updates & reminders'),
                    value: _pushBookings,
                    onChanged: (v) => setState(() => _pushBookings = v),
                  ),
                  SwitchListTile(
                    title: const Text('Messages'),
                    value: _pushMessages,
                    onChanged: (v) => setState(() => _pushMessages = v),
                  ),
                  SwitchListTile(
                    title: const Text('Promotions & tips'),
                    value: _pushPromos,
                    onChanged: (v) => setState(() => _pushPromos = v),
                  ),
                ],
              ),
            ),
            const SectionHeader(title: 'AI & privacy'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('AI personalization'),
                    subtitle: const Text(
                        'Use my activity for smarter matching and recommendations',
                        style: TextStyle(fontSize: 12)),
                    value: _aiPersonalization,
                    onChanged: (v) => setState(() => _aiPersonalization = v),
                  ),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy policy'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                ],
              ),
            ),
            if (isProvider && profile != null) ...[
              const SectionHeader(title: 'Provider'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.verified_outlined,
                          color: AppTheme.info),
                      title: const Text('Verification'),
                      subtitle: Text(switch (profile.verification) {
                        VerificationStatus.verified =>
                          'Verified — badge active',
                        VerificationStatus.pending => 'Under review (1–2 days)',
                        VerificationStatus.rejected =>
                          'Rejected — re-submit documents',
                        VerificationStatus.unverified => 'Not verified yet',
                      }),
                      trailing: profile.verification ==
                                  VerificationStatus.unverified ||
                              profile.verification ==
                                  VerificationStatus.rejected
                          ? FilledButton(
                              onPressed: () {
                                app.requestVerification(
                                    'ID + license submitted from settings');
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Verification submitted — review takes 1–2 business days.')));
                              },
                              child: const Text('Verify'),
                            )
                          : null,
                    ),
                    SwitchListTile(
                      title: const Text('Instant booking'),
                      subtitle: const Text(
                          'Let customers book without a quote first',
                          style: TextStyle(fontSize: 12)),
                      value: profile.instantBooking,
                      onChanged: (v) {
                        profile.instantBooking = v;
                        app.touch();
                      },
                    ),
                  ],
                ),
              ),
            ],
            const SectionHeader(title: 'Account'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Change password'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined),
                    title: const Text('Support center'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/support'),
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.logout, color: AppTheme.danger),
                    title: const Text('Log out',
                        style: TextStyle(color: AppTheme.danger)),
                    onTap: () {
                      app.auth.signOut();
                      context.go('/login');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text('ExpertPro v1.0.0 (MVP)',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
