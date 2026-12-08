import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/common.dart';

/// S10 Speak hub. In M1 these features are NOT live. They are shown with their status.
/// Nothing here records audio, scores pronunciation, or calls an AI provider.
class SpeakPage extends StatelessWidget {
  const SpeakPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Speak')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _Item(
            title: 'Pronunciation',
            status: 'Not in M1',
            body: 'Recording and assessment are planned for M4. No pronunciation score is produced in this build.',
          ),
          _Item(
            title: 'Sound lab',
            status: 'Not in M1',
            body: 'Sound drills are planned for M4 with educator-reviewed content.',
          ),
          _Item(
            title: 'Conversation coach',
            status: 'Simulated',
            body: 'The coach is not connected to any AI provider. No replies are generated here.',
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.title, required this.status, required this.body});
  final String title;
  final String status;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Brand.indigo))),
              StatusChip(status),
            ]),
            const SizedBox(height: 8),
            Text(body),
          ],
        ),
      ),
    );
  }
}
