import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';

/// Menu "⋮" do topo: tema e sair.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Mais opções',
      onSelected: (value) {
        if (value == 'theme') _chooseTheme(context);
        if (value == 'logout') _confirmLogout(context);
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'theme',
          child: ListTile(leading: Icon(Icons.palette_outlined), title: Text('Tema'), contentPadding: EdgeInsets.zero),
        ),
        PopupMenuItem(
          value: 'logout',
          child: ListTile(leading: Icon(Icons.logout_rounded), title: Text('Sair'), contentPadding: EdgeInsets.zero),
        ),
      ],
    );
  }

  Future<void> _chooseTheme(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    const options = [
      (ThemeMode.system, Icons.brightness_auto_outlined, 'Igual ao sistema'),
      (ThemeMode.light, Icons.light_mode_outlined, 'Claro'),
      (ThemeMode.dark, Icons.dark_mode_outlined, 'Escuro'),
    ];
    final chosen = await showDialog<ThemeMode>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Tema'),
        children: [
          for (final (mode, icon, label) in options)
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              trailing: settings.themeMode == mode ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(ctx, mode),
            ),
        ],
      ),
    );
    if (chosen != null) await settings.setThemeMode(chosen);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: Text('Você vai sair como ${auth.username}. Suas tarefas continuam salvas no aparelho.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (ok == true) await auth.logout();
  }
}
