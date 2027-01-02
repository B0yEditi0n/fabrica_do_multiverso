// Ponte entre o cli-anything-fabrica e o motor de regras do aplicativo.
//
// Rodado com `flutter test` dentro do projeto fabrica_do_multiverso, para que
// os cálculos usem o mesmo código (lib/script) e os mesmos catálogos (assets)
// do aplicativo. Nada de regra é reimplementado em Python.
//
// Entrada: variável de ambiente FABRICA_CLI_REQ com o caminho de um JSON
//   {"op": "...", "ficha": {...}, ...parâmetros}
// Saída: o JSON de resposta é gravado em req["saida"].
//   {"ok": true, ...} ou {"ok": false, "erro": "..."}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/screens/components/printer.dart';
import 'package:fabrica_do_multiverso/script/defesas/lib_defesas.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/habilidades/lib_habilidades.dart';
import 'package:fabrica_do_multiverso/script/importacao/importa_poder_supremo.dart';
import 'package:fabrica_do_multiverso/script/pericias/lib_pericias.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';
import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';
import 'package:fabrica_do_multiverso/script/vantagens/lib_vantagens.dart';

Future<void> _carregaFicha(Map? ficha) async {
  personagem = Ficha();
  await personagem.init();
  if (ficha != null && ficha.isNotEmpty) {
    // Cópia profunda: o motor altera os mapas no lugar
    await personagem.reInit(jsonDecode(jsonEncode(ficha)));
  }
}

Map _fichaAtual() => jsonDecode(jsonEncode(personagem.returnObjJson()));

Map _analise() {
  List habilidades = personagem.habilidades.listHab.map((h) {
    Habilidade o = Habilidade();
    o.initObject(h);
    return {
      "id": h["id"],
      "nome": h["nome"],
      "valor": h["valor"],
      "total": o.valorTotal(),
      "ausente": h["ausente"] ?? false,
    };
  }).toList();

  List defesas = personagem.defesas.listaDefesas.map((d) {
    int total = d["id"] == "D004"
        ? Resistencia().init(d).bonusTotal()
        : Defesa().init(d).bonusTotal();
    return {"id": d["id"], "nome": d["nome"], "valor": d["valor"], "total": total};
  }).toList();

  List pericias = personagem.pericias.ListaPercias.map((p) {
    Pericia o = Pericia();
    o.init(p);
    return {
      "id": p["id"],
      "nome": p["nome"],
      "idHab": p["idHab"],
      "valor": p["valor"],
      "total": o.bonusTotal(),
    };
  }).toList();

  return {
    "nome": personagem.nomePersonagem,
    "np": personagem.np,
    "npAtual": personagem.npAtual,
    "iniciativa": personagem.iniciativa(),
    "pontos": personagem.resumoPontos(),
    "erros": ValidaNpPersonagem().validacaoGeral(),
    "habilidades": habilidades,
    "defesas": defesas,
    "pericias": pericias,
  };
}

Map _modificadorCatalogo(String id) {
  Map grupos =
      jsonDecode(File('assets/poderes/modificadores.json').readAsStringSync());
  for (List grupo in grupos.values) {
    for (Map m in grupo) {
      if (m["m_id"] == id) return Map.from(m);
    }
  }
  List efeitos =
      jsonDecode(File('assets/poderes/efeitos.json').readAsStringSync());
  for (Map e in efeitos) {
    for (Map m in (e["modificadores"] ?? [])) {
      if (m["m_id"] == id) return Map.from(m);
    }
  }
  throw StateError('Modificador "$id" não está no catálogo');
}

