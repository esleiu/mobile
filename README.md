# Quem e o Impostor?

Projeto com backend principal em Django REST Framework + SimpleJWT e app mobile
em Flutter para o jogo local **Quem e o Impostor?**, com estilo visual Win95.

## Estrutura

```text
quem_e_o_impostor/
  backend_django/   # API principal com JWT
  backend/          # API Node legada
  frontend/
```

## Stack

- **Backend principal:** Django REST Framework + SimpleJWT
- **Backend legado:** Node.js + Express
- **Frontend:** Flutter (Material)
- **Token JWT:** `flutter_secure_storage`
- **Banco local:** SQLite com `sqflite`
- **Preferencias nao sensiveis:** `SharedPreferences`
- **HTTP client:** `http`
- **Audio:** `audioplayers`
- **Estado global:** Provider + ChangeNotifier

## Backend Django + JWT

Pasta: [`backend_django`](backend_django)

### Rotas

- `POST /api/token/` - recebe `username` e `password`;
- `POST /api/token/refresh/` - recebe `refresh`;
- `GET /api/categorias/` - exige `Authorization: Bearer <access>`;
- `GET /categorias` e `GET /dica` - compatibilidade com o jogo original.

O contrato segue o exemplo do professor em
[`graconlima/DDM-HIBRIDO-2026.1`](https://github.com/graconlima/DDM-HIBRIDO-2026.1)
e a API de referencia na branch `aut_jwt` de
[`graconlima/biblioteca`](https://github.com/graconlima/biblioteca/tree/aut_jwt).

### Rodar backend

```bash
cd backend_django
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python manage.py migrate
.venv/bin/python manage.py seed_demo_user
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

Servidor local: `http://localhost:8000`

Credenciais de demonstracao: `aluno` / `Senha@123`.

## Frontend (Flutter)

Pasta: [`frontend`](frontend)

### URL da API

Configurada em [`configuracao_api.dart`](frontend/lib/core/services/configuracao_api.dart):

- Padrao (emulador Android): `http://10.0.2.2:8000`
- Pode sobrescrever com `--dart-define=API_BASE_URL=...`
- HTTP local so e permitido quando `ALLOW_INSECURE_HTTP=true`.

### Rodar no emulador Android

```bash
cd frontend
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000 \
  --dart-define=ALLOW_INSECURE_HTTP=true
```

> Importante: o backend Django precisa estar rodando na porta `8000`.

### Rodar em celular Android fisico (mesma rede Wi-Fi)

1. **Mac/PC e celular precisam estar na mesma rede Wi-Fi** (evite rede Guest/isolada).
2. Suba o backend:

```bash
cd backend_django
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

3. Descubra o IP local do seu computador (ex.: `192.168.0.20`).
4. No celular, teste no navegador:

```text
http://192.168.0.20:8000
```

Se abrir o JSON da API, a rede esta ok.

5. Rode o app Flutter apontando para esse IP com `--dart-define`:

```bash
flutter run \
  --dart-define=API_BASE_URL=http://192.168.0.20:8000 \
  --dart-define=ALLOW_INSECURE_HTTP=true
```

> `10.0.2.2` funciona apenas no emulador Android. Em celular fisico, use o IP
> do computador. HTTP e uma excecao exclusiva do desenvolvimento.

6. Se nao conectar, verifique:
- firewall liberando a porta `8000`;
- celular e computador na mesma sub-rede;
- roteador sem isolamento entre clientes Wi-Fi.

## Fluxo do jogo

1. Cadastrar jogadores
2. Carregar categorias da API
3. Sortear categoria/palavra/impostor
4. Revelacao secreta por jogador (flip card)
5. Discussao
6. Resultado
7. Salvamento no historico SQLite

## Persistencia local

### SQLite (`sqflite`)

O historico de partidas utiliza a tabela `partidas`, criada automaticamente:

```text
id INTEGER PRIMARY KEY AUTOINCREMENT
jogadores TEXT NOT NULL       # lista convertida para JSON
categoria TEXT NOT NULL
palavra TEXT NOT NULL
impostor TEXT NOT NULL
data TEXT NOT NULL            # ISO 8601
observacao TEXT NOT NULL
favorito INTEGER NOT NULL     # 0 ou 1
```

A tela **Historico SQLite** permite inserir, listar, editar, favoritar, excluir
individualmente, limpar todos os registros e buscar com SQL `LIKE` por
categoria, palavra, impostor, jogador ou observacao. O historico antigo salvo
em SharedPreferences e migrado uma unica vez para o banco.

Implementacao baseada no arquivo `exemplos_sqflite.dart` do repositorio
[`graconlima/DDM-HIBRIDO-2026.1`](https://github.com/graconlima/DDM-HIBRIDO-2026.1).

### SharedPreferences

- `ultimos_jogadores`
- `tema_escuro`
- `tema_terminal`
- chaves de demo (atividade API + persistencia)

## Telas principais

- Home
- Jogadores (estilo terminal)
- Configuracao da partida
- Revelacao
- Discussao
- Resultado
- Historico
- Configuracoes
- Atividade Layout
- Atividade Eventos
- Atividade API + Persistencia
- Atividade Navegacao
- Atividade Estado Global
- Atividade Autenticacao Segura JWT
- Persistencia SQLite com CRUD e busca

## Detalhamento das telas de atividade

### 1) Atividade de Layout Responsivo

- **Tela:** [pagina_atividade_layout.dart](frontend/lib/features/activities/presentation/pagina_atividade_layout.dart)
- **Objetivo:** demonstrar estrutura de widgets e responsividade minima.
- **O que ela mostra:**
  - 3 secoes visuais (cabecalho, conteudo e acoes);
  - uso de `Column`/`Row`, `Expanded`/`Flexible`, `Padding`/`SizedBox`;
  - troca de layout por largura com `LayoutBuilder`:
    - `< 600`: layout mobile;
    - `>= 600`: layout wide.
- **Observacao:** tela didatica, sem API e sem persistencia.

### 2) Atividade de Tratamento de Eventos

- **Tela:** [pagina_atividade_eventos.dart](frontend/lib/features/activities/presentation/pagina_atividade_eventos.dart)
- **Objetivo:** demonstrar ciclo de eventos (acao -> processamento -> feedback).
- **Eventos implementados:**
  - `TextField` com `onChanged` e validacao em tempo real (minimo 5 caracteres);
  - botao **Adicionar jogador** com `onPressed` condicional;
  - botao **Limpar lista** com confirmacao via `AlertDialog`;
  - area de gesto com `InkWell`:
    - `onTap` (SnackBar com dica);
    - `onLongPress` (AlertDialog com regras).
- **Encadeamento:** ao adicionar o 3o jogador, dispara automaticamente dialogo de minimo atingido.

### 3) Atividade de API + Persistencia Local

- **Tela:** [pagina_atividade_api_persistencia.dart](frontend/lib/features/activities/presentation/pagina_atividade_api_persistencia.dart)
- **Objetivo:** comprovar consumo de API e armazenamento local no dispositivo.
- **Bloco API:**
  - busca categorias no backend (`GET /categorias`);
  - trata loading, sucesso e erro amigavel.
- **Bloco Persistencia Local:**
  - salva, carrega e limpa anotacao de teste com `SharedPreferences`;
  - feedback visual com `SnackBar`.
- **Servicos relacionados:**
  - [servico_api_palavra.dart](frontend/lib/core/services/servico_api_palavra.dart)
  - [servico_armazenamento.dart](frontend/lib/core/services/servico_armazenamento.dart)

### 4) Atividade de Navegacao

- **Telas:**
  - [pagina_login_navegacao.dart](frontend/lib/features/navigation_demo/presentation/pagina_login_navegacao.dart)
  - [pagina_shell_navegacao.dart](frontend/lib/features/navigation_demo/presentation/pagina_shell_navegacao.dart)
  - [pagina_configuracoes_navegacao.dart](frontend/lib/features/navigation_demo/presentation/pagina_configuracoes_navegacao.dart)
- **Objetivo:** demonstrar Drawer e BottomNavigationBar funcionando juntos.
- **O que ela mostra:**
  - rotas nomeadas centralizadas em [rotas_nomeadas_app.dart](frontend/lib/core/navigation/rotas_nomeadas_app.dart);
  - `Drawer` com Configuracoes, Sobre e Logout;
  - `BottomNavigationBar` com 3 abas: Inicio, Busca e Perfil;
  - `IndexedStack` com `Navigator` aninhado para preservar o historico de cada aba;
  - uso de `pushNamed`, `pushReplacementNamed` e `Navigator.pop` com resultado;
  - logs com `debugPrint` para evidenciar as operacoes de navegacao.

### 5) Atividade de Estado Global

- **Telas:**
  - [pagina_estado_local_setstate.dart](frontend/lib/features/global_state/presentation/pagina_estado_local_setstate.dart)
  - [pagina_estado_global_demo.dart](frontend/lib/features/global_state/presentation/pagina_estado_global_demo.dart)
  - [pagina_controle_estado_global.dart](frontend/lib/features/global_state/presentation/pagina_controle_estado_global.dart)
- **Classe de estado:** [estado_global_demo_store.dart](frontend/lib/features/global_state/models/estado_global_demo_store.dart)
- **Objetivo:** comparar uma tela com estado local usando `setState` com uma versao usando `Provider + ChangeNotifier`.
- **O que ela mostra:**
  - estado local preso a uma tela na versao "Antes com setState";
  - estado compartilhado em uma classe separada na versao com Provider;
  - consumo do estado com `Consumer`, `context.watch` e `context.read`;
  - mais de um widget e mais de uma tela reagindo as mesmas mudancas;
  - modificacao do estado pela interface, como preparar rodada, alternar modo e marcar jogadores.

### 6) Atividade de Autenticacao Segura JWT

- **Tela:** [pagina_atividade_autenticacao_segura.dart](frontend/lib/features/secure_auth/presentation/pagina_atividade_autenticacao_segura.dart)
- **Fluxo:** login -> armazenamento seguro -> consulta Bearer -> lista protegida.
- **Seguranca:**
  - salva apenas o access token no `flutter_secure_storage`;
  - nunca exibe nem registra o token;
  - recupera o token antes de cada consulta protegida;
  - em `401`, apaga o token e retorna automaticamente ao login;
  - diferencia timeout, servidor indisponivel, credenciais invalidas, JSON
    invalido e falha do armazenamento seguro.
- **Demonstracao:** o botao `Simular token invalido (401)` facilita comprovar
  a invalidacao automatica da sessao.

### 7) Atividade de Persistencia SQLite

- **Modelo:** [partida.dart](frontend/lib/core/models/partida.dart), com
  `toMap()`, `fromMap()` e `copyWith()`.
- **Banco:** [banco_partidas.dart](frontend/lib/core/database/banco_partidas.dart),
  responsavel pela criacao automatica da tabela e operacoes SQL assincronas.
- **Repositorio:** [repositorio_partidas.dart](frontend/lib/core/repositories/repositorio_partidas.dart),
  que centraliza CRUD e migracao do historico legado.
- **Interface:** [pagina_historico.dart](frontend/lib/features/history/presentation/pagina_historico.dart),
  com formulario de inclusao/edicao, lista, favoritos, exclusao e busca local.
- **Persistencia automatica:** ao finalizar uma rodada, o resultado e inserido
  no SQLite e continua disponivel apos reiniciar o aplicativo.

### HTTPS em producao

O manifesto Android principal bloqueia HTTP. Somente as variantes debug/profile
liberam cleartext para o servidor local. Uma compilacao de producao deve usar:

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.seu-dominio.com \
  --dart-define=ALLOW_INSECURE_HTTP=false
```

O Django deve ser publicado atras de um proxy HTTPS confiavel com
`DJANGO_ENV=production`, segredo forte e hosts permitidos configurados.

## Entregas auxiliares

- [relatorio_estado_global.md](frontend/entregas/relatorio_estado_global.md)
- [relatorio_estado_global.pdf](frontend/entregas/relatorio_estado_global.pdf)
- [relatorio_autenticacao_segura.pdf](output/pdf/relatorio_autenticacao_segura.pdf)
- [relatorio_persistencia_sqlite.pdf](output/pdf/relatorio_persistencia_sqlite.pdf)

O relatorio SQLite ja contem a pagina tecnica. Para incluir automaticamente a
segunda pagina com as capturas feitas pela equipe, salve duas ou tres imagens
em `output/capturas/` usando estes nomes:

- `sqlite-antes.png`;
- `sqlite-depois.png`;
- `sqlite-busca.png` (opcional).

Depois execute `python3 tools/gerar_relatorio_sqlite.py`. O PDF sera atualizado
mantendo o limite maximo de duas paginas.

## Comandos uteis

### Backend Django

```bash
cd backend_django
.venv/bin/python manage.py test
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

### Frontend

```bash
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run
```
