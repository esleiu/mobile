from rest_framework import serializers

from .models import VotingResult


class VotingResultSerializer(serializers.ModelSerializer):
    class Meta:
        model = VotingResult
        fields = (
            'id',
            'session_id',
            'players',
            'category',
            'suspected_impostor',
            'actual_impostor',
            'votes',
            'created_at',
        )
        read_only_fields = ('id', 'created_at')

    def validate_players(self, value):
        if not isinstance(value, list) or len(value) < 3:
            raise serializers.ValidationError('Informe pelo menos tres jogadores.')
        if not all(isinstance(name, str) and name.strip() for name in value):
            raise serializers.ValidationError('Todos os jogadores devem ter nome.')
        return value

    def validate_votes(self, value):
        if not isinstance(value, dict):
            raise serializers.ValidationError('Os votos devem ser um objeto.')
        if not all(isinstance(count, int) and count >= 0 for count in value.values()):
            raise serializers.ValidationError('A contagem de votos deve ser inteira e positiva.')
        return value
