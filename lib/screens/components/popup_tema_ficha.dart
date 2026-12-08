// Escolha das cores da ficha em PDF (modelo CAIO), antes de gerar.
//
// Equivale à ColorPickerPage do React: seis cores (cabeçalho, corpo e
// textos), temas prontos e "Restaurar padrão". A escolha fica salva no
// aparelho para a próxima impressão. Devolve o TemaFicha escolhido, ou
// null se o usuário cancelar.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';

class PopupTemaFicha extends StatefulWidget {
  const PopupTemaFicha({super.key, this.inicial = TemaFicha.padrao});
  final TemaFicha inicial;

  /// Abre a janela já com o tema salvo
  static Future<TemaFicha?> escolher(BuildContext context) async {
    TemaFicha inicial = await TemaFicha.carregar();
    if (!context.mounted) return null;
    return showDialog<TemaFicha>(
      context: context,
      builder: (_) => PopupTemaFicha(inicial: inicial),
    );
  }

  @override
  State<PopupTemaFicha> createState() => _PopupTemaFichaState();
}

class _PopupTemaFichaState extends State<PopupTemaFicha> {
  late TemaFicha tema;
  final Map<String, TextEditingController> campos = {};

  @override
  void initState() {
    super.initState();
    tema = widget.inicial;
    for (String c in TemaFicha.campos) {
      campos[c] = TextEditingController(text: TemaFicha.paraHex(tema.toMap()[c]!));
    }
  }

  @override
  void dispose() {
    for (var c in campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _aplicaTema(TemaFicha novo) {
    setState(() {
      tema = novo;
      for (String c in TemaFicha.campos) {
        campos[c]!.text = TemaFicha.paraHex(novo.toMap()[c]!);
      }
    });
  }

  void _alteraCor(String campo, String texto) {
    int? cor = TemaFicha.deHex(texto);
    if (cor != null) setState(() => tema = tema.comCor(campo, cor));
  }

  // Miniatura da ficha com as cores atuais
  Widget _previa() {
    Color c(int v) => Color(v);
    return Container(
      padding: const EdgeInsets.all(8),
      color: c(tema.corpoSec),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: c(tema.cabecalhoPri),
              border: Border(top: BorderSide(color: c(tema.textoCabecalho), width: 2)),
            ),
            child: Row(children: [
              Expanded(
                child: Text('HABILIDADES',
                    style: TextStyle(
                        color: c(tema.textoCabecalho),
                        fontWeight: FontWeight.bold)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                color: c(tema.textoCabecalho),
                child: Text('62 PP',
                    style: TextStyle(
                        color: c(tema.cabecalhoPri),
                        fontWeight: FontWeight.bold,
                        fontSize: 11)),
              ),
            ]),
          ),
          Row(children: [
            for (String rotulo in ['FOR', 'AGI', 'LUT'])
              Expanded(
                child: Column(children: [
                  Container(
                    width: double.infinity,
                    color: c(tema.cabecalhoSec),
                    child: Text(rotulo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: c(tema.textoCabecalho),
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ),
                  Container(
                    width: double.infinity,
                    color: c(tema.corpoPri),
                    child: Text('4',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c(tema.textoCorpo))),
                  ),
                ]),
              ),
          ]),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(4),
            color: c(tema.corpoPri),
            child: Text('Ataque Poderoso, Rolamento Defensivo [4]',
                style: TextStyle(color: c(tema.textoCorpo), fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _linhaCor(String campo) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Color(tema.toMap()[campo]!),
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(TemaFicha.rotulos[campo]!)),
          SizedBox(
            width: 100,
            child: TextField(
              key: Key('corTema_$campo'),
              controller: campos[campo],
              decoration: const InputDecoration(isDense: true, hintText: '#RRGGBB'),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')),
                LengthLimitingTextInputFormatter(7),
              ],
              onChanged: (t) => _alteraCor(campo, t),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cores da ficha'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (MapEntry<String, TemaFicha> p in TemaFicha.presets.entries)
                    ChoiceChip(
                      label: Text(p.key),
                      selected: tema == p.value,
                      onSelected: (_) => _aplicaTema(p.value),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _previa(),
              const SizedBox(height: 8),
              for (String c in TemaFicha.campos) _linhaCor(c),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _aplicaTema(TemaFicha.padrao),
          child: const Text('Restaurar padrão'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            await tema.salvar();
            if (context.mounted) Navigator.of(context).pop(tema);
          },
          child: const Text('Gerar PDF'),
        ),
      ],
    );
  }
}
