// Layout de computador (>= 900px): menu lateral fixo e seções abertas no
// painel ao lado. Abaixo de 900px continua o layout de celular (Drawer).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/main.dart';
import 'package:fabrica_do_multiverso/script/armazenamento.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';

Future<void> usarTela(WidgetTester tester, Size tamanho) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = tamanho;
  addTearDown(tester.view.reset);
}

/// Deixa terminar as leituras de catálogo (disco real) e redesenha.
Future<void> assentar(WidgetTester tester) async {
  for (int i = 0; i < 5; i++) {
    await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory pasta;

  // Mede com a Roboto que acompanha o Flutter, como no navegador
  setUpAll(() async {
    final String? raiz = Platform.environment['FLUTTER_ROOT'];
    if (raiz == null) return;
    final FontLoader roboto = FontLoader('Roboto');
    for (final String peso in ['Regular', 'Medium', 'Bold']) {
      final File arq = File(
          '$raiz/bin/cache/artifacts/material_fonts/Roboto-$peso.ttf');
      // O nome diferencia maiúsculas no Linux (CI); se faltar, o teste falha
      roboto.addFont(arq
          .readAsBytes()
          .then((b) => ByteData.sublistView(Uint8List.fromList(b))));
    }
    await roboto.load();
  });

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('fabrica_desktop_');
    Armazenamento.pastaTeste = pasta;
    personagem = Ficha();
    await personagem.init();
    rootBundle.clear();
  });

  tearDown(() async {
    Armazenamento.pastaTeste = null;
    if (await pasta.exists()) await pasta.delete(recursive: true);
  });

  const List<String> secoes = [
    'Habilidades',
    'Defesas',
    'Ofensiva',
    'Poderes',
    'Vantagens',
    'Perícias',
    'Complicações',
    'Progressão',
    'Painel de Combate',
  ];

  for (final Size tamanho in const [Size(1440, 900), Size(1024, 700)]) {
    final String rotulo = '${tamanho.width.toInt()}x${tamanho.height.toInt()}';

    testWidgets('menu fixo abre cada seção no painel em $rotulo',
        (tester) async {
      await usarTela(tester, tamanho);
      personagem.complicacoes.add({
        "titulo": "Motivação: responsabilidade com a cidade inteira",
        "desc": "Texto longo para forçar quebra de linha no cartão da lista."
      });
      // Vantagens com graduação e descrição longas nos cartões
      final List catalogo =
          jsonDecode(File('assets/vantagens.json').readAsStringSync());
      for (final String id in ["V054", "V090", "V052"]) {
        final Map v = Map.from(catalogo.firstWhere((v) => v["id"] == id));
        v["graduacao"] = 2;
        v["txtDec"] = "descrição bem comprida para testar o corte do texto no cartão";
        personagem.vantagens.listaVantagens.add(v);
      }

      await tester.pumpWidget(FabricaHerois());
      await assentar(tester);
      expect(tester.takeException(), isNull);

      // Sem Drawer: o menu já está visível
      expect(find.byTooltip('Open navigation menu'), findsNothing);
      expect(find.text('Visão geral'), findsOneWidget);

      // Em janelas baixas a lista de seções rola dentro do menu fixo
      final Finder menu = find.byType(ListView).first;
      final Finder rolagem =
          find.descendant(of: menu, matching: find.byType(Scrollable)).first;
      Finder item(String titulo) => find.descendant(
          of: menu, matching: find.widgetWithText(ListTile, titulo));

      for (final String secao in secoes) {
        await tester.scrollUntilVisible(item(secao), 80, scrollable: rolagem);
        await tester.tap(item(secao));
        await assentar(tester);
        expect(tester.takeException(), isNull, reason: secao);
        // O menu continua visível e a seção não tem botão de voltar
        await tester.scrollUntilVisible(item('Visão geral'), -80,
            scrollable: rolagem);
        expect(find.text('Visão geral'), findsOneWidget, reason: secao);
        expect(find.byIcon(Icons.arrow_back), findsNothing, reason: secao);
      }

      await tester.tap(find.widgetWithText(ListTile, 'Visão geral'));
      await assentar(tester);
      expect(find.text('Visão Geral do Personagem'), findsOneWidget);
    });
  }

  testWidgets('abaixo de 900px continua o menu de celular', (tester) async {
    await usarTela(tester, const Size(899, 800));
    await tester.pumpWidget(FabricaHerois());
    await assentar(tester);
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);
    expect(find.text('Visão geral'), findsNothing);
  });

  testWidgets('no computador o resumo do menu acompanha a ficha',
      (tester) async {
    await usarTela(tester, const Size(1440, 900));
    await tester.pumpWidget(FabricaHerois());
    await assentar(tester);

    await tester.tap(find.widgetWithText(ListTile, 'Habilidades'));
    await assentar(tester);
    await tester.enterText(find.byType(TextField).first, '4');
    // O auto-salvar confere a ficha a cada 3 segundos
    await tester.pump(const Duration(seconds: 4));
    await assentar(tester);

    expect(find.text('8 / 150'), findsOneWidget);
  });

  // Efeitos com blocos diferentes no editor
  const Map<String, (String, String)> efeitos = {
    'Aflição': ('E001', 'EfeitoAflicao'),
    'Dano': ('E013', 'EfeitoDano'),
    'Enfraquecer': ('E016', 'EfeitoOfensivo'),
    'Perícia Aumentada': ('PB04', 'EfeitoBonus'),
    'Criar': ('E011', 'EfeitoOfensivo'),
  };

  Future<void> abrirPoderes(WidgetTester tester) async {
    await tester.pumpWidget(FabricaHerois());
    await assentar(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Poderes'));
    await assentar(tester);
  }

  for (final Size tamanho in const [Size(1440, 900), Size(900, 700)]) {
    testWidgets('editor de poderes cabe em ${tamanho.width.toInt()}px',
        (tester) async {
      await usarTela(tester, tamanho);
      await tester.runAsync(() async {
        for (final e in efeitos.entries) {
          await personagem.poderes.novoPoder(e.key, e.value.$1, e.value.$2);
        }
      });
      await abrirPoderes(tester);
      expect(tester.takeException(), isNull);

      for (final String nome in efeitos.keys) {
        await tester.ensureVisible(find.text(nome));
        await tester.pumpAndSettle();
        await tester.tap(find.text(nome));
        await assentar(tester);
        expect(tester.takeException(), isNull, reason: nome);
        expect(find.text('Edição do Poder'), findsOneWidget, reason: nome);
        expect(find.text('Extras e falhas'), findsOneWidget, reason: nome);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await assentar(tester);
        expect(tester.takeException(), isNull, reason: nome);
      }
    });
  }

  testWidgets('sair do editor pelo menu guarda a edição', (tester) async {
    await usarTela(tester, const Size(1440, 900));
    await tester.runAsync(
        () => personagem.poderes.novoPoder('Raio', 'E013', 'EfeitoDano'));
    await abrirPoderes(tester);
    await tester.tap(find.text('Raio'));
    await assentar(tester);
    await tester.enterText(find.byKey(const Key('graduacaoPoder')), '7');
    await tester.pump();

    await tester.tap(find.widgetWithText(ListTile, 'Defesas'));
    await assentar(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Edição do Poder'), findsNothing);
    expect(find.widgetWithText(AppBar, 'Defesas'), findsOneWidget);
    expect(personagem.poderes.poderesLista.single["graduacao"], 7);
  });

  testWidgets('sair pelo menu guarda também o poder dentro de um pacote',
      (tester) async {
    await usarTela(tester, const Size(1440, 900));
    await tester.runAsync(
        () => personagem.poderes.novoPoder('Raio', 'E013', 'EfeitoDano'));
    final Map raio = personagem.poderes.poderesLista.removeLast();
    personagem.poderes.poderesLista.add({
      "nome": "Armadura",
      "efeito": "Removível",
      "tipo": "R",
      "removivel": 1,
      "class": "PacotesEfeitos",
      "idCriacao": "A1",
      "efeitos": [raio],
    });
    await abrirPoderes(tester);
    await tester.tap(find.text('Removível: Armadura'));
    await assentar(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Raio'));
    await assentar(tester);
    await tester.enterText(find.byKey(const Key('graduacaoPoder')), '7');
    await tester.pump();

    // Clicar na própria seção volta para a lista
    await tester.tap(find.widgetWithText(ListTile, 'Poderes'));
    await assentar(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Removível: Armadura'), findsOneWidget);
    final Map pacote = personagem.poderes.poderesLista.single;
    expect(pacote["efeitos"].single["graduacao"], 7);
  });

  testWidgets('Resistido aceita texto em efeito ofensivo que não é Aflição',
      (tester) async {
    await usarTela(tester, const Size(1440, 900));
    await tester.runAsync(() =>
        personagem.poderes.novoPoder('Dreno', 'E016', 'EfeitoOfensivo'));
    await abrirPoderes(tester);
    await tester.tap(find.text('Dreno'));
    await assentar(tester);
    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextField && w.decoration?.hintText == 'Resistido'),
        'Fortitude');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await assentar(tester);
    expect(personagem.poderes.poderesLista.single["resistido"][0], 'Fortitude');
  });
}
