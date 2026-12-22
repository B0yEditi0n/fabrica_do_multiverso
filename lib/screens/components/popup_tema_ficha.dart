// Escolha das cores da ficha em PDF (modelo CAIO), antes de gerar.
//
// Equivale à ColorPickerPage do React: seis cores (cabeçalho, corpo e
// textos), temas prontos e "Restaurar padrão". A escolha fica salva no
// aparelho para a próxima impressão. Devolve o TemaFicha escolhido, ou
// null se o usuário cancelar.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';
import 'popup_seletor_cor.dart';
import 'printer.dart';

class PopupTemaFicha extends StatefulWidget {
  const PopupTemaFicha({
    super.key,
    this.inicial = TemaFicha.padrao,
    this.fileImg,
  });
  final TemaFicha inicial;
  final Uint8List? fileImg;

  /// Abre a janela já com o tema salvo. Quando [fileImg] é informado, o PDF
  /// é pré-montado em segundo plano e disparado diretamente no toque em
  /// "Gerar PDF" para preservar o gesto do usuário em navegadores móveis.
  static Future<TemaFicha?> escolher(
    BuildContext context, {
    Uint8List? fileImg,
  }) async {
    TemaFicha inicial = await TemaFicha.carregar();
    if (!context.mounted) return null;
    return showDialog<TemaFicha>(
      context: context,
      builder: (_) => PopupTemaFicha(inicial: inicial, fileImg: fileImg),
    );
  }

  @override
  State<PopupTemaFicha> createState() => _PopupTemaFichaState();
}

class _PopupTemaFichaState extends State<PopupTemaFicha> {
  late TemaFicha tema;
  final Map<String, TextEditingController> campos = {};
  Uint8List? _pdfPronto;
  Future<Uint8List>? _preparacaoPdf;
  Timer? _debouncePdf;
  bool _gerando = false;

  @override
  void initState() {
    super.initState();
    tema = widget.inicial;
    for (String c in TemaFicha.campos) {
      campos[c] = TextEditingController(text: TemaFicha.paraHex(tema.toMap()[c]!));
    }
    _iniciarPreparacaoPdf();
  }

  @override
  void dispose() {
    _debouncePdf?.cancel();
    for (var c in campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _iniciarPreparacaoPdf() {
    final Uint8List? img = widget.fileImg;
    if (img == null) return;
    final TemaFicha temaAlvo = tema;
    _pdfPronto = null;
    final Future<Uint8List> tarefa = Printer.gerarBytes(img, tema: temaAlvo);
    _preparacaoPdf = tarefa;
    tarefa.then((bytes) {
      if (mounted && tema == temaAlvo) {
        _pdfPronto = bytes;
      }
    }).catchError((_) {});
  }

  void _aplicaTema(TemaFicha novo) {
    _debouncePdf?.cancel();
    setState(() {
      tema = novo;
      for (String c in TemaFicha.campos) {
        campos[c]!.text = TemaFicha.paraHex(novo.toMap()[c]!);
      }
    });
    _iniciarPreparacaoPdf();
  }

  void _alteraCor(String campo, String texto) {
    int? cor = TemaFicha.deHex(texto);
    if (cor != null) {
      setState(() => tema = tema.comCor(campo, cor));
      if (widget.fileImg != null) {
        _pdfPronto = null;
        _debouncePdf?.cancel();
        _debouncePdf = Timer(
          const Duration(milliseconds: 150),
          _iniciarPreparacaoPdf,
        );
      }
    }
  }

  Future<void> _abreSeletor(String campo) async {
    final int? cor = await PopupSeletorCor.escolher(
      context,
      titulo: TemaFicha.rotulos[campo]!,
      inicial: tema.toMap()[campo]!,
    );
    if (cor == null || !mounted) return;
    final String hex = TemaFicha.paraHex(cor);
    campos[campo]!.text = hex;
    _alteraCor(campo, hex);
  }

  Future<void> _aoConfirmar() async {
    if (_gerando) return;
    // Salva sem bloquear o gesto do usuário antes do download/impressão.
    unawaited(tema.salvar().catchError((_) {}));
    final Uint8List? img = widget.fileImg;
    if (img == null) {
      Navigator.of(context).pop(tema);
      return;
    }

    try {
      final Uint8List? pronto = _pdfPronto;
      if (pronto != null) {
        // Inicia entrega imediatamente no mesmo turno do clique.
        final Future<void> entrega = Printer.entregarPDF(pronto);
        await entrega;
      } else {
        setState(() => _gerando = true);
        final Uint8List bytes =
            await (_preparacaoPdf ?? Printer.gerarBytes(img, tema: tema));
        await Printer.entregarPDF(bytes);
      }
      if (mounted) Navigator.of(context).pop(tema);
    } catch (e) {
      if (!mounted) return;
      setState(() => _gerando = false);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('Não foi possível gerar o PDF: $e')),
      );
    }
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
          IconButton(
            key: Key('seletorTema_$campo'),
            tooltip: 'Escolher cor: ${TemaFicha.rotulos[campo]}',
            onPressed: () => _abreSeletor(campo),
            icon: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Color(tema.toMap()[campo]!),
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 4),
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
          onPressed: _gerando ? null : _aoConfirmar,
          child: Text(_gerando ? 'Gerando...' : 'Gerar PDF'),
        ),
      ],
    );
  }
}
