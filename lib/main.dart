
import 'package:material_ui/material_ui.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const NamaaApp());
}

class NamaaApp extends StatelessWidget {
  const NamaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Namaa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: const Scaffold(
        body: Center(
          child: Text('Namaa'),
        ),
      ),
    );
  }
}
