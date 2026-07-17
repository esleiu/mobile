from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

from api.views import (
    ProtectedCategoriesView,
    VotingResultListCreateView,
    public_categories,
    public_hint,
    status,
)


urlpatterns = [
    path('', status, name='status'),
    path('api/token/', TokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('api/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path(
        'api/categorias/',
        ProtectedCategoriesView.as_view(),
        name='protected_categories',
    ),
    path(
        'api/votacoes/',
        VotingResultListCreateView.as_view(),
        name='voting_results',
    ),
    # Compatibilidade com as telas originais do jogo.
    path('categorias', public_categories, name='public_categories'),
    path('dica', public_hint, name='public_hint'),
]
