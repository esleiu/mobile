import 'dart:convert';

class Partida {
  final int? id;
  final List<String> jogadores;
  final String categoria;
  final String palavra;
  final String impostor;
  final DateTime data;
  final String observacao;
  final bool favorito;

  const Partida({
    this.id,
    required this.jogadores,
    required this.categoria,
    required this.palavra,
    required this.impostor,
    required this.data,
    this.observacao = '',
    this.favorito = false,
  });

  /// Converte a entidade para as colunas da tabela SQLite.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'jogadores': jsonEncode(jogadores),
      'categoria': categoria,
      'palavra': palavra,
      'impostor': impostor,
      'data': data.toIso8601String(),
      'observacao': observacao,
      'favorito': favorito ? 1 : 0,
    };
  }

  Map<String, Object?> toInsertMap() {
    final map = toMap();
    map.remove('id');
    return map;
  }

  /// Reconstrói a entidade a partir de uma linha retornada pelo SQLite.
  factory Partida.fromMap(Map<String, Object?> map) {
    final jogadoresJson = map['jogadores'];
    if (jogadoresJson is! String) {
      throw const FormatException('Jogadores inválidos no banco de dados.');
    }

    final jogadoresDecodificados = jsonDecode(jogadoresJson);
    if (jogadoresDecodificados is! List) {
      throw const FormatException('Lista de jogadores inválida.');
    }

    return Partida(
      id: map['id'] as int?,
      jogadores: jogadoresDecodificados.cast<String>(),
      categoria: map['categoria'] as String,
      palavra: map['palavra'] as String,
      impostor: map['impostor'] as String,
      data: DateTime.parse(map['data'] as String),
      observacao: (map['observacao'] as String?) ?? '',
      favorito: (map['favorito'] as int? ?? 0) == 1,
    );
  }

  /// Formato legado usado somente para migrar o histórico do SharedPreferences.
  Map<String, dynamic> toJson() {
    return {
      'jogadores': jogadores,
      'categoria': categoria,
      'palavra': palavra,
      'impostor': impostor,
      'data': data.toIso8601String(),
      'observacao': observacao,
      'favorito': favorito,
    };
  }

  factory Partida.fromJson(Map<String, dynamic> json) {
    return Partida(
      jogadores: (json['jogadores'] as List<dynamic>).cast<String>(),
      categoria: json['categoria'] as String,
      palavra: json['palavra'] as String,
      impostor: json['impostor'] as String,
      data: DateTime.parse(json['data'] as String),
      observacao: (json['observacao'] as String?) ?? '',
      favorito: (json['favorito'] as bool?) ?? false,
    );
  }

  Partida copyWith({
    int? id,
    List<String>? jogadores,
    String? categoria,
    String? palavra,
    String? impostor,
    DateTime? data,
    String? observacao,
    bool? favorito,
  }) {
    return Partida(
      id: id ?? this.id,
      jogadores: jogadores ?? this.jogadores,
      categoria: categoria ?? this.categoria,
      palavra: palavra ?? this.palavra,
      impostor: impostor ?? this.impostor,
      data: data ?? this.data,
      observacao: observacao ?? this.observacao,
      favorito: favorito ?? this.favorito,
    );
  }
}
