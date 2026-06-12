import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class NavigationDemoSettingsPage extends StatelessWidget {
  const NavigationDemoSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuracoes da atividade')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Configuracoes',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Esta tela e aberta pelo Drawer usando Navigator.pushNamed. '
                  'Ela existe para demonstrar uma rota complementar fora das abas principais.',
                ),
                const SizedBox(height: 12),
                const Text('Itens simulados:'),
                const SizedBox(height: 6),
                const Text('- Notificacoes: habilitadas'),
                const Text('- Atualizacao automatica: ligada'),
                const Text('- Tema do demo: padrao'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
