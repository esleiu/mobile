import 'package:flutter/material.dart';
import 'package:quem_e_o_impostor/core/constants/ativos_pixel.dart';
import 'package:quem_e_o_impostor/core/navigation/rotas_nomeadas_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/botao_app.dart';
import 'package:quem_e_o_impostor/shared/widgets/cartao_app.dart';

class NavigationDemoLoginPage extends StatelessWidget {
  const NavigationDemoLoginPage({super.key});

  void _entrarNoDemo(BuildContext context) {
    debugPrint(
      '[root] pushReplacementNamed -> ${AppRoutes.navigationDemoShell}',
    );
    Navigator.of(context).pushReplacementNamed(AppRoutes.navigationDemoShell);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login da atividade')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Demo de Drawer + BottomNavigationBar',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Esta area foi criada para a atividade de navegacao. '
                      'Ela usa rotas nomeadas, pilhas independentes por aba, '
                      'logout com pushReplacement e telas que trocam parametros e resultados.',
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      text: 'Entrar na atividade',
                      pixelAsset: PixelAssets.gamepad,
                      onPressed: () => _entrarNoDemo(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
