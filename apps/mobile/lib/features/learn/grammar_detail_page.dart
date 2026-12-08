import 'package:flutter/material.dart';

import '../../app.dart';
import '../../data/content_pack.dart';
import '../../theme.dart';
import '../../widgets/audio_buttons.dart';

/// S06 Grammar (FR-19): concept, rule, conjugation table and linked examples.
class GrammarDetailPage extends StatelessWidget {
  const GrammarDetailPage({super.key, required this.rule});
  final GrammarRule rule;

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context);
    final examples = [
      for (final id in rule.exampleSentenceIds) service.pack.sentenceById(id),
    ].whereType<Sentence>().toList();
    return Scaffold(
      appBar: AppBar(title: Text(rule.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(rule.explanation, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          for (final verb in rule.conjugation.entries) ...[
            Text(verb.key, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Brand.indigo)),
            Table(
              border: TableBorder.all(color: Brand.grey),
              children: [
                for (final row in verb.value.entries)
                  TableRow(children: [
                    Padding(padding: const EdgeInsets.all(8), child: Text(row.key)),
                    Padding(padding: const EdgeInsets.all(8), child: Text(row.value)),
                  ]),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Text('Examples', style: Theme.of(context).textTheme.titleMedium),
          for (final s in examples)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.target),
                    Text(s.gloss, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    AudioButtons(text: s.target),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
