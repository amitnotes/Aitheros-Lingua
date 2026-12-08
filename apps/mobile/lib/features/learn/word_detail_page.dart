import 'package:flutter/material.dart';

import '../../app.dart';
import '../../data/content_pack.dart';
import '../../theme.dart';
import '../../widgets/audio_buttons.dart';

/// S04 Word detail (FR-05): lemma, article, IPA, gloss, examples, audio and save.
class WordDetailPage extends StatefulWidget {
  const WordDetailPage({super.key, required this.itemId});
  final String itemId;

  @override
  State<WordDetailPage> createState() => _WordDetailPageState();
}

class _WordDetailPageState extends State<WordDetailPage> {
  bool? _saved;
  bool _learned = false;

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context);
    final lemma = service.pack.lemmaById(widget.itemId)!;
    final examples = service.pack.sentences.where((s) => s.lemmaIds.contains(lemma.id)).toList();
    final shownSaved = _saved;

    return Scaffold(
      appBar: AppBar(title: Text(lemma.lemma)),
      body: FutureBuilder<Set<String>>(
        future: service.store.savedIds(),
        builder: (context, snap) {
          final saved = shownSaved ?? (snap.data?.contains(lemma.id) ?? false);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${lemma.article == null ? '' : '${lemma.article} '}${lemma.lemma}',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Brand.indigo),
              ),
              const SizedBox(height: 4),
              Text('${lemma.pos}${lemma.gender == null ? '' : ' · ${lemma.gender == 'm' ? 'masculine' : 'feminine'}'} · ${lemma.level}'),
              Text(lemma.ipa, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              Text('Meaning: ${lemma.gloss}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              AudioButtons(text: lemma.lemma),
              const SizedBox(height: 16),
              if (examples.isNotEmpty) ...[
                Text('Examples', style: Theme.of(context).textTheme.titleMedium),
                for (final s in examples)
                  Card(
                    child: ListTile(title: Text(s.target), subtitle: Text(s.gloss)),
                  ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await service.setSaved(lemma.id, !saved);
                      setState(() => _saved = !saved);
                    },
                    icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                    label: Text(saved ? 'Saved to wordbook' : 'Save to wordbook'),
                  ),
                  FilledButton(
                    onPressed: _learned
                        ? null
                        : () async {
                            await service.learn(lemma.id);
                            setState(() => _learned = true);
                          },
                    child: Text(_learned ? 'Introduced' : 'Mark as learned'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Shared helper so the word view can show a lemma without extra navigation.
String lemmaDisplay(Lemma l) => '${l.article == null ? '' : '${l.article} '}${l.lemma}';
