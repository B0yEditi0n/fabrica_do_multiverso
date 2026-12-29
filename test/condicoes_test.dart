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

String idDe(String nome) =>
    Condicao.catalogo.firstWhere((c) => c.nome == nome).id;

Finder botao(int grau, String nome) =>
    find.byKey(Key('condicao$grau${idDe(nome)}'));

/// Liga ou desliga a condição no quadrado do grau.
Future<void> escolher(WidgetTester tester, int grau, String nome) =>
    tocar(tester, botao(grau, nome));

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

  test('todas as condições selecionadas estão ativas', () {
    AflicaoSofrida a = AflicaoSofrida(
        condicoes: {idDe('Caído'), idDe('Vulnerável'), idDe('Transformado')});
    expect([for (Condicao c in a.ativas) c.nome],
        ['Vulnerável', 'Caído', 'Transformado']);
    expect(AflicaoSofrida().ativas, isEmpty);
  });

  test('Vulnerável reduz à metade e Indefeso zera Esquiva e Aparar', () {
    ManipulaCondicoes c = ManipulaCondicoes();
    void sofrer(String nome) =>
        c.aflicoes.add(AflicaoSofrida(condicoes: {idDe(nome)}));

    for (String nome in ['Imóvel', 'Incapacitado', 'Prejudicado']) {
      sofrer(nome);
    }
    expect(c.defesaAtual('D001', 7), 7);
    sofrer('Vulnerável');
    expect(c.defesaAtual('D001', 7), 4);
    expect(c.defesaAtual('D002', 7), 4);
    expect(c.defesaAtual('D003', 7), 7);
    expect(c.defesaAtual('D001', -2), -2);
    sofrer('Indefeso');
    expect(c.defesaAtual('D001', 7), 0);
    c.limpar();
    expect(c.defesaAtual('D001', 7), 7);
  });

  test('Controlado sobrepõe Compelido, mesmo em outra aflição', () {
    ManipulaCondicoes c = ManipulaCondicoes();
    final Condicao compelido = Condicao.porId(idDe('Compelido'))!;
    c.aflicoes.add(AflicaoSofrida(condicoes: {compelido.id}));
    expect(c.sobreposta(compelido), isFalse);
    final AflicaoSofrida outra =
        AflicaoSofrida(condicoes: {idDe('Controlado')});
    c.aflicoes.add(outra);
    expect(c.sobreposta(compelido), isTrue);
    c.aflicoes.remove(outra);
    expect(c.sobreposta(compelido), isFalse);
  });

  test('catálogo de condições é coerente', () {
    final Set<String> ids = {for (Condicao c in Condicao.catalogo) c.id};
    expect(ids.length, Condicao.catalogo.length);
    expect([for (int g = 1; g <= 3; g++) Condicao.doGrau(g).length], [6, 7, 6]);
    expect(Condicao.porId(idDe('Moribundo'))!.grau, isEmpty);
    final Set defesas = {
      for (Map d in personagem.defesas.listaDefesas) d["id"]
    };
    for (Condicao c in Condicao.catalogo) {
      expect(ids.containsAll(c.sobrepoem), isTrue, reason: c.nome);
      expect(c.sobrepoem, isNot(contains(c.id)), reason: c.nome);
      for (Map alvo in c.afeta) {
        expect(alvo["classe"], 'Defesa', reason: c.nome);
        expect(defesas, contains(alvo["ID"]), reason: c.nome);
        expect(['metade', 'zero'], contains(alvo["efeito"]), reason: c.nome);
      }
    }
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

  testWidgets('Moribundo fica no Dano', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Moribundo'));
    expect(personagem.condicoes.moribundo, isTrue);
    await tocar(tester, find.byTooltip('Zerar dano'));
    expect(personagem.condicoes.vazio, isTrue);
  });

  testWidgets('selecionar várias condições e remover',
      (tester) async {
    await abrir(tester, tela: const Size(320, 568));

    await tocar(tester, find.byTooltip('Adicionar aflição'));
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byKey(const Key('aflicaoNome')), 'Veneno');
    await escolher(tester, 1, 'Fatigado');
    await escolher(tester, 1, 'Tonto');
    await escolher(tester, 1, 'Transe');
    await escolher(tester, 1, 'Transe'); // segundo toque desmarca
    await escolher(tester, 2, 'Exausto');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    TextDecoration? risco(String nome) =>
        tester.widget<Text>(find.text(nome).last).style?.decoration;
    expect(find.textContaining('º grau'), findsNothing); // sem contador
    expect(find.text('Transe'), findsNothing);
    expect(find.text('Exausto'), findsOneWidget);
    expect(find.text('Tonto'), findsNWidgets(2)); // Dano e aflição
    expect(risco('Fatigado'), TextDecoration.lineThrough);

    await tocar(tester, find.byTooltip('Remover Veneno'));
    expect(personagem.condicoes.aflicoes, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tocar na aflição reabre a caixa com o que foi marcado',
      (tester) async {
    personagem.condicoes.aflicoes.addAll([
      AflicaoSofrida(
          nome: 'Veneno',
          condicoes: {idDe('Tonto'), idDe('Prejudicado')},
          descricoes: {idDe('Prejudicado'): 'ataque'}),
      AflicaoSofrida(nome: 'Outra'),
    ]);
    await abrir(tester);

    // Cancelar não altera a aflição
    await tocar(tester, find.text('Veneno'));
    expect(find.text('Editar aflição'), findsOneWidget);
    await escolher(tester, 1, 'Tonto');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(personagem.condicoes.aflicoes.first.condicoes,
        {idDe('Tonto'), idDe('Prejudicado')});

    await tocar(tester, find.text('Veneno'));
    await escolher(tester, 1, 'Tonto');
    await escolher(tester, 2, 'Atordoado');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    final List<AflicaoSofrida> lista = personagem.condicoes.aflicoes;
    expect([for (AflicaoSofrida a in lista) a.nome], ['Veneno', 'Outra']);
    expect(lista.first.condicoes, {idDe('Prejudicado'), idDe('Atordoado')});
    expect(find.text('Prejudicado: ataque'), findsOneWidget);
    expect(find.text('Atordoado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('botão selecionado muda de cor', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Adicionar aflição'));
    Color? cor() => tester
        .widget<OutlinedButton>(botao(1, 'Tonto'))
        .style
        ?.backgroundColor
        ?.resolve({});
    expect(cor(), isNull);
    await escolher(tester, 1, 'Tonto');
    expect(cor(), temaPadrao().colorScheme.primary);
  });

  testWidgets('graus na vertical, com as condições na horizontal',
      (tester) async {
    Offset canto(int g) =>
        tester.getTopLeft(find.byKey(Key('quadradoGrau$g')));
    await abrir(tester, tela: const Size(1200, 900));
    await tocar(tester, find.byTooltip('Adicionar aflição'));
    for (Size tela in const [Size(1200, 900), Size(360, 740)]) {
      tester.view.physicalSize = tela;
      await tester.pumpAndSettle();
      expect(canto(1).dx, canto(3).dx);
      expect(canto(1).dy, lessThan(canto(2).dy));
      expect(canto(2).dy, lessThan(canto(3).dy));
      // No celular a fonte de teste, mais larga que a real, quebra a linha
      if (tela.width > 600) {
        final Offset a = tester.getTopLeft(botao(1, 'Fatigado'));
        final Offset b = tester.getTopLeft(botao(1, 'Impedido'));
        expect(a.dy, b.dy);
        expect(a.dx, lessThan(b.dx));
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('condições escolhidas alteram Esquiva e Aparar na síntese',
      (tester) async {
    personagem.habilidades.getItem("AGI")["valor"] = 5;
    personagem.habilidades.getItem("LUT")["valor"] = 8;
    personagem.habilidades.getItem("PRO")["valor"] = 9;
    await abrir(tester);

    await tocar(tester, find.byTooltip('Adicionar aflição'));
    await escolher(tester, 1, 'Vulnerável');
    await escolher(tester, 2, 'Indefeso');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('0 (de 5)'), findsOneWidget);
    expect(find.text('0 (de 8)'), findsOneWidget);
    // Vontade não é afetada
    expect(find.textContaining('(de 9)'), findsNothing);

    await tocar(tester, find.byTooltip('Remover Aflição'));
    expect(find.textContaining('(de '), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('condições com descrição abrem um campo cada', (tester) async {
    await abrir(tester, tela: const Size(320, 568));
    await tocar(tester, find.byTooltip('Adicionar aflição'));
    const List<(int, String, String)> casos = [
      (1, 'Prejudicado', 'poder'),
      (2, 'Desabilitado', 'ataque'),
      (3, 'Transformado', 'pedra'),
    ];
    Finder campo(String nome) =>
        find.byKey(Key('aflicaoDescricao${idDe(nome)}'));
    for (final (grau, nome, _) in casos) {
      expect(campo(nome), findsNothing);
      await escolher(tester, grau, nome);
    }
    for (final (_, nome, texto) in casos) {
      await tester.enterText(campo(nome), ' $texto ');
    }
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    for (final (_, nome, texto) in casos) {
      expect(find.text('$nome: $texto'), findsOneWidget);
    }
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
