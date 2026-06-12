import 'package:flutter/foundation.dart';

class GlobalStateDemoStore extends ChangeNotifier {
  final List<String> _jogadores = <String>['Ana', 'Bruno', 'Carla', 'Diego'];
  final Set<String> _marcados = <String>{};

  int _rodadasPreparadas = 0;
  bool _modoRankeado = false;

  List<String> get jogadores => List<String>.unmodifiable(_jogadores);
  Set<String> get marcados => Set<String>.unmodifiable(_marcados);
  int get rodadasPreparadas => _rodadasPreparadas;
  bool get modoRankeado => _modoRankeado;
  int get totalMarcados => _marcados.length;

  String get resumo =>
      '$_rodadasPreparadas rodada(s) pronta(s), '
      '$totalMarcados suspeito(s) marcado(s) e '
      'modo ${_modoRankeado ? 'rankeado' : 'casual'}.';

  bool jogadorMarcado(String nome) => _marcados.contains(nome);

  void prepararRodada() {
    _rodadasPreparadas++;
    debugPrint('[provider] prepararRodada -> $_rodadasPreparadas');
    notifyListeners();
  }

  void desfazerRodada() {
    if (_rodadasPreparadas == 0) return;
    _rodadasPreparadas--;
    debugPrint('[provider] desfazerRodada -> $_rodadasPreparadas');
    notifyListeners();
  }

  void alternarModo() {
    _modoRankeado = !_modoRankeado;
    debugPrint('[provider] alternarModo -> $_modoRankeado');
    notifyListeners();
  }

  void alternarMarcacao(String nome) {
    if (_marcados.contains(nome)) {
      _marcados.remove(nome);
    } else {
      _marcados.add(nome);
    }
    debugPrint('[provider] alternarMarcacao($nome) -> $_marcados');
    notifyListeners();
  }

  void resetarDemo() {
    _rodadasPreparadas = 0;
    _modoRankeado = false;
    _marcados.clear();
    debugPrint('[provider] resetarDemo');
    notifyListeners();
  }
}
