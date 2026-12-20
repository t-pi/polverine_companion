// Project: Polverine Companion
// (c) 2020 by the authors, see AUTHORS file in toplevel directory.
// Licensed under the MIT license, see LICENSE file in toplevel directory.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

import 'background/polverine_background.dart';
import 'companion/companion_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeBackgroundService();
  runApp(MyApp());
}

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onBackgroundStart,
      isForegroundMode: true,
      autoStart: false,
      autoStartOnBoot: false,
      notificationChannelId: 'polverine_collection',
      initialNotificationTitle: 'Polverine collection',
      initialNotificationContent: 'Starting sensor collection',
      foregroundServiceNotificationId: 7451,
    ),
    iosConfiguration: IosConfiguration(
      onForeground: onBackgroundStart,
      onBackground: onIosBackground,
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Polverine Companion',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      debugShowCheckedModeBanner: false,
      home: CompanionScreen(),
    );
  }
}
