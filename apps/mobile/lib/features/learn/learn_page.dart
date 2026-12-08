import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/text_normalise.dart';
import '../../data/content_pack.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'grammar_detail_page.dart';
import 'listening_view.dart';
import 'sentence_view.dart';
import 'word_detail_page.dart';

/// S03 Learn: search plus Vocabulary, Sentences, Grammar and Listening tabs (FR-04, FR-19, FR-20).
class LearnPage extends StatefulWidget {
  const LearnPage({super.key});

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 4, vsync: this);
  String _query = '';

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context);
    final pack = service.pack;
    final key = searchKey(_query);
    bool matches(List<String> fields) => key.isEmpty || fields.any((f) => searchKey(f).contains(key));

    final lemmas = pack.lemmas.where((l) => matches([l.lemma, l.gloss, l.topic, l.level])).toList();
    final sentences = pack.sentences.where((s) => matches([s.target, s.gloss, s.level])).toList();
    final grammar = pack.grammar.where((g) => matches([g.title, g.explanation, g.level])).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          labelColor: Brand.indigo,
          tabs: const [
            Tab(text: 'Vocabulary'),
            Tab(text: 'Sentences'),
            Tab(text: 'Grammar'),
            Tab(text: 'Listening'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search words, sentences, grammar',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _list(lemmas.isEmpty, 'No words match this search.', [
                  for (final l in lemmas)
                    _tile(
                      title: '${l.article == null ? '' : '${l.article} '}${l.lemma}',
                      subtitle: '${l.gloss} · ${l.ipa} · ${l.level}',
                      onTap: () => _open(WordDetailPage(itemId: l.id)),
                    ),
                ]),
                _list(sentences.isEmpty, 'No sentences match this search.', [
                  for (final s in sentences)
                    _tile(
                      title: s.target,
                      subtitle: '${s.gloss} · ${s.level}',
                      onTap: () => _open(SentenceView(sentence: s)),
                    ),
                ]),
                _list(grammar.isEmpty, 'No grammar lessons match this search.', [
                  for (final g in grammar)
                    _tile(
                      title: g.title,
                      subtitle: g.level,
                      onTap: () => _open(GrammarDetailPage(rule: g)),
                    ),
                ]),
                _ListeningTab(pack: pack),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  Widget _list(bool empty, String emptyText, List<Widget> children) {
    if (empty) return EmptyState(message: emptyText);
    return ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: children);
  }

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
