import 'package:flutter/material.dart';

import '../app.dart';
import '../core/audio.dart';

/// FR-11: normal and slow playback with an honest fallback. Labelled as device voice.
class AudioButtons extends StatefulWidget {
  const AudioButtons({super.key, required this.text});
  final String text;

  @override
  State<AudioButtons> createState() => _AudioButtonsState();
}

class _AudioButtonsState extends State<AudioButtons> {
  String? _status;

  Future<void> _play({required bool slow}) async {
    final audio = AppScope.of(context).audio;
    setState(() => _status = slow ? 'Playing slowly…' : 'Playing…');
    final result = await audio.speak(widget.text, slow: slow);
    if (!mounted) return;
    setState(() => _status = result == PlaybackResult.played
        ? 'Device voice, not validated reference audio.'
        : 'Audio is unavailable on this device. Read the text instead.');
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => _play(slow: false),
          icon: const Icon(Icons.volume_up),
          label: const Text('Normal'),
        ),
        OutlinedButton.icon(
          onPressed: () => _play(slow: true),
          icon: const Icon(Icons.slow_motion_video),
          label: const Text('Slow'),
        ),
        if (_status != null) Text(_status!, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
