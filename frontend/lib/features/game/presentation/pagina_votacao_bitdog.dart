import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quem_e_o_impostor/core/constants/ativos_pixel.dart';
import 'package:quem_e_o_impostor/core/navigation/rota_pagina_app.dart';
import 'package:quem_e_o_impostor/core/services/servico_ble_bitdog.dart';
import 'package:quem_e_o_impostor/core/services/servico_votacao_api.dart';
import 'package:quem_e_o_impostor/shared/widgets/botao_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

import 'pagina_resultado.dart';

class BitDogVotingPage extends StatefulWidget {
  final List<String> jogadores;
  final String categoria;
  final String palavraSecreta;
  final String impostor;

  const BitDogVotingPage({
    super.key,
    required this.jogadores,
    required this.categoria,
    required this.palavraSecreta,
    required this.impostor,
  });

  @override
  State<BitDogVotingPage> createState() => _BitDogVotingPageState();
}

class _BitDogVotingPageState extends State<BitDogVotingPage> {
  late final BitDogBleService _ble;
  final VotingApiService _api = const VotingApiService();
  final Map<int, int> _votesByCandidate = {};
  StreamSubscription<VotoBle>? _voteSubscription;
  StreamSubscription<int>? _nextSubscription;
  int _currentVoter = 0;
  bool _started = false;
  bool _waitingVote = false;
  bool _complete = false;
  bool _resultSent = false;
  bool _lastBleConnected = false;
  bool _restoringBoard = false;
  bool _savingApi = false;
  String? _localStatus;
  String? _apiStatus;

  @override
  void initState() {
    super.initState();
    _ble = context.read<BitDogBleService>();
    _lastBleConnected = _ble.connected;
    _ble.addListener(_refreshBleStatus);
    _voteSubscription = _ble.votos.listen(_onVote);
    _nextSubscription = _ble.proximos.listen(_onNextRequested);
  }

  void _refreshBleStatus() {
    final reconnected = !_lastBleConnected && _ble.connected;
    _lastBleConnected = _ble.connected;
    if (mounted) setState(() {});
    if (reconnected && _started && !_complete) {
      unawaited(_restoreCurrentVote());
    }
  }

  Future<void> _connect() async {
    setState(() => _localStatus = null);
    await _ble.connect();
  }

  Future<void> _startVoting() async {
    if (!_ble.connected) {
      setState(() => _localStatus = 'Conecte a BitDogLab primeiro.');
      return;
    }
    try {
      await _ble.configurePlayers(widget.jogadores);
      if (!mounted) return;
      setState(() {
        _started = true;
        _currentVoter = 0;
        _votesByCandidate.clear();
        _resultSent = false;
        _localStatus = null;
      });
      await _beginCurrentVote();
    } catch (error) {
      if (mounted) setState(() => _localStatus = error.toString());
    }
  }

  Future<void> _restoreCurrentVote() async {
    if (_restoringBoard || !_started || _complete || !_ble.connected) return;
    _restoringBoard = true;
    try {
      await _ble.configurePlayers(widget.jogadores);
      await _beginCurrentVote();
    } catch (error) {
      if (mounted) setState(() => _localStatus = error.toString());
    } finally {
      _restoringBoard = false;
    }
  }

