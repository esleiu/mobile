import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/core/navigation/rotas_nomeadas_app.dart';
import 'package:quem_e_o_impostor/features/navigation_demo/models/detalhe_secao_args.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class NavigationDemoShellPage extends StatefulWidget {
  const NavigationDemoShellPage({super.key});

  @override
  State<NavigationDemoShellPage> createState() =>
      _NavigationDemoShellPageState();
}

class _NavigationDemoShellPageState extends State<NavigationDemoShellPage> {
  final List<GlobalKey<NavigatorState>> _navigatorKeys =
      List<GlobalKey<NavigatorState>>.generate(
        3,
        (_) => GlobalKey<NavigatorState>(),
      );

  int _currentIndex = 0;

  Future<void> _handleSystemBack() async {
    final currentNavigator = _navigatorKeys[_currentIndex].currentState;
    if (currentNavigator != null && await currentNavigator.maybePop()) {
      debugPrint('[shell] pop local na aba $_currentIndex');
      return;
    }

    if (_currentIndex != 0) {
      debugPrint('[shell] sem pop local, voltando para aba 0');
      setState(() => _currentIndex = 0);
      return;
    }

    debugPrint('[shell] sem historico local, saindo da atividade');
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _selectTab(int index) {
    if (index == _currentIndex) {
      final navigator = _navigatorKeys[index].currentState;
      navigator?.popUntil((route) => route.isFirst);
      debugPrint('[shell] tab $index reselecionada, pilha reiniciada');
      return;
    }

    setState(() => _currentIndex = index);
    debugPrint('[shell] trocando para aba $index');
  }

  void _openSettings() {
    Navigator.of(context).pop();
    debugPrint('[root] pushNamed -> ${AppRoutes.navigationDemoSettings}');
    Navigator.of(context).pushNamed(AppRoutes.navigationDemoSettings);
  }

  void _logout() {
    Navigator.of(context).pop();
    debugPrint(
      '[root] pushReplacementNamed -> ${AppRoutes.navigationDemoLogin}',
    );
    Navigator.of(context).pushReplacementNamed(AppRoutes.navigationDemoLogin);
  }

  void _showAbout() {
    Navigator.of(context).pop();
    showAboutDialog(
      context: context,
      applicationName: 'Atividade de Navegacao',
      applicationVersion: '1.0',
      children: const [
        Text(
          'Drawer para acoes complementares, '
          'BottomNavigationBar para secoes principais '
          'e pilhas independentes por aba.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <_DemoTabConfig>[
      _DemoTabConfig(
        tabId: 'inicio',
        label: 'Inicio',
        icon: Icons.home_outlined,
        navigatorKey: _navigatorKeys[0],
      ),
      _DemoTabConfig(
        tabId: 'busca',
        label: 'Busca',
        icon: Icons.search,
        navigatorKey: _navigatorKeys[1],
      ),
      _DemoTabConfig(
        tabId: 'perfil',
        label: 'Perfil',
        icon: Icons.person_outline,
        navigatorKey: _navigatorKeys[2],
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleSystemBack();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('App da atividade de navegacao')),
        drawer: Drawer(
          child: SafeArea(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const DrawerHeader(
                  decoration: BoxDecoration(color: Color(0xFF000080)),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      'Acoes complementares',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.settings),
                  title: const Text('Configuracoes'),
                  onTap: _openSettings,
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Sobre'),
                  onTap: _showAbout,
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Logout'),
                  onTap: _logout,
                ),
              ],
            ),
          ),
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: tabs
              .map(
                (tab) => _TabNavigatorHost(
                  config: tab,
                  isActive: tabs[_currentIndex].tabId == tab.tabId,
                ),
              )
              .toList(),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _selectTab,
          items: tabs
              .map(
                (tab) => BottomNavigationBarItem(
                  icon: Icon(tab.icon),
                  label: tab.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _DemoTabConfig {
  final String tabId;
  final String label;
  final IconData icon;
  final GlobalKey<NavigatorState> navigatorKey;

  const _DemoTabConfig({
    required this.tabId,
    required this.label,
    required this.icon,
    required this.navigatorKey,
  });
}

class _TabNavigatorHost extends StatelessWidget {
  final _DemoTabConfig config;
  final bool isActive;

  const _TabNavigatorHost({required this.config, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: config.navigatorKey,
      initialRoute: AppRoutes.tabRoot,
      observers: <NavigatorObserver>[
        _LoggingNavigatorObserver(tabId: config.tabId),
      ],
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case AppRoutes.tabRoot:
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) =>
                  _SectionRootPage(config: config, isActive: isActive),
            );
          case AppRoutes.tabDetail:
            final args = settings.arguments! as SectionDetailArgs;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => _SectionDetailPage(args: args),
            );
          case AppRoutes.tabPicker:
            return MaterialPageRoute<String>(
              settings: settings,
              builder: (_) => const _TagPickerPage(),
            );
          default:
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => _UnknownTabRoutePage(name: settings.name),
            );
        }
      },
    );
  }
}

