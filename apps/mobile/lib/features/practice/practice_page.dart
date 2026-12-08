import 'package:flutter/material.dart';

import '../../app.dart';
import '../../app_service.dart';
import '../quiz/quiz_page.dart';
import 'review_session_page.dart';

/// Practice hub: due review and contextual quizzes (S08, S09).
class PracticePage extends StatelessWidget {
  const PracticePage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Practice')),
      body: FutureBuilder<_Counts>(
        future: _counts(service),
        builder: (context, snap) {
          final c = snap.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  title: const Text('Flashcard review'),
                  subtitle: Text(c == null
                      ? 'Loading…'
                      : 'Due: ${c.due} · New this session: ${c.newItems}. Rate each card Again, Hard, Good or Easy.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReviewSessionPage()),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text('Contextual quiz'),
                  subtitle: Text('${service.pack.exercises.length} demo questions. Answers are checked locally.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuizPage())),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<_Counts> _counts(AppService s) async {
    final due = await s.dueQueue();
    final fresh = await s.newItemQueue();
    return _Counts(due: due.length, newItems: fresh.length);
  }
}

class _Counts {
  _Counts({required this.due, required this.newItems});
  final int due;
  final int newItems;
}
