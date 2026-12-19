import 'package:flutter/material.dart';

import '../../app.dart';
import '../../theme.dart';
import '../../widgets/audio_buttons.dart';
import '../../widgets/common.dart';

/// Speak hub (design S10, S11, S12). Nothing here records audio, scores pronunciation
/// or calls an AI provider. The recorder and feedback are previews labelled as such.
class SpeakPage extends StatefulWidget {
  const SpeakPage({super.key});

  @override
  State<SpeakPage> createState() => _SpeakPageState();
}

class _SpeakPageState extends State<SpeakPage> {
  bool _previewOpen = false;

  @override
  Widget build(BuildContext context) {
    final pack = AppScope.of(context).pack;
    final target = pack.lemmas.first;
    final theme = Theme.of(context);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Speak French', style: theme.textTheme.headlineSmall?.copyWith(color: Brand.indigo)),
          const SizedBox(height: 4),
          const Text('Pronunciation practice', style: TextStyle(color: Brand.charcoal)),
          const SizedBox(height: 12),

          // Target card: text, IPA and device-voice listening.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(child: Text('Target', style: TextStyle(fontWeight: FontWeight.w600))),
                    const StatusChip('Not live in M1'),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    '${target.article == null ? '' : '${target.article} '}${target.lemma}',
                    style: theme.textTheme.headlineMedium?.copyWith(color: Brand.indigo),
                  ),
                  const SizedBox(height: 4),
                  Text(target.ipa, style: const TextStyle(color: Brand.charcoal)),
                  const SizedBox(height: 4),
                  Text(target.gloss, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  AudioButtons(text: target.lemma),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Recorder preview: visible controls, no microphone access.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Semantics(
                    button: true,
                    enabled: false,
                    label: 'Record. Not available in this build.',
                    child: FloatingActionButton.large(
                      heroTag: 'speak-record',
                      backgroundColor: Brand.grey,
                      foregroundColor: Brand.charcoal,
                      onPressed: null,
                      child: const Icon(Icons.mic_none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Recording interface preview. Nothing is recorded or sent.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Brand.charcoal),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          FilledButton(
            onPressed: () => setState(() => _previewOpen = !_previewOpen),
            child: Text(_previewOpen ? 'Hide sample feedback' : 'Preview assessment'),
          ),
          if (_previewOpen) ...[
            const SizedBox(height: 12),
            _SampleFeedback(target: target.lemma),
          ],

          const SizedBox(height: 24),
          Text('Coming with Speak', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          const _Item(
            title: 'Sound lab',
            status: 'Not in M1',
            body: 'Sound drills are planned for M4 with educator-reviewed content.',
          ),
          const _Item(
            title: 'Conversation coach',
            status: 'Simulated',
            body: 'The coach is not connected to any AI provider. No replies are generated here.',
          ),
        ],
      ),
    );
  }
}

/// Sample feedback layout. Illustrative only: no score, no progress update.
class _SampleFeedback extends StatelessWidget {
  const _SampleFeedback({required this.target});
  final String target;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(child: Text('Sample feedback', style: TextStyle(fontWeight: FontWeight.w600))),
              const StatusChip('Sample'),
            ]),
            const SizedBox(height: 8),
            Text('Target: $target', style: const TextStyle(color: Brand.indigo)),
            const SizedBox(height: 8),
            const Text(
              'Illustrative feedback only. No speech recording or scoring has occurred. '
              'Sample results are excluded from your progress.',
              style: TextStyle(color: Brand.charcoal),
            ),
          ],
        ),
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
