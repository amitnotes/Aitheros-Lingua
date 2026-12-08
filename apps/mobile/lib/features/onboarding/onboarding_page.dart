import 'package:flutter/material.dart';

import '../../app.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// FR-01: guest onboarding with goal, current level and a 5/10/15 minute routine.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const goals = {
    'study': 'Study abroad and campus life',
    'work': 'Work and meetings',
    'travel': 'Travel and everyday tasks',
    'confidence': 'Speaking confidence',
  };
  static const levels = {'A1': 'Beginner (A1)', 'A2': 'Elementary (A2)'};
  static const minuteOptions = [5, 10, 15];

  String _goal = 'travel';
  String _level = 'A1';
  int _minutes = 10;
  bool _saving = false;

  Future<void> _start() async {
    setState(() => _saving = true);
    final service = AppScope.of(context);
    await service.completeOnboarding(goal: _goal, level: _level, minutes: _minutes);
    if (!mounted) return;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const DemoBanner(),
            const SizedBox(height: 24),
            Text('Master French', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Brand.indigo)),
            const SizedBox(height: 8),
            Text(
              'Practical French for everyday situations. Instructions are in English. '
              'This build uses a demo sample pack, works offline, and has no live AI or billing.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Text('What is your goal?', style: Theme.of(context).textTheme.titleMedium),
            for (final e in goals.entries)
              RadioListTile<String>(
                value: e.key,
                groupValue: _goal,
                title: Text(e.value),
                onChanged: (v) => setState(() => _goal = v!),
              ),
            const SizedBox(height: 16),
            Text('Your current level', style: Theme.of(context).textTheme.titleMedium),
            for (final e in levels.entries)
              RadioListTile<String>(
                value: e.key,
                groupValue: _level,
                title: Text(e.value),
                onChanged: (v) => setState(() => _level = v!),
              ),
            const SizedBox(height: 16),
            Text('Daily routine', style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 8,
              children: [
                for (final m in minuteOptions)
                  ChoiceChip(
                    label: Text('$m min'),
                    selected: _minutes == m,
                    onSelected: (_) => setState(() => _minutes = m),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _saving ? null : _start,
              child: const Text('Start as guest'),
            ),
            const SizedBox(height: 8),
            Text(
              'Guest progress stays on this device. ${service.pack.manifestLabel}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
