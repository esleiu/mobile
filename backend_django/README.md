# Backend Django + SimpleJWT

Implementacao baseada no contrato demonstrado no repositorio do professor:

- `POST /api/token/` recebe `username` e `password`;
- `POST /api/token/refresh/` recebe `refresh`;
- `GET /api/categorias/` exige `Authorization: Bearer <access>`;
- `GET /categorias` e `GET /dica` preservam o funcionamento do jogo original.

## Preparar e executar

Requer Python 3.10 ou superior.

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python manage.py migrate
.venv/bin/python manage.py seed_demo_user
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

Credenciais locais padrao: `aluno` / `Senha@123`.

Em producao, defina as variaveis do `.env.example`, publique atras de um proxy
HTTPS e execute com `DJANGO_ENV=production`.
