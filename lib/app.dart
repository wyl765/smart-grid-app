import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

class SmartGridQuestApp extends StatelessWidget {
  const SmartGridQuestApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: MaterialApp(
        title: '聪明格',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const HomeScreen(),
      ),
    );
  }
}
