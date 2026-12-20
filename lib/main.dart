// Project: Polverine Companion
// (c) 2020 by the authors, see AUTHORS file in toplevel directory.
// Licensed under the MIT license, see LICENSE file in toplevel directory.

import 'package:material_ui/material_ui.dart';

import 'companion/companion_screen.dart';

void main() {
  runApp(MyApp());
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
