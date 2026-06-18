import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models/models.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join ExpertPro')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: const [
              Text(
                'How do you want to use ExpertPro?',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'You can always add another role later.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              SizedBox(height: 24),
              _RoleCard(
                icon: Icons.person_search_rounded,
                title: 'I need services',
                subtitle:
                    'Find, book and pay trusted pros for any job — home, office or business.',
                role: UserRole.customer,
              ),
              SizedBox(height: 14),
              _RoleCard(
                icon: Icons.engineering_rounded,
                title: 'I provide services',
                subtitle:
                    'Build a professional profile, get leads, manage bookings and grow your reputation.',
                role: UserRole.provider,
              ),
              SizedBox(height: 14),
              _RoleCard(
                icon: Icons.business_rounded,
                title: 'We are a company',
                subtitle:
                    'A business account with team members, a company profile and consolidated earnings.',
                role: UserRole.company,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.role,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go('/signup?role=${role.name}'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.navy.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppTheme.navy, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.4)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
