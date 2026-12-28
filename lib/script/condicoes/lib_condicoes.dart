/*
  Condições do personagem durante o jogo: dano sofrido e aflições sofridas.

  Valem só para a sessão de jogo: ficam na memória, junto da ficha aberta, e
  NÃO entram em Ficha.returnObjJson() (nem no aparelho, nem no zip).

  Dano (M&M 3e): cada ferimento dá -1 cumulativo na Resistência. Tonto,
  Abatido e Incapacitado são marcados à mão, conforme a falha no teste.
*/
class AflicaoSofrida {
  static const int grauMaximo = 3;

  String nome;
  int _grau = 1;
  // Condição de cada grau (1º, 2º e 3º); vazia se não informada
  final List<String> condicoes;

  AflicaoSofrida({this.nome = '', int grau = 1, List<String>? condicoes})
      : condicoes = List.generate(grauMaximo,
            (i) => i < (condicoes?.length ?? 0) ? condicoes![i].trim() : '') {
    this.grau = grau;
  }

  int get grau => _grau;
  set grau(int valor) => _grau = valor.clamp(1, grauMaximo);

  /// Condição em vigor no grau atual ('' se não informada).
  String get condicaoAtual => condicoes[_grau - 1];
}

class ManipulaCondicoes {
  int _ferimentos = 0;
  bool tonto = false;
  bool abatido = false;
  bool incapacitado = false;
  final List<AflicaoSofrida> aflicoes = [];

  int get ferimentos => _ferimentos;
  set ferimentos(int valor) => _ferimentos = valor < 0 ? 0 : valor;

  bool get temDano => _ferimentos > 0 || tonto || abatido || incapacitado;
  bool get vazio => !temDano && aflicoes.isEmpty;

  /// Resistência com a penalidade dos ferimentos (-1 cada).
  int resistenciaAtual(int resistencia) => resistencia - _ferimentos;

  void limparDano() {
    _ferimentos = 0;
    tonto = abatido = incapacitado = false;
  }

  void limpar() {
    limparDano();
    aflicoes.clear();
  }
}
