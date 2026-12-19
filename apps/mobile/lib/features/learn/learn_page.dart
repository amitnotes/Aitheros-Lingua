import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/text_normalise.dart';
import '../../data/content_pack.dart';
import '../../theme.dart';
import '../../widgets/audio_buttons.dart';
import '../../widgets/common.dart';
import 'grammar_detail_page.dart';
import 'listening_view.dart';
import 'sentence_view.dart';
import 'word_detail_page.dart';

/// Learn (design S03): a module dropdown, a single lesson card with reference audio,
/// an example sentence and a "Learn next word" action. Search and lists sit below it.
enum LearnModule { vocabulary, sentences, grammar, listening }

extension on LearnModule {
  String get label => switch (this) {
        LearnModule.vocabulary => 'Vocabulary',
        LearnModule.sentences => 'Sentences',
        LearnModule.grammar => 'Grammar',
        LearnModule.listening => 'Listening',
      };
}

class LearnPage extends StatefulWidget {
  const LearnPage({super.key});

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  LearnModule _module = LearnModule.vocabulary;
  String _query = '';
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pack = AppScope.of(context).pack;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Learn French', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Brand.indigo)),
          const SizedBox(height: 12),
          DropdownButtonFormField<LearnModule>(
            key: const ValueKey('module'),
            value: _module,
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            items: [for (final m in LearnModule.values) DropdownMenuItem(value: m, child: Text(m.label))],
            onChanged: (m) => setState(() {
              if (m != null) _module = m;
            }),
          ),
          const SizedBox(height: 16),
          switch (_module) {
            LearnModule.vocabulary => _vocabulary(pack),
            LearnModule.sentences => _sentences(pack),
            LearnModule.grammar => _grammar(pack),
            LearnModule.listening => _ListeningTab(pack: pack),
          },
        ],
      ),
    );
  }

  Widget _vocabulary(ContentPack pack) {
    final lemma = pack.lemmas[_index % pack.lemmas.length];
    final linked = pack.sentences.where((s) => s.lemmaIds.contains(lemma.id));
    final example = linked.isEmpty ? pack.sentences.first : linked.first;
    final key = searchKey(_query);
    final matches = key.isEmpty
        ? const <Lemma>[]
        : pack.lemmas.where((l) => searchKey('${l.lemma} ${l.gloss} ${l.topic}').contains(key)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Chip(label: Text('${lemma.level} · ${lemma.topic}'), visualDensity: VisualDensity.compact),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Save word',
                    icon: const Icon(Icons.bookmark_border, color: Brand.indigo),
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Saving words is available in the Wordbook.')),
                    ),
                  ),
                ]),
                Text('${lemma.article == null ? '' : '${lemma.article} '}${lemma.lemma}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Brand.indigo)),
                const SizedBox(height: 4),
                Text(lemma.ipa, style: const TextStyle(color: Brand.charcoal)),
                const SizedBox(height: 8),
                Text(lemma.gloss, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Brand.lavender, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Reference pronunciation', style: TextStyle(fontWeight: FontWeight.w600)),
                      AudioButtons(text: lemma.lemma),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Example sentence', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(example.target, style: const TextStyle(color: Brand.indigo, fontWeight: FontWeight.w500)),
                Text(example.gloss, style: const TextStyle(color: Brand.charcoal)),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pronunciation practice arrives in M4. No score is produced here.')),
                  ),
                  child: const Text('Practise pronunciation'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Brand.indigo, foregroundColor: Brand.white),
          onPressed: () => setState(() => _index++),
          child: const Text('Learn next word'),
        ),
        const SizedBox(height: 24),
        TextField(
          decoration: const InputDecoration(
            labelText: 'Search words, sentences, grammar',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 8),
        if (key.isNotEmpty)
          if (matches.isEmpty)
            const EmptyState(message: 'No words match this search.')
          else
            for (final l in matches)
              _tile(
                title: '${l.article == null ? '' : '${l.article} '}${l.lemma}',
                subtitle: '${l.gloss} · ${l.ipa} · ${l.level}',
                onTap: () => _open(WordDetailPage(itemId: l.id)),
              ),
      ],
    );
  }

  Widget _sentences(ContentPack pack) {
    final key = searchKey(_query);
    final items = pack.sentences.where((s) => key.isEmpty || searchKey('${s.target} ${s.gloss}').contains(key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _search(),
        for (final s in items)
          _tile(title: s.target, subtitle: '${s.gloss} · ${s.level}', onTap: () => _open(SentenceView(sentence: s))),
        if (items.isEmpty) const EmptyState(message: 'No sentences match this search.'),
      ],
    );
  }

  Widget _grammar(ContentPack pack) {
    final key = searchKey(_query);
    final items = pack.grammar.where((g) => key.isEmpty || searchKey('${g.title} ${g.explanation}').contains(key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _search(),
        for (final g in items)
          _tile(title: g.title, subtitle: g.level, onTap: () => _open(GrammarDetailPage(rule: g))),
        if (items.isEmpty) const EmptyState(message: 'No grammar lessons match this search.'),
      ],
    );
  }

  Widget _search() => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          decoration: const InputDecoration(
            labelText: 'Search',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      );

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  Widget _tile({required String title, required String subtitle, required VoidCallback onTap}) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _ListeningTab extends StatelessWidget {
  const _ListeningTab({required this.pack});
  final ContentPack pack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final item in pack.listening) ListeningView(item: item, pack: pack),
      ],
    );
  }
}
