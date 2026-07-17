from django.contrib.auth import get_user_model
from django.test import override_settings
from rest_framework import status
from rest_framework.test import APITestCase


@override_settings(SECURE_SSL_REDIRECT=False)
class JwtAuthenticationTests(APITestCase):
    def setUp(self):
        get_user_model().objects.create_user(
            username='aluno',
            password='Senha@123',
        )

    def test_rejects_invalid_credentials(self):
        response = self.client.post(
            '/api/token/',
            {'username': 'aluno', 'password': 'senha-errada'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_returns_access_and_refresh_tokens(self):
        response = self.client.post(
            '/api/token/',
            {'username': 'aluno', 'password': 'Senha@123'},
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn('access', response.data)
        self.assertIn('refresh', response.data)

    def test_protected_endpoint_requires_valid_bearer_token(self):
        login = self.client.post(
            '/api/token/',
            {'username': 'aluno', 'password': 'Senha@123'},
            format='json',
        )
        response = self.client.get(
            '/api/categorias/',
            HTTP_AUTHORIZATION=f"Bearer {login.data['access']}",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data), 1)
        self.assertEqual(set(response.data[0]), {'id', 'nome', 'palavras'})

    def test_invalid_token_returns_401(self):
        response = self.client.get(
            '/api/categorias/',
            HTTP_AUTHORIZATION='Bearer token.invalido.assinatura',
        )
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


@override_settings(SECURE_SSL_REDIRECT=False)
class VotingResultTests(APITestCase):
    def test_saves_voting_result_without_login(self):
        payload = {
            'session_id': 'rodada-123',
            'players': ['Ana', 'Beto', 'Caio'],
            'category': 'Animais',
            'suspected_impostor': 'Beto',
            'actual_impostor': 'Caio',
            'votes': {'Ana': 0, 'Beto': 2, 'Caio': 1},
        }

        response = self.client.post('/api/votacoes/', payload, format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data['votes']['Beto'], 2)

    def test_rejects_invalid_vote_count(self):
        payload = {
            'session_id': 'rodada-invalida',
            'players': ['Ana', 'Beto', 'Caio'],
            'category': 'Animais',
            'suspected_impostor': 'Beto',
            'actual_impostor': 'Caio',
            'votes': {'Beto': -1},
        }

        response = self.client.post('/api/votacoes/', payload, format='json')

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
