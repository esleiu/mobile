import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quem_e_o_impostor/features/global_state/models/estado_global_demo_store.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class GlobalStateControlPage extends StatelessWidget {
  const GlobalStateControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<GlobalStateDemoStore>();
    final marcados = store.marcados.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Painel reativo compartilhado')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mesmo estado, outra tela',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(store.resumo),
                    const SizedBox(height: 8),
                    Text(
                      marcados.isEmpty
                          ? 'Nenhum jogador marcado.'
                          : 'Marcados agora: ${marcados.join(', ')}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: context.read<GlobalStateDemoStore>().alternarModo,
                child: const Text('Alternar modo daqui tambem'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: context.read<GlobalStateDemoStore>().prepararRodada,
                child: const Text('Somar rodada daqui tambem'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: context.read<GlobalStateDemoStore>().resetarDemo,
                child: const Text('Resetar estado global'),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: AppCard(
                  child: ListView(
                    children: const [
                      Text('Esta tela comprova que o estado nao e local.'),
                      SizedBox(height: 8),
                      Text(
                        'Qualquer mudanca feita aqui atualiza a tela anterior, '
                        'porque a fonte de verdade esta no ChangeNotifier.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
