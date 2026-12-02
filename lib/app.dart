import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/crash_log.dart';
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
        darkTheme: AppTheme.build(Brightness.dark, s.dynamicColor ? darkDyn : null, amoled: s.amoled),
        themeMode: s.darkMode ? ThemeMode.dark : ThemeMode.light,
        locale: Locale(s.language), // смена языка без перезапуска
        supportedLocales: const [Locale('ru'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const _CrashGate(child: HomeShell()),
      ),
    );
  }
}

/// Если прошлый запуск закончился вылетом — показываем журнал.
class _CrashGate extends StatefulWidget {
  const _CrashGate({required this.child});
  final Widget child;

  @override
  State<_CrashGate> createState() => _CrashGateState();
}

class _CrashGateState extends State<_CrashGate> {
  @override
  void initState() {
    super.initState();
    if (CrashLog.previousCrashed && CrashLog.read().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  Future<void> _show() async {
    if (!mounted) return;
    final ru = Localizations.localeOf(context).languageCode == 'ru';
    final text = CrashLog.read();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ru ? 'Прошлый запуск завершился ошибкой' : 'Last session ended with an error'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(text.length > 6000 ? text.substring(0, 6000) : text,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              CrashLog.clear();
              Navigator.pop(ctx);
            },
            child: Text(ru ? 'Очистить и закрыть' : 'Clear & close'),
          ),
          FilledButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ru ? 'Скопировано' : 'Copied')));
            },
            child: Text(ru ? 'Копировать' : 'Copy'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
