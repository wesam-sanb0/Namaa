import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

import 'database/seed_data.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SeedData.ensureLoaded();
  runApp(const NamaaApp());
}

class NamaaApp extends StatelessWidget {
  const NamaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Namaa',
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}