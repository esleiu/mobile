import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/core/navigation/rotas_nomeadas_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class LocalStateBeforePage extends StatefulWidget {
  const LocalStateBeforePage({super.key});

  @override
  State<LocalStateBeforePage> createState() => _LocalStateBeforePageState();
}

class _LocalStateBeforePageState extends State<LocalStateBeforePage> {
  final List<String> _jogadores = <String>['Ana', 'Bruno', 'Carla', 'Diego'];
  final Set<String> _marcados = <String>{};

  int _rodadasPreparadas = 0;
  bool _modoRankeado = false;

  String get _resumo =>
      '$_rodadasPreparadas rodada(s) pronta(s), '
      '${_marcados.length} suspeito(s) marcado(s) e '
      'modo ${_modoRankeado ? 'rankeado' : 'casual'}.';

  void _prepararRodada() {
    setState(() {
      _rodadasPreparadas++;
    });
  }

  void _desfazerRodada() {
    if (_rodadasPreparadas == 0) return;
    setState(() {
      _rodadasPreparadas--;
    });
  }

  void _alternarModo() {
    setState(() {
      _modoRankeado = !_modoRankeado;
    });
  }

  void _alternarMarcacao(String nome) {
    setState(() {
      if (_marcados.contains(nome)) {
        _marcados.remove(nome);
      } else {
        _marcados.add(nome);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Antes com setState'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                'Marcados: ${_marcados.length}',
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
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Versao local com setState',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(_resumo),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _InfoChip(
                          label: 'Rodadas',
                          value: '$_rodadasPreparadas',
                        ),
                        _InfoChip(
                          label: 'Modo',
                          value: _modoRankeado ? 'Rankeado' : 'Casual',
                        ),
                        _InfoChip(
                          label: 'Suspeitos',
                          value: '${_marcados.length}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _prepararRodada,
                      child: const Text('Preparar rodada'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _desfazerRodada,
                      child: const Text('Desfazer'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _alternarModo,
                child: const Text('Alternar modo local'),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: _jogadores.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final nome = _jogadores[index];
                    final marcado = _marcados.contains(nome);
                    return AppCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(nome),
                        subtitle: Text(
                          marcado
                              ? 'Marcado localmente como suspeito'
                              : 'Toque para marcar localmente',
                        ),
                        trailing: Icon(
                          marcado ? Icons.check_circle : Icons.circle_outlined,
                          color: marcado ? Colors.green : Colors.black54,
                        ),
                        onTap: () => _alternarMarcacao(nome),
                      ),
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
                      'Comparacao com a atividade',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _modoRankeado
                          ? 'Aqui tudo depende do setState desta tela.'
                          : 'O estado esta preso nesta tela e nao e compartilhado.',
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.globalStateDemo),
                      child: const Text('Abrir versao com Provider'),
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
