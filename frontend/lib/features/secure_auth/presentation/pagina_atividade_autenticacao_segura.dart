import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/core/errors/falha_api.dart';
import 'package:quem_e_o_impostor/core/models/categoria.dart';
import 'package:quem_e_o_impostor/core/services/configuracao_api.dart';
import 'package:quem_e_o_impostor/core/services/servico_token_seguro.dart';
import 'package:quem_e_o_impostor/features/secure_auth/services/servico_autenticacao_api.dart';
import 'package:quem_e_o_impostor/features/secure_auth/services/servico_dados_protegidos.dart';
import 'package:quem_e_o_impostor/shared/widgets/botao_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class SecureAuthActivityPage extends StatefulWidget {
  const SecureAuthActivityPage({super.key});

  @override
  State<SecureAuthActivityPage> createState() => _SecureAuthActivityPageState();
}

class _SecureAuthActivityPageState extends State<SecureAuthActivityPage> {
  final TokenStorage _tokenStorage = SecureTokenStorage();
  bool? _hasSession;
  String? _entryError;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    setState(() {
      _hasSession = null;
      _entryError = null;
    });
    try {
      final token = await _tokenStorage.readToken();
      if (!mounted) return;
      setState(() => _hasSession = token != null && token.isNotEmpty);
    } on SecureStorageFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _hasSession = false;
        _entryError = error.message;
      });
    }
  }

  void _onAuthenticated() {
    setState(() {
      _hasSession = true;
      _entryError = null;
    });
  }

  void _onSessionClosed([String? message]) {
    setState(() {
      _hasSession = false;
      _entryError = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasSession == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Autenticacao JWT')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_hasSession!) {
      return _ProtectedDataView(
        tokenStorage: _tokenStorage,
        onSessionClosed: _onSessionClosed,
      );
    }

    return _LoginView(
      tokenStorage: _tokenStorage,
      initialError: _entryError,
      onAuthenticated: _onAuthenticated,
      onRetryStorage: _restoreSession,
    );
  }
}

class _LoginView extends StatefulWidget {
  final TokenStorage tokenStorage;
  final String? initialError;
  final VoidCallback onAuthenticated;
  final VoidCallback onRetryStorage;

  const _LoginView({
    required this.tokenStorage,
    required this.initialError,
    required this.onAuthenticated,
    required this.onRetryStorage,
  });

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthApiService();
  bool _loading = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.initialError;
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _authService.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      await widget.tokenStorage.saveToken(result.accessToken);
      if (!mounted) return;
      widget.onAuthenticated();
    } on ApiFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on SecureStorageFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Falha inesperada durante a autenticacao.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _authService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login seguro')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Autenticacao JWT',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ApiConfig.isUsingHttps
                            ? 'Conexao HTTPS ativa.'
                            : 'HTTP permitido somente para desenvolvimento local.',
                        style: TextStyle(
                          color: ApiConfig.isUsingHttps
                              ? const Color(0xFF006400)
                              : const Color(0xFF8B0000),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _usernameController,
                        enabled: !_loading,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(
                          labelText: 'Usuario',
                          hintText: 'aluno',
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'Informe o usuario.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !_loading,
                        obscureText: _hidePassword,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          suffixIcon: IconButton(
                            tooltip: _hidePassword
                                ? 'Mostrar senha'
                                : 'Ocultar senha',
                            onPressed: _loading
                                ? null
                                : () => setState(
                                    () => _hidePassword = !_hidePassword,
                                  ),
                            icon: Icon(
                              _hidePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => (value?.isEmpty ?? true)
                            ? 'Informe a senha.'
                            : null,
                        onFieldSubmitted: (_) => _loading ? null : _login(),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Usuario de demonstracao: aluno / Senha@123',
                        style: TextStyle(fontSize: 12),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        _ErrorBox(message: _error!),
                      ],
                      const SizedBox(height: 16),
                      if (_loading)
                        const Center(child: CircularProgressIndicator())
                      else
                        AppButton(
                          text: 'Entrar e consultar API',
                          icon: Icons.lock_open,
                          onPressed: _login,
                        ),
                      if (_error?.contains('sessao segura') ?? false) ...[
                        const SizedBox(height: 8),
                        AppButton(
                          text: 'Tentar ler armazenamento novamente',
                          icon: Icons.refresh,
                          onPressed: widget.onRetryStorage,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProtectedDataView extends StatefulWidget {
  final TokenStorage tokenStorage;
  final void Function([String? message]) onSessionClosed;

  const _ProtectedDataView({
    required this.tokenStorage,
    required this.onSessionClosed,
  });

  @override
  State<_ProtectedDataView> createState() => _ProtectedDataViewState();
}

class _ProtectedDataViewState extends State<_ProtectedDataView> {
  late final ProtectedDataService _dataService;
  List<Categoria> _categories = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dataService = ProtectedDataService(tokenStorage: widget.tokenStorage);
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    var sessionClosed = false;

    try {
      final categories = await _dataService.fetchCategories();
      if (!mounted) return;
      setState(() => _categories = categories);
    } on ApiFailure catch (error) {
      if (!mounted) return;
      if (error.type == ApiFailureType.unauthorized) {
        sessionClosed = true;
        widget.onSessionClosed(error.message);
        return;
      }
      setState(() => _error = error.message);
    } finally {
      if (mounted && !sessionClosed) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await widget.tokenStorage.deleteToken();
      if (!mounted) return;
      widget.onSessionClosed();
    } on SecureStorageFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    }
  }

  Future<void> _simulateInvalidToken() async {
    try {
      await widget.tokenStorage.saveToken('token.invalido.demonstracao');
      await _fetchData();
    } on SecureStorageFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    }
  }

  @override
  void dispose() {
    _dataService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Consulta protegida'),
        actions: [
          IconButton(
            tooltip: 'Sair e apagar token',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sessao protegida ativa',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'JWT armazenado com flutter_secure_storage e recuperado '
                      'para enviar Authorization: Bearer <token>. O valor do '
                      'token nao e exibido na interface nem gravado em logs.',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ApiConfig.isUsingHttps
                          ? 'Transporte: HTTPS'
                          : 'Transporte: HTTP local de desenvolvimento',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null) ...[
                _ErrorBox(message: _error!),
                const SizedBox(height: 8),
                AppButton(
                  text: 'Tentar consulta novamente',
                  icon: Icons.refresh,
                  onPressed: _fetchData,
                ),
              ] else ...[
                Text(
                  '${_categories.length} objetos recebidos da API',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final category in _categories) ...[
                  AppCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ID: ${category.id}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text('Nome: ${category.nome}'),
                        Text('Palavras: ${category.palavras.join(', ')}'),
                      ],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 8),
              AppButton(
                text: 'Simular token invalido (401)',
                icon: Icons.gpp_bad_outlined,
                onPressed: _loading ? null : _simulateInvalidToken,
              ),
              const SizedBox(height: 8),
              AppButton(
                text: 'Logout seguro',
                icon: Icons.logout,
                onPressed: _logout,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;

  const _ErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE4E1),
        border: Border.all(color: const Color(0xFF8B0000), width: 2),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFF8B0000),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
