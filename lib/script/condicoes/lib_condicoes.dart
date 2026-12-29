/*
  Condições do personagem durante o jogo: dano sofrido e aflições sofridas.

  Valem só para a sessão de jogo: ficam na memória, junto da ficha aberta, e
  NÃO entram em Ficha.returnObjJson() (nem no aparelho, nem no zip).

  Dano (M&M 3e): cada ferimento dá -1 cumulativo na Resistência. Tonto,
  Abatido, Incapacitado e Moribundo são marcados à mão, conforme a falha no
  teste, e não alteram a síntese.

  Aflição: as condições vêm de assets/condicoes.json. Campos de cada item:
    ID         identificador (C001...)
    nome       texto do botão
    desc       true abre um campo livre (ex.: "Prejudicado: poder"); só texto
    afeta      alvos na ficha: classe, ID do alvo e efeito (metade ou zero).
               Por enquanto só a classe Defesa é aplicada
    grau       graus em que aparece no popup; vazio = não é de aflição
    sobrepoem  IDs das condições que sobrepõem esta: com uma delas ativa,
               esta deixa de valer
    espec      descrição
*/

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Condicao {
  static const int grauMaximo = 3;

  late final String id;
  late final String nome;
  late final bool desc;
  late final List<Map> afeta;
  late final List<int> grau;
  late final List<String> sobrepoem;
  late final String espec;

  Condicao.fromJson(Map obj) {
    id = obj["ID"];
    nome = obj["nome"];
    desc = obj["desc"] == true;
    afeta = List<Map>.from(obj["afeta"] ?? []);
    grau = List<int>.from(obj["grau"] ?? []);
    sobrepoem = List<String>.from(obj["sobrepoem"] ?? []);
    espec = obj["espec"];
  }

  //; Catálogo de condições (assets/condicoes.json)
  static List<Condicao> catalogo = [];

  static Future<void> carregarCatalogo() async {
    if (catalogo.isNotEmpty) return;
    final List lista =
        jsonDecode(await rootBundle.loadString('assets/condicoes.json'));
    catalogo = [for (Map obj in lista) Condicao.fromJson(obj)];
  }

  static Condicao? porId(String id) {
    for (Condicao c in catalogo) {
      if (c.id == id) return c;
    }
    return null;
  }

  static List<Condicao> doGrau(int grau) =>
      catalogo.where((c) => c.grau.contains(grau)).toList();
}

class AflicaoSofrida {
  String nome;
  // IDs das condições selecionadas: todas estão sendo sofridas
  final Set<String> condicoes;
  // Texto livre por ID, para as condições com "desc"
  final Map<String, String> descricoes;

  AflicaoSofrida(
      {this.nome = '',
      this.condicoes = const {},
      this.descricoes = const {}});

  /// Condições sofridas, na ordem do catálogo.
  List<Condicao> get ativas =>
      Condicao.catalogo.where((c) => condicoes.contains(c.id)).toList();

  /// Nome da condição, com a descrição se houver.
  String texto(Condicao c) {
    final String descricao = c.desc ? (descricoes[c.id] ?? '').trim() : '';
    return descricao.isEmpty ? c.nome : '${c.nome}: $descricao';
  }
}

class ManipulaCondicoes {
  int _ferimentos = 0;
  bool tonto = false;
  bool abatido = false;
  bool incapacitado = false;
  bool moribundo = false;
  final List<AflicaoSofrida> aflicoes = [];

  int get ferimentos => _ferimentos;
  set ferimentos(int valor) => _ferimentos = valor < 0 ? 0 : valor;

  bool get temDano =>
      _ferimentos > 0 || tonto || abatido || incapacitado || moribundo;
  bool get vazio => !temDano && aflicoes.isEmpty;

  /// Resistência com a penalidade dos ferimentos (-1 cada).
  int resistenciaAtual(int resistencia) => resistencia - _ferimentos;

  /// Condição que não vale porque outra ativa, de qualquer aflição, a
  /// sobrepõe.
  bool sobreposta(Condicao condicao) => aflicoes.any(
      (a) => a.ativas.any((c) => condicao.sobrepoem.contains(c.id)));

  /// Defesa [id] com as condições em vigor. Vale o efeito mais grave (não se
  /// somam). A metade arredonda para cima; um total já zerado ou negativo não
  /// melhora.
  int defesaAtual(String id, int total) {
    if (total <= 0) return total;
    final Set efeitos = {
      for (AflicaoSofrida a in aflicoes)
        for (Condicao c in a.ativas)
          if (!sobreposta(c))
            for (Map alvo in c.afeta)
              if (alvo["classe"] == "Defesa" && alvo["ID"] == id)
                alvo["efeito"],
    };
    if (efeitos.contains("zero")) return 0;
    if (efeitos.contains("metade")) return (total + 1) ~/ 2;
    return total;
  }

  void limparDano() {
    _ferimentos = 0;
    tonto = abatido = incapacitado = moribundo = false;
  }

  void limpar() {
    limparDano();
    aflicoes.clear();
  }
}