Future<Map> _executa(Map req) async {
  String op = req["op"];
  switch (op) {
    case "nova":
      await _carregaFicha(null);
      personagem.nomePersonagem = (req["nome"] ?? "").toString();
      if (req["np"] != null) personagem.np = req["np"];
      return {"ficha": _fichaAtual()};

    case "normalizar":
      await _carregaFicha(req["ficha"]);
      return {"ficha": _fichaAtual()};

    case "analisar":
      await _carregaFicha(req["ficha"]);
      return {"analise": _analise()};

    case "poder-novo":
      await _carregaFicha(req["ficha"]);
      List catalogo =
          jsonDecode(File('assets/poderes/efeitos.json').readAsStringSync());
      Map? base = catalogo.cast<Map?>().firstWhere(
          (e) => e!["e_id"] == req["efeito"],
          orElse: () => null);
      if (base == null) throw StateError('Efeito "${req["efeito"]}" não existe');
      Efeito poder = Efeito.porClasse(base["class"]);
      await poder.instanciarMetodo(
          (req["nome"] ?? base["efeito"]).toString(), base["e_id"]);
      poder.setGrad(req["graduacao"] ?? 1);
      // Opções (Imunidade, Sentidos, Ambiente…): definem graduação ou custo
      List opcoes = req["opcoes"] ?? [];
      if (opcoes.isNotEmpty && poder is! EfeitoEscolha) {
        throw StateError('${base["efeito"]} não tem opções');
      }
      for (Map o in opcoes) {
        Map? opt = (base["opt"] as List? ?? []).cast<Map?>().firstWhere(
            (x) => x!["ID"] == o["id"],
            orElse: () => null);
        if (opt == null) {
          throw StateError('Opção "${o["id"]}" não existe em ${base["efeito"]}');
        }
        (poder as EfeitoEscolha).addOpt(Map.from(opt));
        if (o["texto"] != null) poder.setOptDesc(o["id"], o["texto"]);
      }
      for (Map m in (req["modificadores"] ?? [])) {
        Map mod = _modificadorCatalogo(m["m_id"]);
        mod["grad"] = m["grad"] ?? 1;
        if (m["desc"] != null) mod["text_desc"] = m["desc"];
        poder.addModificador(mod);
      }
      if (req["descricao"] != null) poder.desc = req["descricao"].toString();
      Map obj = poder.retornaObj();
      personagem.poderes.poderesLista.add(obj);
      return {"ficha": _fichaAtual(), "poder": jsonDecode(jsonEncode(obj))};

    case "poder-graduacao":
      await _carregaFicha(req["ficha"]);
      List lista = personagem.poderes.poderesLista;
      int i = lista.indexWhere((p) => p["idCriacao"] == req["idCriacao"]);
      if (i < 0) throw StateError('Poder "${req["idCriacao"]}" não encontrado');
      Efeito poder = Efeito.doMapa(lista[i]);
      poder.setGrad(req["graduacao"]);
      Map novo = {...lista[i], ...poder.retornaObj()};
      lista[i] = novo;
      return {"ficha": _fichaAtual(), "poder": jsonDecode(jsonEncode(novo))};

    case "vantagem-nova":
      await _carregaFicha(req["ficha"]);
      List catalogo = jsonDecode(File('assets/vantagens.json').readAsStringSync());
      Map? base = catalogo.cast<Map?>().firstWhere(
          (v) => v!["id"] == req["id"],
          orElse: () => null);
      if (base == null) throw StateError('Vantagem "${req["id"]}" não existe');
      Map entrada = Map.from(base);
      Vantagem v = Vantagem().init(entrada);
      entrada["graduacao"] =
          v.graduado ? v.limitaGraduacao(req["graduacao"] ?? 1) : 1;
      entrada["txtDec"] = (req["texto"] ?? "").toString();
      Map obj = Vantagem().init(entrada).returnObj();
      personagem.vantagens.listaVantagens.add(obj);
      return {"ficha": _fichaAtual(), "vantagem": jsonDecode(jsonEncode(obj))};

    case "pdf":
      await _carregaFicha(req["ficha"]);
      TemaFicha tema = TemaFicha.presets[req["tema"] ?? "Padrão"] ??
          TemaFicha.padrao;
      Uint8List img = req["imagem"] != null && req["imagem"] != ""
          ? File(req["imagem"]).readAsBytesSync()
          : Uint8List(0);
      Uint8List bytes = await Printer.gerarBytes(img, tema: tema);
      File(req["destino"]).writeAsBytesSync(bytes);
      return {"destino": req["destino"], "bytes": bytes.length};

    case "importar-poder-supremo":
      Map portfolio = jsonDecode(File(req["arquivo"]).readAsStringSync());
      if (!PoderSupremo.reconhece(portfolio)) {
        throw StateError("O arquivo não é um portfólio do Poder Supremo");
      }
      String? recusa = PoderSupremo.motivoRecusa(portfolio);
      if (recusa != null) throw StateError(recusa);
      await _carregaFicha(null);
      ResultadoImportacao r =
          await PoderSupremo.converter(portfolio, req["indice"] ?? 0);
      String? imagem;
      if (r.imagem.isNotEmpty && req["imagem_destino"] != null) {
        File(req["imagem_destino"]).writeAsBytesSync(r.imagem);
        imagem = req["imagem_destino"];
      }
      return {
        "ficha": jsonDecode(jsonEncode(r.ficha)),
        "avisos": r.avisos,
        "personagens": PoderSupremo.nomesPersonagens(portfolio),
        "imagem": imagem,
      };

    case "temas":
      return {"temas": TemaFicha.presets.keys.toList()};
  }
  throw StateError('Operação desconhecida: $op');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cli-anything-fabrica', () async {
    String? caminho = Platform.environment["FABRICA_CLI_REQ"];
    if (caminho == null) {
      markTestSkipped("FABRICA_CLI_REQ ausente");
      return;
    }
    Map req = jsonDecode(File(caminho).readAsStringSync());
    Map resposta;
    try {
      resposta = {"ok": true, ...await _executa(req)};
    } catch (e, st) {
      resposta = {"ok": false, "erro": e.toString(), "stack": st.toString()};
    }
    File(req["saida"]).writeAsStringSync(jsonEncode(resposta));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
