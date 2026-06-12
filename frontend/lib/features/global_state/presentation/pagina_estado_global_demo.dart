import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quem_e_o_impostor/core/navigation/rotas_nomeadas_app.dart';
import 'package:quem_e_o_impostor/features/global_state/models/estado_global_demo_store.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class GlobalStateDemoPage extends StatelessWidget {
  const GlobalStateDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final totalMarcados = context.watch<GlobalStateDemoStore>().totalMarcados;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Atividade de Estado Global'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                'Marcados: $totalMarcados',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Consumer<GlobalStateDemoStore>(
                builder: (context, store, _) {
                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Provider + ChangeNotifier',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(store.resumo),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                              label: 'Rodadas',
                              value: '${store.rodadasPreparadas}',
                            ),
                            _InfoChip(
                              label: 'Modo',
                              value: store.modoRankeado ? 'Rankeado' : 'Casual',
                            ),
                            _InfoChip(
                              label: 'Suspeitos',
                              value: '${store.totalMarcados}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: context
                          .read<GlobalStateDemoStore>()
                          .prepararRodada,
                      child: const Text('Preparar rodada'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: context
                          .read<GlobalStateDemoStore>()
                          .desfazerRodada,
                      child: const Text('Desfazer'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: context.read<GlobalStateDemoStore>().alternarModo,
                child: const Text('Alternar modo global'),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Consumer<GlobalStateDemoStore>(
                  builder: (context, store, _) {
                    return ListView.separated(
                      itemCount: store.jogadores.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final nome = store.jogadores[index];
                        final marcado = store.jogadorMarcado(nome);
                        return AppCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(nome),
                            subtitle: Text(
                              marcado
                                  ? 'Marcado como suspeito'
                                  : 'Toque para marcar como suspeito',
                            ),
                            trailing: Icon(
                              marcado
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: marcado ? Colors.green : Colors.black54,
                            ),
                            onTap: () => context
                                .read<GlobalStateDemoStore>()
                                .alternarMarcacao(nome),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Segundo ponto de reacao',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.watch<GlobalStateDemoStore>().modoRankeado
                          ? 'O painel externo ja percebeu que o modo rankeado esta ativo.'
                          : 'O painel externo mostra o modo casual em tempo real.',
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.localStateBefore),
                      child: const Text('Abrir versao antes com setState'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.globalStateControl),
                      child: const Text('Abrir segunda tela reativa'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;

  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black54),
      ),
      child: Text('$label: $value'),
    );
  }
}
