// Progressão: XP (Pontos de Poder) e NP ganhos ao fim de cada sessão.

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/main.dart';
import 'package:fabrica_do_multiverso/screens/progressao/ScreenProgressao.dart';
import 'package:fabrica_do_multiverso/script/armazenamento.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/importacao/importa_poder_supremo.dart';
import 'package:fabrica_do_multiverso/script/progressao/lib_progressao.dart';

Map sessao(int pp, {int np = 0, bool ativo = true, String data = "2026-12-01"}) =>
    {"titulo": "S", "data": data, "descricao": "", "ativo": ativo, "pp": pp, "np": np};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    personagem = Ficha();
    await personagem.init();
  });

  group('Motor da Progressão', () {
    test('ficha nova não tem sessões nem ganhos', () {
      expect(personagem.progressao.registros, isEmpty);
      expect(personagem.npAtual, personagem.np);
      expect(personagem.resumoPontos()["progressao"], 0);
    });

    test('só sessões ativas somam XP e NP', () {
      ManipulaProgressao p = personagem.progressao;
      p.adicionar(sessao(5, np: 1));
      p.adicionar(sessao(3));
      p.adicionar(sessao(10, np: 2, ativo: false));
      expect(p.ppGanhos(), 8);
      expect(p.npGanhos(), 1);
    });

    test('valores ficam entre 0 e 100 e a descrição em 500 caracteres', () {
      Map r = personagem.progressao
          .adicionar({"pp": 250, "np": -3, "descricao": "x" * 600});
      expect(r["pp"], 100);
      expect(r["np"], 0);
      expect((r["descricao"] as String).length, 500);
      expect(r["ativo"], true);
    });

    test('novo registro vem datado de hoje e com id único', () {
      ManipulaProgressao p = personagem.progressao;
      Map a = p.adicionar();
      Map b = p.adicionar();
      expect(a["id"], isNot(b["id"]));
      expect(a["data"], ManipulaProgressao.dataHoje());
      expect(ManipulaProgressao.dataHoje(DateTime(2026, 3, 7)), "2026-03-07");
    });

    test('atualizar e remover pelo id', () {
      ManipulaProgressao p = personagem.progressao;
      Map r = p.adicionar(sessao(2));
      expect(p.atualizar({...r, "pp": 7}), true);
      expect(p.ppGanhos(), 7);
      expect(p.atualizar({"id": -1}), false);
      p.remover(r["id"]);
      expect(p.registros, isEmpty);
    });
  });

  group('Efeito na ficha', () {
    test('XP soma no disponível; NP ganho não concede pontos', () {
      personagem.np = 10;
      personagem.progressao.adicionar(sessao(6, np: 1));
      Map<String, int> r = personagem.resumoPontos();
      expect(r["disponivelBase"], 150);
      expect(r["progressao"], 6);
      expect(r["disponivel"], 156);
      expect(personagem.npAtual, 11);
    });

    test('limites de NP usam o NP atual', () {
      personagem.np = 1;
      personagem.incluirDesarmado = false;
      personagem.incluirArremesso = false;
      // Esquiva 4 + Resistência 0 estoura 2 x NP 1, mas não 2 x NP 2
      personagem.defesas.returnId("D001")["valor"] = 4;
      int limites() => ValidaNpPersonagem()
          .validacaoGeral()
          .where((e) => "${e["msg"]}".contains("Resistência"))
          .length;
      expect(limites(), greaterThan(0));

      personagem.progressao.adicionar(sessao(0, np: 1));
      expect(limites(), 0);
    });

    test('XP evita o erro de orçamento estourado', () {
      personagem.np = 1;
      personagem.incluirDesarmado = false;
      personagem.incluirArremesso = false;
      personagem.habilidades.getItem("FOR")["valor"] = 10; // 20 > 15
      int orcamento() => ValidaNpPersonagem()
          .validacaoGeral()
          .where((e) => e["tipo"] == "T")
          .length;
      expect(orcamento(), 1);
      personagem.progressao.adicionar(sessao(5));
      expect(orcamento(), 0);
    });
  });

  group('Persistência', () {
    test('ida e volta pelo JSON mantém as sessões', () async {
      personagem.nomePersonagem = "Herói";
      personagem.progressao.adicionar(sessao(4, np: 1));
      personagem.progressao.adicionar(sessao(2, ativo: false));
      Map salvo = jsonDecode(json.encode(personagem.returnObjJson()));

      Ficha outra = Ficha();
      await outra.init();
      await outra.reInit(salvo);
      expect(outra.progressao.registros.length, 2);
      expect(outra.progressao.ppGanhos(), 4);
      expect(outra.npAtual, outra.np + 1);
    });

    test('ficha antiga sem "progressao" abre sem sessões', () async {
      Map salvo = jsonDecode(json.encode(personagem.returnObjJson()));
      salvo.remove("progressao");
      Ficha outra = Ficha();
      await outra.init();
      await outra.reInit(salvo);
      expect(outra.progressao.registros, isEmpty);
    });

    test('registros sem id recebem ids distintos', () {
      ManipulaProgressao p = ManipulaProgressao();
      p.reInit([sessao(1), sessao(2), "lixo"]);
      expect(p.registros.length, 2);
      expect(p.registros[0]["id"], isNot(p.registros[1]["id"]));
    });

    test('ficha só com sessões é gravada no aparelho', () async {
      Directory pasta = await Directory.systemTemp.createTemp('fabrica_prog_');
      Armazenamento.pastaTeste = pasta;
      try {
        personagem.progressao.adicionar(sessao(1));
        expect(await Armazenamento.salvar(personagem), true);
      } finally {
        Armazenamento.pastaTeste = null;
        await pasta.delete(recursive: true);
      }
    });
  });

  test('importação do Poder Supremo traz o diário de progressão', () async {
    CatalogosFabrica catalogos = await CatalogosFabrica.carregar();
    Map portfolio = {
      "characters": [
        {
          "id": 1,
          "name": "Veterano",
          "powerLevel": 10,
          "powers": [],
          "journals": [
            {
              "id": 1,
              "title": "Sessão 1",
              "description": "Venceu o vilão",
              "active": true,
              "powerLevel": 1,
              "powerPoints": 15,
              "date": "2026-11-20"
            },
            {
              "id": 2,
              "title": "Sessão 2",
              "description": "",
              "active": false,
              "powerLevel": 0,
              "powerPoints": 3,
              "date": "2026-11-27"
            },
          ],
        }
      ],
    };
    ResultadoImportacao r =
        PoderSupremo.converterComCatalogos(portfolio, 0, catalogos);
    personagem = Ficha();
    await personagem.init();
    await personagem.reInit(jsonDecode(json.encode(r.ficha)));
    PoderSupremo.finalizar();

    expect(personagem.progressao.registros.length, 2);
    expect(personagem.progressao.registros.first["titulo"], "Sessão 1");
    expect(personagem.progressao.ppGanhos(), 15);
    expect(personagem.npAtual, 11);
  });

  group('Telas', () {
    late Directory pasta;

    setUp(() async {
      pasta = await Directory.systemTemp.createTemp('fabrica_prog_tela_');
      Armazenamento.pastaTeste = pasta;
    });

    tearDown(() async {
      Armazenamento.pastaTeste = null;
      if (await pasta.exists()) await pasta.delete(recursive: true);
    });

    testWidgets('adicionar sessão pela tela soma o XP', (tester) async {
      personagem.np = 10;
      await tester.pumpWidget(const MaterialApp(home: ScreenProgressao()));
      expect(find.textContaining('Nenhuma sessão registrada'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('sessaoTitulo')), 'Sessão 1');
      await tester.enterText(find.byKey(const Key('sessaoXp')), '8');
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(personagem.progressao.ppGanhos(), 8);
      expect(find.text('Sessão 1'), findsOneWidget);
      expect(
          find.text('Seu herói começou no NP 10 e agora está no NP 10 '
              'com 158 Pontos de Poder.'),
          findsOneWidget);
    });

    testWidgets('desligar a sessão tira o XP da ficha', (tester) async {
      personagem.progressao.adicionar(sessao(5));
      await tester.pumpWidget(const MaterialApp(home: ScreenProgressao()));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(personagem.progressao.ppGanhos(), 0);
      expect(find.textContaining('(inativa)'), findsOneWidget);
    });

    testWidgets('tela inicial mostra o XP no orçamento', (tester) async {
      personagem.np = 10;
      personagem.progressao.adicionar(sessao(6, np: 1));
      await tester.pumpWidget(FabricaHerois());
      await tester.pump();

      expect(find.text('Pontos de poder: 0 / 156'), findsOneWidget);
      expect(find.text('NP 10 → NP 11'), findsOneWidget);
      expect(find.text('Progressão (XP)'), findsOneWidget);
    });
  });
}
