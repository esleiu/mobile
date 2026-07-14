import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/core/constants/ativos_pixel.dart';
import 'package:quem_e_o_impostor/core/navigation/rotas_nomeadas_app.dart';
import 'package:quem_e_o_impostor/features/navigation_demo/models/detalhe_secao_args.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/icone_ativo_pixel.dart';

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
        iconAsset: PixelAssets.gamepad,
        navigatorKey: _navigatorKeys[0],
      ),
      _DemoTabConfig(
        tabId: 'busca',
        label: 'Busca',
        iconAsset: PixelAssets.search,
        navigatorKey: _navigatorKeys[1],
      ),
      _DemoTabConfig(
        tabId: 'perfil',
        label: 'Perfil',
        iconAsset: PixelAssets.user,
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
        drawer: _Win95Drawer(
          onSettings: _openSettings,
          onAbout: _showAbout,
          onLogout: _logout,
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
        bottomNavigationBar: _Win95Taskbar(
          tabs: tabs,
          currentIndex: _currentIndex,
          onSelected: _selectTab,
        ),
      ),
    );
  }
}

class _DemoTabConfig {
  final String tabId;
  final String label;
  final String iconAsset;
  final GlobalKey<NavigatorState> navigatorKey;

  const _DemoTabConfig({
    required this.tabId,
    required this.label,
    required this.iconAsset,
    required this.navigatorKey,
  });
}

class _Win95Drawer extends StatelessWidget {
  final VoidCallback onSettings;
  final VoidCallback onAbout;
  final VoidCallback onLogout;

  const _Win95Drawer({
    required this.onSettings,
    required this.onAbout,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFC0C0C0),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFC0C0C0),
                border: Border(
                  top: BorderSide(color: Colors.white, width: 2),
                  left: BorderSide(color: Colors.white, width: 2),
                  right: BorderSide(color: Colors.black, width: 2),
                  bottom: BorderSide(color: Colors.black, width: 2),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF000080),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 7,
                    ),
                    child: const Text(
                      'Menu da atividade',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Acoes complementares',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _Win95MenuButton(
              iconAsset: PixelAssets.settings,
              label: 'Configuracoes',
              onTap: onSettings,
            ),
            _Win95MenuButton(
              iconAsset: PixelAssets.book,
              label: 'Sobre',
              onTap: onAbout,
            ),
            _Win95MenuButton(
              iconAsset: PixelAssets.delete,
              label: 'Logout',
              onTap: onLogout,
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFF808080), width: 2),
                  left: BorderSide(color: Color(0xFF808080), width: 2),
                  right: BorderSide(color: Colors.white, width: 2),
                  bottom: BorderSide(color: Colors.white, width: 2),
                ),
              ),
              child: const Text(
                'IMPOSTOR_OS NAV',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Win95MenuButton extends StatelessWidget {
  final String iconAsset;
  final String label;
  final VoidCallback onTap;

  const _Win95MenuButton({
    required this.iconAsset,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFFC0C0C0),
            border: Border(
              top: BorderSide(color: Colors.white, width: 2),
              left: BorderSide(color: Colors.white, width: 2),
              right: BorderSide(color: Colors.black, width: 2),
              bottom: BorderSide(color: Colors.black, width: 2),
            ),
          ),
          child: Row(
            children: [
              PixelAssetIcon(assetPath: iconAsset, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Win95Taskbar extends StatelessWidget {
  final List<_DemoTabConfig> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const _Win95Taskbar({
    required this.tabs,
    required this.currentIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFC0C0C0),
        border: Border(top: BorderSide(color: Colors.white, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var index = 0; index < tabs.length; index++) ...[
              Expanded(
                child: _Win95TaskButton(
                  tab: tabs[index],
                  selected: index == currentIndex,
                  onTap: () => onSelected(index),
                ),
              ),
              if (index != tabs.length - 1) const SizedBox(width: 6),
            ],
          ],
        ),
      ),
    );
  }
}

class _Win95TaskButton extends StatelessWidget {
  final _DemoTabConfig tab;
  final bool selected;
  final VoidCallback onTap;

  const _Win95TaskButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE6E6E6) : const Color(0xFFC0C0C0),
          border: Border(
            top: BorderSide(
              color: selected ? Colors.black : Colors.white,
              width: 2,
            ),
            left: BorderSide(
              color: selected ? Colors.black : Colors.white,
              width: 2,
            ),
            right: BorderSide(
              color: selected ? Colors.white : Colors.black,
              width: 2,
            ),
            bottom: BorderSide(
              color: selected ? Colors.white : Colors.black,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PixelAssetIcon(assetPath: tab.iconAsset, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                tab.label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
