// Seletor visual de cor: área de saturação/brilho e barra de matiz.
// Devolve a cor escolhida (0xffRRGGBB), ou null se o usuário cancelar.
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';

class PopupSeletorCor extends StatefulWidget {
  const PopupSeletorCor({super.key, required this.titulo, required this.inicial});
  final String titulo;
  final int inicial;

  static Future<int?> escolher(
    BuildContext context, {
    required String titulo,
    required int inicial,
  }) =>
      showDialog<int>(
        context: context,
        builder: (_) => PopupSeletorCor(titulo: titulo, inicial: inicial),
      );

  @override
  State<PopupSeletorCor> createState() => _PopupSeletorCorState();
}

class _PopupSeletorCorState extends State<PopupSeletorCor> {
  // Guardado em HSV para não perder o matiz ao passar por preto ou cinza
  late HSVColor hsv = HSVColor.fromColor(Color(widget.inicial));
  final GlobalKey _area = GlobalKey();

  int get _cor => hsv.toColor().toARGB32();

  void _tocaArea(PointerEvent e) {
    final Size t = (_area.currentContext!.findRenderObject() as RenderBox).size;
    setState(() {
      hsv = hsv
          .withSaturation((e.localPosition.dx / t.width).clamp(0.0, 1.0))
          .withValue(1 - (e.localPosition.dy / t.height).clamp(0.0, 1.0));
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // O reconhecedor "eager" impede a rolagem de roubar o arraste
              RawGestureDetector(
                gestures: {
                  EagerGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                          EagerGestureRecognizer.new, (_) {}),
                },
                child: Listener(
                  key: const Key('seletorCor_area'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _tocaArea,
                  onPointerMove: _tocaArea,
                  child: SizedBox(
                    key: _area,
                    height: 180,
                    child: CustomPaint(painter: _PintorArea(hsv)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 14,
                // Alinha a faixa com o curso do Slider abaixo
                margin: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(colors: [
                    for (int h = 0; h <= 360; h += 60)
                      HSVColor.fromAHSV(1, h.toDouble(), 1, 1).toColor(),
                  ]),
                ),
              ),
              Slider(
                key: const Key('seletorCor_matiz'),
                max: 360,
                value: hsv.hue,
                semanticFormatterCallback: (v) => 'Matiz ${v.round()} graus',
                onChanged: (v) => setState(() => hsv = hsv.withHue(v)),
              ),
              Row(children: [
                Container(
                  width: 48,
                  height: 32,
                  decoration: BoxDecoration(
                    color: hsv.toColor(),
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Text(TemaFicha.paraHex(_cor)),
              ]),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_cor),
          child: const Text('Usar cor'),
        ),
      ],
    );
  }
}

class _PintorArea extends CustomPainter {
  const _PintorArea(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final Color pura = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();
    canvas.drawRect(
        r,
        Paint()
          ..shader =
              LinearGradient(colors: [Colors.white, pura]).createShader(r));
    canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
          ).createShader(r));
    final Offset p =
        Offset(hsv.saturation * size.width, (1 - hsv.value) * size.height);
    final Paint anel = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(p, 8, anel..color = Colors.black..strokeWidth = 4);
    canvas.drawCircle(p, 8, anel..color = Colors.white..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_PintorArea antigo) => antigo.hsv != hsv;
}
