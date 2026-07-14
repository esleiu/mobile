import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/core/constants/ativos_pixel.dart';
import 'package:quem_e_o_impostor/core/models/partida.dart';
import 'package:quem_e_o_impostor/core/repositories/repositorio_partidas.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/etiqueta_arcade.dart';
import 'package:quem_e_o_impostor/shared/widgets/icone_ativo_pixel.dart';

class HistoricoPage extends StatefulWidget {
  const HistoricoPage({super.key});

  @override
  State<HistoricoPage> createState() => _HistoricoPageState();
}

class _HistoricoPageState extends State<HistoricoPage> {
  final PartidaRepository _repository = PartidaRepository();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<Partida> _partidas = const [];
  bool _loading = true;
  bool _favoritesOnly = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final matches = await _repository.list(
        search: _searchController.text,
        favoritesOnly: _favoritesOnly,
      );
      if (!mounted) return;
      setState(() => _partidas = matches);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível consultar o banco SQLite.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), _loadHistory);
  }

  Future<void> _openForm([Partida? partida]) async {
    final result = await showDialog<Partida>(
      context: context,
      builder: (_) => _PartidaFormDialog(partida: partida),
    );
    if (result == null) return;

    try {
      if (result.id == null) {
        await _repository.insert(result);
        _showMessage('Partida inserida no SQLite.');
      } else {
        await _repository.update(result);
        _showMessage('Partida atualizada no SQLite.');
      }
      await _loadHistory();
    } catch (_) {
      _showMessage('Não foi possível salvar o registro.');
    }
  }

  Future<void> _toggleFavorite(Partida partida) async {
    try {
      await _repository.update(partida.copyWith(favorito: !partida.favorito));
      await _loadHistory();
    } catch (_) {
      _showMessage('Não foi possível atualizar o favorito.');
    }
  }

  Future<void> _deleteMatch(Partida partida) async {
    final id = partida.id;
    if (id == null) return;
    final confirmed = await _confirm(
      title: 'Excluir partida',
      message: 'Deseja excluir permanentemente o registro #$id?',
      confirmLabel: 'Excluir',
    );
    if (!confirmed) return;

    await _repository.delete(id);
    _showMessage('Partida excluída do SQLite.');
    await _loadHistory();
  }

  Future<void> _clearHistory() async {
    final confirmed = await _confirm(
      title: 'Limpar histórico',
      message: 'Deseja excluir todas as partidas armazenadas no SQLite?',
      confirmLabel: 'Limpar tudo',
    );
    if (!confirmed) return;

    await _repository.deleteAll();
    _showMessage('Histórico SQLite removido.');
    await _loadHistory();
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico SQLite')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 10),
                  _buildSearch(),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Inserir partida',
        onPressed: _openForm,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelAssetIcon(assetPath: PixelAssets.history, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_partidas.length} registro(s) encontrado(s)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Text(
                      'Dados permanentes em SQLite',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (_partidas.isNotEmpty)
                IconButton(
                  tooltip: 'Limpar histórico',
                  onPressed: _clearHistory,
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _openForm,
            icon: const Icon(Icons.add),
            label: const Text('Inserir registro'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return AppCard(
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _loadHistory(),
            decoration: InputDecoration(
              labelText: 'Busca SQL local',
              hintText: 'Categoria, palavra, jogador, impostor...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      onPressed: () {
                        _searchController.clear();
                        _loadHistory();
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mostrar somente favoritos'),
            value: _favoritesOnly,
            onChanged: (value) {
              setState(() => _favoritesOnly = value ?? false);
              _loadHistory();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _StatusCard(
        icon: Icons.error_outline,
        message: _error!,
        actionLabel: 'Tentar novamente',
        onAction: _loadHistory,
      );
    }
    if (_partidas.isEmpty) {
      return _StatusCard(
        icon: Icons.storage_outlined,
        message: _searchController.text.isEmpty && !_favoritesOnly
            ? 'Nenhuma partida armazenada. Insira uma ou finalize um jogo.'
            : 'Nenhum registro corresponde ao filtro SQL.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _partidas.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, index) => _buildMatchCard(_partidas[index]),
      ),
    );
  }

  Widget _buildMatchCard(Partida partida) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${partida.id} - ${_formatDate(partida.data)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: partida.favorito
                    ? 'Remover dos favoritos'
                    : 'Marcar como favorita',
                onPressed: () => _toggleFavorite(partida),
                icon: Icon(
                  partida.favorito ? Icons.star : Icons.star_border,
                  color: partida.favorito
                      ? Colors.amber.shade800
                      : Colors.black,
                ),
              ),
              IconButton(
                tooltip: 'Editar',
                onPressed: () => _openForm(partida),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Excluir',
                onPressed: () => _deleteMatch(partida),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ArcadeChip(
                pixelAsset: PixelAssets.category,
                text: partida.categoria,
              ),
              ArcadeChip(pixelAsset: PixelAssets.eye, text: partida.palavra),
              ArcadeChip(pixelAsset: PixelAssets.alert, text: partida.impostor),
            ],
          ),
          const SizedBox(height: 8),
          Text('Jogadores: ${partida.jogadores.join(', ')}'),
          if (partida.observacao.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Observação: ${partida.observacao}'),
          ],
        ],
      ),
    );
  }
}

class _PartidaFormDialog extends StatefulWidget {
  final Partida? partida;

  const _PartidaFormDialog({this.partida});

  @override
  State<_PartidaFormDialog> createState() => _PartidaFormDialogState();
}

class _PartidaFormDialogState extends State<_PartidaFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _playersController;
  late final TextEditingController _categoryController;
  late final TextEditingController _wordController;
  late final TextEditingController _impostorController;
  late final TextEditingController _noteController;
  late bool _favorite;

  @override
  void initState() {
    super.initState();
    final match = widget.partida;
    _playersController = TextEditingController(
      text: match?.jogadores.join(', ') ?? '',
    );
    _categoryController = TextEditingController(text: match?.categoria ?? '');
    _wordController = TextEditingController(text: match?.palavra ?? '');
    _impostorController = TextEditingController(text: match?.impostor ?? '');
    _noteController = TextEditingController(text: match?.observacao ?? '');
    _favorite = match?.favorito ?? false;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final players = _playersController.text
        .split(',')
        .map((player) => player.trim())
        .where((player) => player.isNotEmpty)
        .toList();
    final original = widget.partida;

    Navigator.of(context).pop(
      Partida(
        id: original?.id,
        jogadores: players,
        categoria: _categoryController.text.trim(),
        palavra: _wordController.text.trim(),
        impostor: _impostorController.text.trim(),
        data: original?.data ?? DateTime.now(),
        observacao: _noteController.text.trim(),
        favorito: _favorite,
      ),
    );
  }

  String? _required(String? value) {
    return (value?.trim().isEmpty ?? true) ? 'Campo obrigatório.' : null;
  }

  @override
  void dispose() {
    _playersController.dispose();
    _categoryController.dispose();
    _wordController.dispose();
    _impostorController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.partida == null ? 'Inserir partida' : 'Editar partida',
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _playersController,
                  decoration: const InputDecoration(
                    labelText: 'Jogadores separados por vírgula',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  validator: _required,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _wordController,
                  decoration: const InputDecoration(labelText: 'Palavra'),
                  validator: _required,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _impostorController,
                  decoration: const InputDecoration(labelText: 'Impostor'),
                  validator: _required,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Observação'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Favorita'),
                  value: _favorite,
                  onChanged: (value) {
                    setState(() => _favorite = value ?? false);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save),
          label: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StatusCard({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: AppCard(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 44),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 10),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
