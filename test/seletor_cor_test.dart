import 'package:fabrica_do_multiverso/screens/components/popup_tema_ficha.dart';
import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';
import 'package:fabrica_do_multiverso/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const String campo = 'cabecalhoPri';

String hexNoCampo(WidgetTester t) => t
    .widget<TextField>(find.byKey(const Key('corTema_$campo')))
    .controller!
    .text;

Future<void> abrir(WidgetTester t, Size tela) async {
  t.view.physicalSize = tela;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      theme: temaPadrao(), home: const Scaffold(body: PopupTemaFicha())));
  final Finder botao = find.byKey(const Key('seletorTema_$campo'));
  await t.ensureVisible(botao);
  await t.pumpAndSettle();
  await t.tap(botao);
  await t.pumpAndSettle();
}

void main() {
  for (final Size tela in const [Size(320, 568), Size(740, 360), Size(1440, 900)]) {
    testWidgets('arrastar na área escolhe a cor em $tela', (t) async {
      await abrir(t, tela);
      final Finder area = find.byKey(const Key('seletorCor_area'));
      final Offset canto = t.getTopLeft(area);
      // Até o canto superior esquerdo: branco
      final TestGesture g = await t.startGesture(canto + const Offset(60, 60));
      await g.moveTo(canto);
      await g.up();
      await t.pumpAndSettle();
      expect(t.getTopLeft(area), canto, reason: 'a janela não pode rolar');
      await t.tap(find.text('Usar cor'));
      await t.pumpAndSettle();
      expect(hexNoCampo(t), '#FFFFFF');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a barra de matiz altera a cor', (t) async {
    await abrir(t, const Size(1440, 900));
    final Finder area = find.byKey(const Key('seletorCor_area'));
    await t.tapAt(t.getTopRight(area) + const Offset(-0.01, 0));
    await t.pump();
    await t.tap(find.byKey(const Key('seletorCor_matiz'))); // meio = 180°
    await t.pump();
    await t.tap(find.text('Usar cor'));
    await t.pumpAndSettle();
    expect(hexNoCampo(t), '#00FFFF');
  });

  testWidgets('cancelar mantém a cor', (t) async {
    await abrir(t, const Size(360, 740));
    await t.tapAt(t.getTopLeft(find.byKey(const Key('seletorCor_area'))));
    await t.pump();
    await t.tap(find.text('Cancelar').last);
    await t.pumpAndSettle();
    expect(hexNoCampo(t), TemaFicha.paraHex(TemaFicha.padrao.toMap()[campo]!));
  });
}
