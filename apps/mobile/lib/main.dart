import 'package:flutter/widgets.dart';

import 'app.dart';
import 'app_service.dart';
import 'core/audio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final service = await AppService.open(
    audio: DeviceFrenchAudio(),
    timezone: DateTime.now().timeZoneName,
  );
  runApp(AitherosLinguaApp(service: service));
}
