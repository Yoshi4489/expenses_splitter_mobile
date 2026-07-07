import 'package:expenses_splitter/core/routers/app_router.dart';
import 'package:expenses_splitter/core/themes/app_themes.dart';
import 'package:flutter/material.dart';
import 'features/dashboard/screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      theme: AppThemes.lightTheme,
      darkTheme: AppThemes.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
