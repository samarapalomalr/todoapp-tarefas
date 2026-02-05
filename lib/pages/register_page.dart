import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();

  Future<void> _doRegister() async {
    final user = _userController.text.trim();
    final pass = _passController.text;
    final confirm = _confirmController.text;

    // 🔎 Validações (igual Qt)
    if (user.isEmpty || pass.isEmpty || confirm.isEmpty) {
      _showMessage(
        'Campos obrigatórios',
        'Preencha todos os campos.',
      );
      return;
    }

    if (pass != confirm) {
      _showMessage(
        'Erro',
        'As senhas não coincidem.',
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.register(user, pass);

    if (success) {
      _showMessage(
        'Sucesso',
        'Usuário cadastrado! Agora faça login.',
        onClose: () => Navigator.pop(context),
      );
    } else {
      _showMessage(
        'Erro',
        'Este usuário já existe com esta senha.',
      );
    }
  }

  void _showMessage(
    String title,
    String message, {
    VoidCallback? onClose,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onClose?.call();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar conta'),
        backgroundColor: const Color(0xFF7B1E3C),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SizedBox(
          width: 350,
          child: Card(
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _userController,
                    decoration: const InputDecoration(
                      labelText: 'Usuário',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Senha',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirmar senha',
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _doRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7B1E3C),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 45),
                    ),
                    child: const Text('Cadastrar'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
