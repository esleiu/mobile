import 'dart:convert';

import 'package:http/http.dart' as http;

import 'configuracao_api.dart';

class VotingApiService {
  const VotingApiService();

  Future<void> saveResult({
    required List<String> players,
    required String category,
    required String actualImpostor,
    required Map<String, int> votes,
  }) async {
    final topVote = votes.entries.fold<MapEntry<String, int>?>(
      null,
      (current, entry) =>
          current == null || entry.value > current.value ? entry : current,
    );
    final response = await http
        .post(
          ApiConfig.uri('/api/votacoes/'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'session_id': 'rodada-${DateTime.now().microsecondsSinceEpoch}',
            'players': players,
            'category': category,
            'suspected_impostor': topVote?.key ?? '',
            'actual_impostor': actualImpostor,
            'votes': votes,
          }),
        )
        .timeout(ApiConfig.requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('A API respondeu ${response.statusCode}.');
    }
  }
}
