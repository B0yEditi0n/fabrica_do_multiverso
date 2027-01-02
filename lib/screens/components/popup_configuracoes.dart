import 'package:material_ui/material_ui.dart';

import 'package:fabrica_do_multiverso/script/configuracao.dart';

class PopupConfiguracoes extends StatelessWidget {
  const PopupConfiguracoes({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configurações'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Tema do aplicativo'),
          const SizedBox(height: 12),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: Configuracao.tema,
            builder: (context, tema, _) => SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode),
                  label: Text('Escuro'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode),
                  label: Text('Branco'),
                ),
              ],
              selected: {tema},
              onSelectionChanged: (escolha) =>
                  Configuracao.definirTema(escolha.first),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          child: const Text('Fechar'),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
