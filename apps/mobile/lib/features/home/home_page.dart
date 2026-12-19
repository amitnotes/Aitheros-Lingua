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
        final theme = Theme.of(context);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('Bonjour', style: theme.textTheme.headlineMedium?.copyWith(color: Brand.indigo)),
            const SizedBox(height: 4),
            const Text('Here is what is due and what to learn next.', style: TextStyle(color: Brand.charcoal)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Brand.lavender, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Due today: ${d.mastery.due}', style: theme.textTheme.titleLarge?.copyWith(color: Brand.indigo)),
                  const SizedBox(height: 4),
                  Text('Introduced: ${d.mastery.introduced} · Mastered: ${d.mastery.mastered}'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PracticePage())),
                    child: const Text('Start review'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: Text('Today: ${d.completedToday} completed'),
                subtitle: Text('Streak: ${d.streak} day(s). Counts completed activities, not app opens.'),
              ),
            ),
            const SizedBox(height: 16),
            Text('Word of the day', style: theme.textTheme.titleMedium),
            Card(
              child: ListTile(
                title: Text('${lemma.article == null ? '' : '${lemma.article} '}${lemma.lemma}',
                    style: theme.textTheme.titleMedium?.copyWith(color: Brand.indigo)),
                subtitle: Text('${lemma.gloss} · ${lemma.ipa}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => WordDetailPage(itemId: lemma.id)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WordbookPage())),
                    child: const Text('Wordbook'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MasteryPage())),
                    child: const Text('Mastery'),
                  ),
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
