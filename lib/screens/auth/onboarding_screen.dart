import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

/// Role-specific onboarding completed right after sign-up.
/// Customers: contact + address + interests. Providers/companies: the
/// professional profile that powers their marketplace listing.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController(text: 'Austin');
  final _headline = TextEditingController();
  final _bio = TextEditingController();
  final _rate = TextEditingController();
  final _serviceArea = TextEditingController();
  final _years = TextEditingController();
  final _companyDescription = TextEditingController();
  final _teamSize = TextEditingController();
  final Set<String> _selectedCategories = {};
  String? _error;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.me;
    if (user == null) return const SizedBox.shrink();
    final isCustomer = user.role == UserRole.customer;
    final isCompany = user.role == UserRole.company;

    return Scaffold(
      appBar: AppBar(
        title: Text(isCustomer
            ? 'Set up your account'
            : 'Build your ${isCompany ? 'company' : 'professional'} profile'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => app.auth.signOut(),
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                isCustomer
                    ? 'Tell us a little about you so we can match you with nearby pros.'
                    : 'A complete profile gets up to 5x more leads. You can edit everything later.',
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    hintText: 'Phone number',
                    prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: 12),
              if (isCustomer) ...[
                TextField(
                  controller: _address,
                  decoration: const InputDecoration(
                      hintText: 'Street address',
                      prefixIcon: Icon(Icons.home_outlined)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _city,
                  decoration: const InputDecoration(
                      hintText: 'City',
                      prefixIcon: Icon(Icons.location_city_outlined)),
                ),
                const SizedBox(height: 20),
                const Text('What services are you interested in?',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ] else ...[
                TextField(
                  controller: _headline,
                  decoration: const InputDecoration(
                      hintText: 'Headline, e.g. "Master Plumber · Same-day service"',
                      prefixIcon: Icon(Icons.title)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bio,
                  maxLines: 4,
                  decoration: InputDecoration(
                      hintText: isCompany
                          ? 'Company description — what you do, crew size, guarantees'
                          : 'Bio — specialty, experience, what makes you different'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _rate,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            hintText: 'Hourly rate (\$)',
                            prefixIcon: Icon(Icons.attach_money)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _years,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            hintText: 'Years of experience',
                            prefixIcon: Icon(Icons.timeline)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _serviceArea,
                  decoration: const InputDecoration(
                      hintText: 'Service area, e.g. "Austin metro · 25 mi"',
                      prefixIcon: Icon(Icons.map_outlined)),
                ),
                if (isCompany) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _teamSize,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        hintText: 'Team size',
                        prefixIcon: Icon(Icons.groups_outlined)),
                  ),
                ],
                const SizedBox(height: 20),
                const Text('Which categories do you work in?',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final cat in app.repo.categories())
                    FilterChip(
                      label: Text(cat.name),
                      selected: _selectedCategories.contains(cat.id),
                      onSelected: (sel) => setState(() {
                        sel
                            ? _selectedCategories.add(cat.id)
                            : _selectedCategories.remove(cat.id);
                      }),
                    ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppTheme.danger)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => _finish(app, user),
                child: const Text('Finish setup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _finish(AppState app, AppUser user) {
    final isCustomer = user.role == UserRole.customer;
    if (!isCustomer) {
      if (_headline.text.trim().isEmpty ||
          _bio.text.trim().isEmpty ||
          _selectedCategories.isEmpty) {
        setState(() => _error =
            'Headline, bio and at least one category are required — they power your listing.');
        return;
      }
    }
    user.phone = _phone.text.trim().isEmpty ? user.phone : _phone.text.trim();

    if (isCustomer) {
      final profile = app.repo.customerProfile(user.id);
      profile?.preferredCategoryIds = _selectedCategories.toList();
      if (_address.text.trim().isNotEmpty) {
        app.repo.db.addresses.add(Address(
          id: app.repo.db.nextId('addr'),
          userId: user.id,
          label: 'Home',
          line1: _address.text.trim(),
          city: _city.text.trim(),
          state: 'TX',
          zip: '78701',
          isDefault: true,
        ));
      }
    } else {
      final profile = app.repo.providerProfile(user.id);
      if (profile != null) {
        profile
          ..headline = _headline.text.trim()
          ..bio = _bio.text.trim()
          ..categoryIds = _selectedCategories.toList()
          ..hourlyRate = double.tryParse(_rate.text) ?? 0
          ..yearsExperience = int.tryParse(_years.text) ?? 0
          ..serviceArea = _serviceArea.text.trim();
      }
      if (user.role == UserRole.company) {
        final company = app.repo.companyProfile(user.id);
        company
          ?..description = _companyDescription.text.trim().isEmpty
              ? _bio.text.trim()
              : _companyDescription.text.trim()
          ..teamSize = int.tryParse(_teamSize.text) ?? 1;
      }
    }
    app.auth.completeOnboarding();
  }
}
