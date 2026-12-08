import 'package:flutter/material.dart';

import '../../data/content_pack.dart';
import '../../theme.dart';
import '../../widgets/audio_buttons.dart';

/// S05 Sentences: contextual phrase, English gloss, audio.
class SentenceView extends StatelessWidget {
  const SentenceView({super.key, required this.sentence});
  final Sentence sentence;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sentence')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(sentence.target, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Brand.indigo)),
          const SizedBox(height: 8),
          Text('Meaning: ${sentence.gloss}', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          AudioButtons(text: sentence.target),
        ],
      ),
    );
  }
}