  Future<void> _beginCurrentVote() async {
    setState(() => _waitingVote = true);
    try {
      await _ble.beginVote(
        voter: _currentVoter,
        total: widget.jogadores.length,
        voterName: widget.jogadores[_currentVoter],
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _waitingVote = false;
        _localStatus = error.toString();
      });
    }
  }

  void _onVote(VotoBle vote) {
    if (!mounted ||
        !_waitingVote ||
        vote.eleitor != _currentVoter ||
        vote.candidato < 0 ||
        vote.candidato >= widget.jogadores.length) {
      return;
    }
    setState(() {
      _votesByCandidate.update(
        vote.candidato,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      _waitingVote = false;
      if (_currentVoter + 1 >= widget.jogadores.length) {
        _complete = true;
      }
    });
    if (_complete) unawaited(_saveApiResult());
  }

  Future<void> _nextVoter() async {
    if (_waitingVote ||
        _complete ||
        _currentVoter + 1 >= widget.jogadores.length) {
      return;
    }
    setState(() => _currentVoter++);
    await _beginCurrentVote();
  }

  void _onNextRequested(int voter) {
    if (!mounted || voter != _currentVoter) return;
    unawaited(_nextVoter());
  }

  Map<String, int> get _namedVotes {
    return {
      for (var index = 0; index < widget.jogadores.length; index++)
        widget.jogadores[index]: _votesByCandidate[index] ?? 0,
    };
  }

  bool get _foundImpostor {
    final votes = _namedVotes;
    if (votes.isEmpty) return false;
    final highest = votes.values.reduce((a, b) => a > b ? a : b);
    final leaders = votes.entries
        .where((entry) => entry.value == highest)
        .map((entry) => entry.key)
        .toList();
    return leaders.length == 1 && leaders.single == widget.impostor;
  }

  Future<void> _revealResultOnBoard() async {
    if (_resultSent) return;
    _resultSent = true;
    try {
      await _ble.showVotingResult(
        correct: _foundImpostor,
        impostorName: widget.impostor,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _localStatus = 'Resultado nao chegou a placa: $error');
      }
    }
  }

  Future<void> _saveApiResult() async {
    setState(() {
      _savingApi = true;
      _apiStatus = 'Enviando resultado para o Django...';
    });
    try {
      await _api.saveResult(
        players: widget.jogadores,
        category: widget.categoria,
        actualImpostor: widget.impostor,
        votes: _namedVotes,
      );
      if (!mounted) return;
      setState(() => _apiStatus = 'Resultado salvo na API Django.');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _apiStatus =
            'Sem conexao com o Django. O resultado ainda sera mostrado.';
      });
    } finally {
      if (mounted) setState(() => _savingApi = false);
    }
  }

  Future<void> _showResult({Map<String, int> votes = const {}}) async {
    if (votes.isNotEmpty) {
      await _revealResultOnBoard();
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      appPageRoute(
        ResultadoPage(
          jogadores: widget.jogadores,
          categoria: widget.categoria,
          palavraSecreta: widget.palavraSecreta,
          impostor: widget.impostor,
          votos: votes,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ble.removeListener(_refreshBleStatus);
    _voteSubscription?.cancel();
    _nextSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Votacao na BitDogLab')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                margin: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Como votar',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'O OLED mostra quem deve votar. Esquerda e direita trocam o candidato; o botao A confirma. Depois passe a placa e aperte B para liberar o proximo eleitor.',
                    ),
                    SizedBox(height: 6),
                    Text(
                      'O voto fica anonimo: o celular mostra somente quando ele foi registrado.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              AppCard(
                margin: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(
                      _ble.connected
                          ? Icons.bluetooth_connected
                          : Icons.bluetooth,
                      color: _ble.connected
                          ? const Color(0xFF006400)
                          : const Color(0xFF000080),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _localStatus ?? _ble.status,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              if (!_ble.connected)
                AppButton(
                  text: _ble.busy
                      ? 'Procurando placa...'
                      : 'Conectar BitDogLab',
                  pixelAsset: PixelAssets.sync,
                  onPressed: _ble.busy ? null : _connect,
                ),
              if (_ble.connected && !_started)
                AppButton(
                  text: 'Iniciar votacao',
                  pixelAsset: PixelAssets.gamepad,
                  onPressed: _startVoting,
                ),
              if (_started && !_complete) ...[
                AppCard(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    children: [
                      Text(
                        'Eleitor ${_currentVoter + 1} de ${widget.jogadores.length}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _waitingVote
                            ? '${widget.jogadores[_currentVoter]}, vote na placa agora.'
                            : 'Voto registrado. Passe a placa sem revelar sua escolha.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                if (!_waitingVote)
                  AppButton(
                    text: 'Proximo eleitor (alternativa)',
                    pixelAsset: PixelAssets.players,
                    onPressed: _nextVoter,
                  ),
              ],
              if (_complete) ...[
                AppCard(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Votacao concluida',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._namedVotes.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text('${entry.key}: ${entry.value} voto(s)'),
                        ),
                      ),
                      if (_apiStatus != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _apiStatus!,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ),
                AppButton(
                  text: _savingApi
                      ? 'Salvando...'
                      : 'Revelar resultado no app e na placa',
                  pixelAsset: PixelAssets.trophy,
                  onPressed: _savingApi
                      ? null
                      : () => unawaited(_showResult(votes: _namedVotes)),
                ),
              ],
              if (!_started) ...[
                const SizedBox(height: 10),
                AppButton(
                  text: 'Continuar sem votar na placa',
                  pixelAsset: PixelAssets.trophy,
                  onPressed: () => unawaited(_showResult()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
