<p align="center">
  <img src="docs/impostor95-banner.svg" alt="Impostor 95 — arte pixelada de um celular e uma BitDogLab conectados" width="960">
</p>

<h1 align="center">Impostor 95</h1>

<p align="center">
  <strong>Um jogo de dedução social que conecta o mundo mobile ao hardware.</strong><br>
  Estética retrô, votação física por Bluetooth e uma API para registrar os resultados.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Dart-24B6E0?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Django REST" src="https://img.shields.io/badge/API-Django%20REST-206A50?style=flat-square&logo=django&logoColor=white">
  <img alt="MicroPython" src="https://img.shields.io/badge/Firmware-MicroPython-ED7558?style=flat-square&logo=micropython&logoColor=white">
  <img alt="Bluetooth Low Energy" src="https://img.shields.io/badge/Conex%C3%A3o-BLE-6955D9?style=flat-square&logo=bluetooth&logoColor=white">
  <img alt="SQLite" src="https://img.shields.io/badge/Dados-SQLite-126D90?style=flat-square&logo=sqlite&logoColor=white">
</p>

## 🕹️ O jogo

Impostor 95 é um jogo local para **3 ou mais jogadores**. Em cada rodada, todos recebem uma palavra secreta, exceto o impostor. Os participantes discutem, tentam identificar quem está blefando e votam em um suspeito.

O diferencial desta branch é a **urna física BitDogLab**: em vez de fazer a votação apenas na tela, os jogadores interagem com a placa usando joystick e botões. O aplicativo contabiliza os votos, revela o resultado e envia a apuração ao backend.

| 🎮 Aplicativo | 🗳️ Votação física | 💾 Persistência |
| :--- | :--- | :--- |
| Cadastro, categorias da API, revelação individual e discussão | OLED, joystick, botões A/B, matriz de LEDs, feedback RGB e sonoro | Histórico SQLite no celular e resultados enviados à API Django |

## 🧩 Do celular à urna

```mermaid
flowchart LR
    D["Django REST API<br/>Categorias · JWT · resultados"]
    F["Flutter<br/>Partida e apuração"]
    B["BitDogLab v6.3<br/>MicroPython · OLED · joystick"]
    S[("SQLite<br/>Histórico local")]
    D <-->|HTTP / HTTPS| F
    F <-->|Bluetooth LE| B
    F --> S
    style D fill:#23624e,color:#fff,stroke:#8bc6a6
    style F fill:#1f7590,color:#fff,stroke:#73d5ef
    style B fill:#65488c,color:#fff,stroke:#e6b3ff
    style S fill:#955237,color:#fff,stroke:#ffd48a
```

- **Flutter + Dart:** interface com inspiração visual nos sistemas desktop dos anos 90, pixel art, gerenciamento de estado com Provider e ChangeNotifier.
- **Django REST Framework:** categorias, dicas, autenticação JWT e registro dos resultados da votação.
- **BitDogLab v6.3:** firmware MicroPython que anuncia o dispositivo `BitDogVote` e troca mensagens via BLE UART com o celular.
- **SQLite:** histórico com cadastro, edição, exclusão, favoritos e busca; SharedPreferences para preferências não sensíveis.

## 🗳️ Como acontece uma rodada

1. Cadastre os jogadores e selecione uma categoria.
2. Passe o celular individualmente para revelar a palavra secreta ou o papel de impostor.
3. Discuta as pistas com o grupo.
4. Conecte a BitDogLab e finalize a fase de discussão.
5. Cada jogador seleciona um candidato com o **joystick** e confirma com **A**.
6. Pressione **B** para passar ao próximo eleitor. Ao terminar, o aplicativo apura os votos e revela quem era o impostor.

O resultado é apresentado na interface e na placa. O aplicativo salva a partida no histórico local e tenta registrar a votação na API.

## 🔌 Executando o projeto

### 1. Clonar a branch com integração embarcada

```bash
git clone --branch bitdoglab https://github.com/esleiu/mobile.git
cd mobile
```

Requisitos: Flutter/Dart, Python 3, Android SDK Platform-Tools (`adb`) e uma BitDogLab v6.3 com firmware MicroPython compatível.

### 2. Iniciar o backend

Em um terminal, na raiz do repositório:

```bash
cd backend_django
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python manage.py migrate
python manage.py seed_demo_user
python manage.py runserver 0.0.0.0:8000
```

Acesse `http://localhost:8000/` para verificar se a API está respondendo.

O usuário de demonstração criado pelo comando de seed é `aluno` / `Senha@123`. Use essas credenciais apenas no ambiente de desenvolvimento.

### 3. Instalar no Android via USB

Ative a **depuração USB** no Android, conecte o cabo de dados e aceite a autorização no aparelho. Em outro terminal, na raiz do repositório:

```bash
adb devices -l
adb reverse tcp:8000 tcp:8000

cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000 \
  --dart-define=ALLOW_INSECURE_HTTP=true
```

