import 'package:flutter/material.dart';

import '../../app.dart';
import '../../app_service.dart';
import '../../core/mastery.dart';
import '../../theme.dart';
import '../learn/word_detail_page.dart';
import '../mastery/mastery_page.dart';
import '../practice/practice_page.dart';
import '../wordbook/wordbook_page.dart';

/// FR-03 / FR-09: due count, word of the day, and actual progress. No invented history.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context);
    return FutureBuilder<_HomeData>(
      future: _load(service),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final d = snap.data!;
        final lemma = service.pack.lemmaById(d.wordOfDayId)!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Bonjour', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Brand.indigo)),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: Text('Due today: ${d.mastery.due}'),
                subtitle: Text('Introduced: ${d.mastery.introduced} · Mastered: ${d.mastery.mastered}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PracticePage())),
              ),
            ),
            Card(
              child: ListTile(
                title: Text('Today: ${d.completedToday} completed'),
                subtitle: Text('Streak: ${d.streak} day(s). Counts completed activities, not app opens.'),
              ),
            ),
            const SizedBox(height: 8),
            Text('Word of the day', style: Theme.of(context).textTheme.titleMedium),
            Card(
              child: ListTile(
                title: Text('${lemma.article == null ? '' : '${lemma.article} '}${lemma.lemma}'),
                subtitle: Text('${lemma.gloss} · ${lemma.ipa}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => WordDetailPage(itemId: lemma.id)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WordbookPage())),
                  child: const Text('Wordbook'),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MasteryPage())),
                  child: const Text('Mastery'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<_HomeData> _load(AppService s) async {
    final mastery = await s.mastery();
    return _HomeData(
      mastery: mastery,
      completedToday: await s.completedToday(),
      streak: await s.streakDays(),
      wordOfDayId: wordOfDay(s.pack, s.now()),
    );
  }
}

class _HomeData {
  _HomeData({required this.mastery, required this.completedToday, required this.streak, required this.wordOfDayId});
  final MasterySummary mastery;
  final int completedToday;
  final int streak;
  final String wordOfDayId;
}
