import 'package:flutter/material.dart';

import '../../app.dart';
import '../../data/content_pack.dart';
import '../../core/text_normalise.dart';
import '../../theme.dart';
import '../learn/word_detail_page.dart';

/// S15 Wordbook (FR-08): saved items, search, remove. Removal keeps learning history.
class WordbookPage extends StatefulWidget {
  const WordbookPage({super.key});

  @override
  State<WordbookPage> createState() => _WordbookPageState();
}

class _WordbookPageState extends State<WordbookPage> {
  String _query = '';
  final Set<String> _removedHere = {};

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final key = searchKey(_query);
    return Scaffold(
      appBar: AppBar(title: const Text('Wordbook')),
      body: FutureBuilder<Set<String>>(
        future: s.store.savedIds(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final saved = snap.data!.where((id) => !_removedHere.contains(id)).toList();
          final lemmas = [
            for (final id in saved) s.pack.lemmaById(id),
          ].whereType<Lemma>().where((l) => key.isEmpty || searchKey('${l.lemma} ${l.gloss}').contains(key)).toList();
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Search saved words', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 8),
              if (lemmas.isEmpty)
                const Padding(padding: EdgeInsets.all(24), child: Text('No saved words yet. Save words from Learn.', textAlign: TextAlign.center)),
              for (final l in lemmas)
                Card(
                  child: ListTile(
                    title: Text(lemmaDisplay(l)),
                    subtitle: Text(l.gloss),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WordDetailPage(itemId: l.id))),
                    trailing: IconButton(
                      tooltip: 'Remove from wordbook',
                      icon: const Icon(Icons.delete_outline, color: Brand.indigo),
                      onPressed: () async {
                        await s.setSaved(l.id, false);
                        setState(() => _removedHere.add(l.id));
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
