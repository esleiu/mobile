import random

from rest_framework import permissions, status as http_status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.generics import ListCreateAPIView
from rest_framework.views import APIView

from .data import CATEGORIES, HINTS
from .models import VotingResult
from .serializers import VotingResultSerializer


@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def status(_request):
    return Response(
        {
            'mensagem': 'API Django do jogo Quem e o Impostor esta funcionando',
            'autenticacao': 'POST /api/token/',
            'consultaProtegida': 'GET /api/categorias/',
        }
    )


class ProtectedCategoriesView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, _request):
        response = Response(CATEGORIES)
        response['Cache-Control'] = 'no-store'
        return response


@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def public_categories(_request):
    return Response(CATEGORIES)


@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def public_hint(request):
    category = request.query_params.get('categoria', '').strip()
    if not category:
        return Response(
            {'erro': 'Informe a categoria na query.'},
            status=http_status.HTTP_400_BAD_REQUEST,
        )

    hints = HINTS.get(category)
    if not hints:
        return Response(
            {'erro': 'Categoria nao encontrada para gerar dica.'},
            status=http_status.HTTP_404_NOT_FOUND,
        )

    return Response({'categoria': category, 'dica': random.choice(hints)})


class VotingResultListCreateView(ListCreateAPIView):
    """Recebe o resultado consolidado pelo celular depois da votacao BLE."""

    permission_classes = [permissions.AllowAny]
    queryset = VotingResult.objects.all()
    serializer_class = VotingResultSerializer
