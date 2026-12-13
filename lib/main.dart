import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'core/theme.dart';
import 'pages/home_shell.dart';
import 'pages/login_page.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // No desktop (Linux, Windows, macOS) o SQLite roda via FFI.
  if (!kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await initializeDateFormatting('pt_BR');
  final prefs = await SharedPreferences.getInstance();

  final auth = AuthProvider(prefs);
  await auth.restoreSession(); // continua logado ao reabrir o app
  final settings = SettingsProvider(prefs);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: settings),
      ],
      child: const TodoApp(),
    ),
  );
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();

    return MaterialApp(
      title: 'TodoApp Tarefas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // A tela muda sozinha conforme o login: sem rotas manuais para sincronizar.
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: auth.isAuthenticated
            ? HomeShell(key: ValueKey('home-${auth.userId}'))
            : const LoginPage(key: ValueKey('login')),
      ),
    );
  }
}
