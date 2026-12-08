import 'package:flutter/material.dart';

import '../../app.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Profile: course, pack and offline status. No account or billing in M1.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
          const Card(
            child: ListTile(
              title: Text('Plans'),
              subtitle: Text('No plans or payments are active. No charge is made in this build.'),
              trailing: StatusChip('Simulated'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.pack.notice,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Brand.charcoal),
          ),
        ],
      ),
    );
  }
}
