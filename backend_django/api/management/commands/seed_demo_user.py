import os

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand


class Command(BaseCommand):
    help = 'Cria ou atualiza o usuario local usado na demonstracao JWT.'

    def handle(self, *args, **options):
        username = os.getenv('DEMO_USERNAME', 'aluno')
        password = os.getenv('DEMO_PASSWORD', 'Senha@123')
        user, created = get_user_model().objects.get_or_create(username=username)
        user.set_password(password)
        user.save(update_fields=['password'])
        action = 'criado' if created else 'atualizado'
        self.stdout.write(self.style.SUCCESS(f'Usuario demo {action}: {username}'))
