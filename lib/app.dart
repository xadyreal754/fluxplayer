import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'state/settings_controller.dart';
import 'ui/screens/home_shell.dart';
import 'ui/theme.dart';

class FluxApp extends StatelessWidget {
  const FluxApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    return DynamicColorBuilder(
      builder: (lightDyn, darkDyn) => MaterialApp(
        title: 'FluxPlayer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(Brightness.light, s.dynamicColor ? lightDyn : null),
        darkTheme: AppTheme.build(Brightness.dark, s.dynamicColor ? darkDyn : null),
        themeMode: s.darkMode ? ThemeMode.dark : ThemeMode.light,
        locale: Locale(s.language), // смена языка без перезапуска
        supportedLocales: const [Locale('ru'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const HomeShell(),
      ),
    );
  }
}
