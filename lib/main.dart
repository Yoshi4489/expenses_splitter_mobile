import 'package:expenses_splitter/core/routers/app_router.dart';
import 'package:expenses_splitter/core/themes/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
      url: 'https://jlocjqzqfpbwjxmockym.supabase.co',
      publishableKey: 'sb_publishable_qoeZVAn2XBlxJofg2O0JNg_MMk2ZyI0',
  );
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
