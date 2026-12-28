// Módulo Condições: contadores de dano e aflição e síntese da ficha.

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/screens/condicoes/ScreenCondicoes.dart';
import 'package:fabrica_do_multiverso/script/condicoes/lib_condicoes.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/theme/theme.dart';

Future<void> abrir(WidgetTester tester, {Size tela = const Size(360, 740)}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = tela;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      MaterialApp(theme: temaPadrao(), home: const ScreenCondicoes()));
  await tester.pumpAndSettle();
}

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    personagem = Ficha();
    await personagem.init();
  });

  test('ferimentos não ficam negativos e reduzem a Resistência', () {
    ManipulaCondicoes c = ManipulaCondicoes();
    c.ferimentos--;
    expect(c.ferimentos, 0);
    c.ferimentos += 3;
    expect(c.resistenciaAtual(8), 5);
  });

  test('grau da aflição fica entre 1 e 3 e escolhe a condição', () {
    AflicaoSofrida a =
        AflicaoSofrida(grau: 9, condicoes: ['Tonto', 'Atordoado']);
    expect(a.grau, 3);
    expect(a.condicaoAtual, '');
    a.grau = 2;
    expect(a.condicaoAtual, 'Atordoado');
    a.grau = 0;
    expect(a.condicaoAtual, 'Tonto');
  });

  test('condições não entram no JSON da ficha', () {
    String antes = json.encode(personagem.returnObjJson());
    personagem.condicoes
      ..ferimentos = 2
      ..tonto = true
      ..aflicoes.add(AflicaoSofrida(nome: 'Veneno'));
    expect(json.encode(personagem.returnObjJson()), antes);
  });

  testWidgets('contador de dano altera a Resistência da síntese',
      (tester) async {
    personagem.habilidades.getItem("VIG")["valor"] = 6;
    await abrir(tester);

    await tocar(tester, find.byTooltip('Adicionar ferimento'));
    await tocar(tester, find.byTooltip('Adicionar ferimento'));
    await tocar(tester, find.text('Abatido'));

    expect(tester.widget<Text>(find.byKey(const Key('ferimentos'))).data, '2');
    expect(find.text('4 (de 6)'), findsOneWidget);
    expect(personagem.condicoes.abatido, isTrue);

    await tocar(tester, find.byTooltip('Zerar dano'));
    expect(personagem.condicoes.vazio, isTrue);
    expect(find.text('4 (de 6)'), findsNothing);
  });

  testWidgets('adicionar, subir o grau e remover uma aflição', (tester) async {
    await abrir(tester, tela: const Size(320, 568));

    await tocar(tester, find.byTooltip('Adicionar aflição'));
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byKey(const Key('aflicaoNome')), 'Veneno');
    await tester.enterText(
        find.byKey(const Key('aflicaoCondicao1')), 'Fatigado');
    await tester.enterText(
        find.byKey(const Key('aflicaoCondicao2')), 'Exausto');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('Fatigado'), findsOneWidget);

    await tocar(tester, find.byTooltip('Aumentar grau de Veneno'));
    expect(find.text('2º grau'), findsOneWidget);
    expect(find.text('Exausto'), findsOneWidget);

    await tocar(tester, find.byTooltip('Remover Veneno'));
    expect(personagem.condicoes.aflicoes, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('síntese mostra só perícias compradas, no layout largo',
      (tester) async {
    personagem.nomePersonagem = 'Aurora';
    Map comprada = personagem.pericias.ListaPercias.first;
    Map outra = personagem.pericias.ListaPercias.last;
    comprada["valor"] = 5;
    await abrir(tester, tela: const Size(1200, 900));

    expect(tester.takeException(), isNull);
    expect(find.text('Aurora'), findsOneWidget);
    expect(find.text('Iniciativa'), findsOneWidget);
    expect(find.textContaining('Desarmado'), findsOneWidget);
    expect(find.text(comprada["nome"]), findsOneWidget);
    expect(find.text(outra["nome"]), findsNothing);
  });
}
