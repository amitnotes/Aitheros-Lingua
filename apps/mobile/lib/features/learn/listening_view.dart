import 'package:flutter/material.dart';

import '../../data/content_pack.dart';
import '../../theme.dart';
import '../../widgets/audio_buttons.dart';

/// S07 Listening (FR-20): play a clip, pick an answer, then reveal the transcript.
class ListeningView extends StatefulWidget {
  const ListeningView({super.key, required this.item, required this.pack});
  final ListeningItem item;
  final ContentPack pack;

  @override
  State<ListeningView> createState() => _ListeningViewState();
}

class _ListeningViewState extends State<ListeningView> {
  String? _choice;
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final transcript = widget.pack.sentenceById(widget.item.transcriptSentenceId)!;
    final answered = _choice != null;
    final correct = _choice == widget.item.correctChoiceId;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.item.prompt, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            AudioButtons(text: transcript.target),
            const SizedBox(height: 8),
            for (final c in widget.item.choices)
              RadioListTile<String>(
                value: c.id,
                groupValue: _choice,
                title: Text(c.text),
                onChanged: answered ? null : (v) => setState(() => _choice = v),
              ),
            if (answered)
              Text(
                correct ? 'Correct. ${widget.item.explanation}' : 'Not quite. ${widget.item.explanation}',
                style: TextStyle(color: correct ? Brand.indigo : Brand.charcoal),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _revealed = !_revealed),
              child: Text(_revealed ? 'Hide transcript' : 'Reveal transcript'),
            ),
            if (_revealed) Text(transcript.target),
          ],
        ),
      ),
    );
  }
}