class _SectionRootPage extends StatefulWidget {
  final _DemoTabConfig config;
  final bool isActive;

  const _SectionRootPage({required this.config, required this.isActive});

  @override
  State<_SectionRootPage> createState() => _SectionRootPageState();
}

class _SectionRootPageState extends State<_SectionRootPage>
    with AutomaticKeepAliveClientMixin<_SectionRootPage> {
  int _counter = 0;

  @override
  bool get wantKeepAlive => true;

  void _openDetail(String itemTitle) {
    final args = SectionDetailArgs(
      tabId: widget.config.tabId,
      title: itemTitle,
      description:
          'Aberta pela aba ${widget.config.label} com argumentos em rota nomeada.',
    );
    debugPrint(
      '[${widget.config.tabId}] pushNamed -> ${AppRoutes.tabDetail} ($itemTitle)',
    );
    Navigator.of(context).pushNamed(AppRoutes.tabDetail, arguments: args);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final items = List<String>.generate(
      4,
      (index) => '${widget.config.label} item ${index + 1}',
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.config.label,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilha preservada: ${widget.isActive ? 'aba ativa' : 'aba em espera'}',
                    ),
                    const SizedBox(height: 8),
                    Text('Contador local preservado: $_counter'),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => setState(() => _counter++),
                      child: const Text('Incrementar estado local'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final title = items[index];
                    return AppCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(title),
                        subtitle: Text(
                          'Toque para navegar dentro da aba ${widget.config.label}.',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openDetail(title),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionDetailPage extends StatefulWidget {
  final SectionDetailArgs args;

  const _SectionDetailPage({required this.args});

  @override
  State<_SectionDetailPage> createState() => _SectionDetailPageState();
}

class _SectionDetailPageState extends State<_SectionDetailPage> {
  String? _selectedTag;

  Future<void> _pickTag() async {
    debugPrint('[${widget.args.tabId}] pushNamed -> ${AppRoutes.tabPicker}');
    final result = await Navigator.of(
      context,
    ).pushNamed<String>(AppRoutes.tabPicker);
    if (!mounted) return;

    if (result != null) {
      setState(() => _selectedTag = result);
      debugPrint(
        '[${widget.args.tabId}] pop result recebido <- ${AppRoutes.tabPicker}: $result',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Resultado recebido do pop: $result')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.args.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.args.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(widget.args.description),
                    const SizedBox(height: 10),
                    Text('Aba de origem: ${widget.args.tabId}'),
                    const SizedBox(height: 10),
                    Text(
                      _selectedTag == null
                          ? 'Nenhum resultado retornado ainda.'
                          : 'Ultimo resultado retornado: $_selectedTag',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _pickTag,
                child: const Text('Abrir tela que retorna um resultado'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagPickerPage extends StatelessWidget {
  const _TagPickerPage();

  @override
  Widget build(BuildContext context) {
    final options = <String>['Alta prioridade', 'Em analise', 'Concluido'];

    return Scaffold(
      appBar: AppBar(title: const Text('Selecionar resultado')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView.separated(
            itemCount: options.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final option = options[index];
              return AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option),
                  subtitle: const Text(
                    'Esta tela devolve um valor usando Navigator.pop(valor).',
                  ),
                  onTap: () {
                    debugPrint('[picker] pop -> $option');
                    Navigator.of(context).pop(option);
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _UnknownTabRoutePage extends StatelessWidget {
  final String? name;

  const _UnknownTabRoutePage({required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text('Rota local desconhecida: ${name ?? 'sem nome'}'),
      ),
    );
  }
}

class _LoggingNavigatorObserver extends NavigatorObserver {
  final String tabId;

  _LoggingNavigatorObserver({required this.tabId});

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    debugPrint(
      '[$tabId] push: ${route.settings.name} <- ${previousRoute?.settings.name}',
    );
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    debugPrint(
      '[$tabId] pop: ${route.settings.name} -> ${previousRoute?.settings.name}',
    );
    super.didPop(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    debugPrint(
      '[$tabId] replace: ${oldRoute?.settings.name} -> ${newRoute?.settings.name}',
    );
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}