O redirecionamento ADB permite que o app acesse o backend do computador sem depender do IP da rede Wi-Fi. Se houver vários aparelhos conectados, use `adb -s SERIAL reverse tcp:8000 tcp:8000` e `flutter run -d SERIAL` com os mesmos parâmetros.

<details>
<summary><strong>Alternativas: Wi-Fi e emulador Android</strong></summary>

Com o computador e o celular na mesma rede local, substitua a URL por `http://IP_DO_COMPUTADOR:8000`. No macOS, obtenha o IP com `ifconfig en0`. No emulador Android, use `http://10.0.2.2:8000`. Mantenha o backend ativo.

```bash
flutter run --dart-define=API_BASE_URL=http://IP_DO_COMPUTADOR:8000 \
  --dart-define=ALLOW_INSECURE_HTTP=true
```

A URL é configurada em [configuracao_api.dart](frontend/lib/core/services/configuracao_api.dart). HTTP é permitido apenas para desenvolvimento (debug/profile no Android); em produção, configure HTTPS e `ALLOW_INSECURE_HTTP=false`.

</details>

### 4. Preparar a BitDogLab

- Instale MicroPython compatível com a placa e garanta que o módulo `ssd1306.py` esteja disponível nela.
- Copie [bitdog_votacao_ble.py](firmware/bitdog_votacao_ble.py) para a placa como `main.py` (por exemplo, usando Thonny). Se já houver um firmware, faça backup antes de substituir.
- Reinicie a placa e ligue o Bluetooth do Android.
- No Impostor 95, toque em **Conectar BitDogLab** e conceda as permissões solicitadas. O app procura `BitDogVote` diretamente por BLE; não é necessário parear pelo menu do Android.

O endereço IP da API não é usado para a conexão com a placa.

<details>
<summary><strong>Protocolo BLE UART</strong></summary>

Serviço: `6e400001-b5a3-f393-e0a9-e50e24dcca9e`  
RX (escrita): `6e400002-b5a3-f393-e0a9-e50e24dcca9e`  
TX (notificações): `6e400003-b5a3-f393-e0a9-e50e24dcca9e`

| Mensagem | Direção | Função |
| --- | --- | --- |
| `X` | App → placa | Limpa a lista atual |
| `C\|índice\|nome` | App → placa | Cadastra um candidato |
| `B\|eleitor\|total\|nome` | App → placa | Inicia a vez de um eleitor |
| `VOTE\|eleitor\|candidato` | Placa → app | Informa o voto confirmado |
| `NEXT\|eleitor` | Placa → app | Solicita o próximo eleitor |
| `R\|acerto\|impostor` | App → placa | Exibe o resultado |

Implementação: [serviço BLE](frontend/lib/core/services/servico_ble_bitdog.dart) e [firmware](firmware/bitdog_votacao_ble.py).

</details>

## 🗂️ Organização

```text
mobile/
├── frontend/          # App Flutter
│   ├── lib/core/      # Modelos, banco, serviços e navegação
│   ├── lib/features/  # Telas e fluxos do jogo
│   ├── assets/        # Recursos visuais e sonoros
│   └── test/          # Testes Flutter
├── backend_django/    # API REST, autenticação e persistência
├── firmware/          # Firmware da urna BLE
└── docs/              # Documentação técnica
```

### Endpoints da API

| Método | Endpoint | Finalidade |
| --- | --- | --- |
| GET | `/` | Verificar disponibilidade |
| GET | `/categorias` | Categorias públicas do jogo |
| GET | `/dica?categoria=...` | Gerar dica de uma categoria |
| POST | `/api/token/` | Obter tokens JWT |
| POST | `/api/token/refresh/` | Renovar token |
| GET | `/api/categorias/` | Consultar categorias com JWT |
| GET / POST | `/api/votacoes/` | Consultar e registrar resultados |

A consulta protegida de categorias usa JWT e o token de acesso é guardado em armazenamento seguro no celular. As rotas públicas, incluindo votação, fazem parte da demonstração local; antes de expor a API em produção, devem ser revisadas suas permissões e configurações de segurança.

## 🧪 Testes e documentação

```bash
# Backend (com o ambiente virtual ativado)
cd backend_django
python manage.py test

# Frontend, em outro terminal na raiz
cd frontend
flutter analyze
flutter test
```

O projeto foi desenvolvido no contexto da disciplina de desenvolvimento mobile, com atividades de layout responsivo, eventos, API, navegação, estado global, autenticação JWT e persistência SQLite.

- [Relatório de estado global](frontend/entregas/relatorio_estado_global.md)
- [Relatório de autenticação segura](docs/relatorio_autenticacao_segura.md)
- [Relatório de persistência SQLite](docs/relatorio_persistencia_sqlite.md)
- [Referência da disciplina — DDM Híbrido](https://github.com/graconlima/DDM-HIBRIDO-2026.1)

---

<p align="center">
  <strong>Impostor 95</strong> · Software mobile, sistemas embarcados e diversão em grupo.<br>
  <sub>O visual retrô é uma homenagem à estética computacional dos anos 90.</sub>
</p>
