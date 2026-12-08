import 'package:flutter/material.dart';

import '../../app.dart';
import '../../app_service.dart';
import '../../core/mastery.dart';
import '../../theme.dart';

/// S16 Mastery (FR-09): introduced, due and mastered, with the report definitions shown.
class MasteryPage extends StatelessWidget {
  const MasteryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mastery')),
      body: FutureBuilder<_Data>(
        future: _load(s),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _stat(context, 'Introduced', d.summary.introduced),
              _stat(context, 'Due now', d.summary.due),
              _stat(context, 'Mastered', d.summary.mastered),
              _stat(context, 'Review events logged', d.events),
              const SizedBox(height: 16),
              Text(
                'Introduced: first completed exposure. Due: introduced and scheduled at or before now. '
                'Mastered: at least 3 Good or Easy reviews, latest rating Good or Easy, and an interval of at least 14 days. '
                'Mastered is a report definition, not a measure of fluency.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(BuildContext context, String label, int value) => Card(
        child: ListTile(
          title: Text(label),
          trailing: Text('$value', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Brand.indigo)),
        ),
      );

  Future<_Data> _load(AppService s) async {
    final progress = await s.store.progressForAll();
    final events = await s.store.reviewEventCount();
    return _Data(summary: summarise(progress.values, s.now()), events: events);
  }
}

class _Data {
  _Data({required this.summary, required this.events});
  final MasterySummary summary;
  final int events;
}
