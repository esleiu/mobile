import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quem_e_o_impostor/core/navigation/rotas_nomeadas_app.dart';
import 'package:quem_e_o_impostor/core/services/servico_ble_bitdog.dart';
import 'package:quem_e_o_impostor/core/services/servico_som_win95.dart';
import 'package:quem_e_o_impostor/features/global_state/models/estado_global_demo_store.dart';
import 'package:quem_e_o_impostor/features/global_state/presentation/pagina_controle_estado_global.dart';
import 'package:quem_e_o_impostor/features/global_state/presentation/pagina_estado_global_demo.dart';
import 'package:quem_e_o_impostor/features/global_state/presentation/pagina_estado_local_setstate.dart';
import 'package:quem_e_o_impostor/features/navigation_demo/presentation/pagina_configuracoes_navegacao.dart';
import 'package:quem_e_o_impostor/features/navigation_demo/presentation/pagina_login_navegacao.dart';
import 'package:quem_e_o_impostor/features/navigation_demo/presentation/pagina_shell_navegacao.dart';
import 'package:quem_e_o_impostor/features/secure_auth/presentation/pagina_atividade_autenticacao_segura.dart';

import 'core/theme/tema_app.dart';
import 'features/home/presentation/pagina_inicial.dart';
import 'features/splash/presentation/pagina_splash_win95.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Win95SoundService.instance.prime();
  runApp(const ImpostorApp());
}

class ImpostorApp extends StatelessWidget {
  const ImpostorApp({super.key});

  Future<void> _noopThemeChange(bool _) async {}

  @override
  Widget build(BuildContext context) {
    final homePage = HomePage(
      isDarkMode: false,
      onThemeChanged: _noopThemeChange,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GlobalStateDemoStore()),
        ChangeNotifierProvider(create: (_) => BitDogBleService()),
      ],
      child: MaterialApp(
        title: 'Quem e o Impostor?',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(Brightness.light),
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => Win95SplashPage(nextPage: homePage),
          AppRoutes.home: (_) => homePage,
          AppRoutes.navigationDemoLogin: (_) => const NavigationDemoLoginPage(),
          AppRoutes.navigationDemoShell: (_) => const NavigationDemoShellPage(),
          AppRoutes.navigationDemoSettings: (_) =>
              const NavigationDemoSettingsPage(),
          AppRoutes.secureAuthActivity: (_) => const SecureAuthActivityPage(),
          AppRoutes.localStateBefore: (_) => const LocalStateBeforePage(),
          AppRoutes.globalStateDemo: (_) => const GlobalStateDemoPage(),
          AppRoutes.globalStateControl: (_) => const GlobalStateControlPage(),
        },
      ),
    );
  }
}
