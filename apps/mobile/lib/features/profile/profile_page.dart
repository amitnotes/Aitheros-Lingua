import 'package:flutter/material.dart';

import '../../app.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Profile (design S18 area, S17 plans). Course, pack and offline status, then plans.
/// Plans are PROPOSED: the same values the server seeds. No billing exists in this build.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Your learning', style: theme.textTheme.headlineSmall?.copyWith(color: Brand.indigo)),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Course'),
              subtitle: Text('Master French (fr-FR). Instructions in English. ${s.pack.courseId}'),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Content pack'),
              subtitle: Text('${s.pack.manifestLabel}. Installed locally; works offline.'),
            ),
          ),
          const Card(
            child: ListTile(
              title: Text('Account and sync'),
              subtitle: Text('Not in M1. Guest progress stays on this device.'),
              trailing: StatusChip('Not in M1'),
            ),
          ),
          const SizedBox(height: 24),
          Text('Plans', style: theme.textTheme.titleLarge?.copyWith(color: Brand.indigo)),
          const SizedBox(height: 4),
          const Text(
            'Proposed plans and illustrative prices. No live billing. No charge is made.',
            style: TextStyle(color: Brand.charcoal),
          ),
          const SizedBox(height: 12),
          for (final plan in _proposedPlans) _PlanCard(plan: plan),
          const SizedBox(height: 8),
          Text(
            s.pack.notice,
            style: theme.textTheme.bodySmall?.copyWith(color: Brand.charcoal),
          ),
        ],
      ),
    );
  }
}

class _ProposedPlan {
  const _ProposedPlan(this.name, this.price, this.detail);
  final String name;
  final String price;
  final String detail;
}

// Mirrors the server seed in services/api/app/db.py (DEFAULT_PLANS). Not fetched yet.
const _proposedPlans = [
  _ProposedPlan('Free', '₹0', 'Offline French course and sample pack.'),
  _ProposedPlan('Lingua Plus', '₹299 a month', 'Or ₹1,999 a year. Proposed, not for sale.'),
];

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final _ProposedPlan plan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(plan.name),
        subtitle: Text('${plan.price}\n${plan.detail}'),
        isThreeLine: true,
        trailing: const StatusChip('Proposed'),
      ),
    );
  }
}
