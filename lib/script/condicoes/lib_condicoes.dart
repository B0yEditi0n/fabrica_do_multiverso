/*
  Condições do personagem durante o jogo: dano sofrido e aflições sofridas.

  Valem só para a sessão de jogo: ficam na memória, junto da ficha aberta, e
  NÃO entram em Ficha.returnObjJson() (nem no aparelho, nem no zip).

  Dano (M&M 3e): cada ferimento dá -1 cumulativo na Resistência. Tonto,
  Abatido e Incapacitado são marcados à mão, conforme a falha no teste.

  Aflição: a condição de cada grau vem do catálogo Condicao.todas. Só as que
  mexem nas defesas ativas (Esquiva e Aparar) alteram a síntese da ficha.
*/

/// O que a condição faz com as defesas ativas, da mais leve à mais grave.
enum EfeitoDefesa { nenhum, metade, zero }

class Condicao {
  final String nome;
  final String resumo;
  final EfeitoDefesa defesa;

  const Condicao(this.nome, this.resumo, [this.defesa = EfeitoDefesa.nenhum]);

  /// Condições que abrem um campo livre para dizer a que se aplicam
  /// (ex.: "Prejudicado: poder"). É só texto: não altera a ficha.
  static const Set<String> comDescricao = {'Prejudicado'};

  /// Condições básicas e combinadas do M&M 3e, em ordem alfabética.
  /// "Normal" fica de fora: equivale a não ter condição.
  /// Prejudicado, Desabilitado e as combinadas com elas ainda não aplicam a
  /// penalidade de testes na síntese. Incapacitado e Moribundo também não a
  /// alteram, embora incluam Indefeso na regra.
  static const List<Condicao> todas = [
    Condicao('Abatido', 'Tonto e Impedido.'),
    Condicao('Adormecido', 'Indefeso, Atordoado e Desatento.',
        EfeitoDefesa.zero),
    Condicao('Amarrado', 'Indefeso, Imóvel e Prejudicado.', EfeitoDefesa.zero),
    Condicao('Atordoado', 'Não pode realizar nenhuma ação.'),
    Condicao('Caído',
        'Impedido; -5 nos ataques corpo a corpo. Quem o ataca tem +5 de perto e -5 à distância.'),
    Condicao('Cego', 'Impedido, Vulnerável e Desatento para a visão.',
        EfeitoDefesa.metade),
    Condicao('Compelido',
        'Só ações livres e uma ação padrão por turno, escolhida por outro.'),
    Condicao('Controlado', 'Outro personagem decide todas as suas ações.'),
    Condicao('Debilitado', 'Uma ou mais habilidades abaixo de -5.'),
    Condicao('Desabilitado', '-5 nos testes.'),
    Condicao('Desatento',
        'Não percebe o ambiente: sem testes de Percepção ou de interação.'),
    Condicao('Enfraquecido', 'Perdeu pontos de uma característica.'),
    Condicao('Exausto', 'Prejudicado e Impedido.'),
    Condicao('Fatigado', 'Impedido. Recupera-se com uma hora de descanso.'),
    Condicao('Imóvel', 'Não pode sair do lugar, mas pode agir.'),
    Condicao('Impedido', 'Metade do deslocamento (-1 graduação).'),
    Condicao('Incapacitado', 'Indefeso, Atordoado e Desatento.'),
    Condicao('Indefeso',
        'Esquiva e Aparar em 0. Acertos em testes normais são críticos.',
        EfeitoDefesa.zero),
    Condicao('Moribundo',
        'Incapacitado e à beira da morte: Fortitude CD 15 a cada rodada.'),
    Condicao('Paralisado', 'Indefeso, Imóvel e só pode agir mentalmente.',
        EfeitoDefesa.zero),
    Condicao('Prejudicado', '-2 nos testes.'),
    Condicao('Restrito', 'Impedido (ou Imóvel, se preso a algo) e Vulnerável.',
        EfeitoDefesa.metade),
    Condicao('Surdo', 'Não ouve; pode ser surpreendido.'),
    Condicao('Surpreso', 'Atordoado e Vulnerável.', EfeitoDefesa.metade),
    Condicao('Tonto', 'Só ações livres e uma ação padrão por turno.'),
    Condicao('Transe',
        'Atordoado, atento só ao efeito. Uma ameaça óbvia quebra o transe.'),
    Condicao('Transformado', 'Características alteradas por um efeito.'),
    Condicao('Vulnerável', 'Esquiva e Aparar pela metade.',
        EfeitoDefesa.metade),
  ];

  static Condicao? porNome(String nome) {
    for (Condicao c in todas) {
      if (c.nome == nome) return c;
    }
    return null;
  }
}

class AflicaoSofrida {
  static const int grauMaximo = 3;

  String nome;
  int _grau = 1;
  // Condição de cada grau (1º, 2º e 3º); vazia se não informada
  final List<String> condicoes;
  // Texto livre de cada grau, usado pelas condições de Condicao.comDescricao
  final List<String> descricoes;

  AflicaoSofrida(
      {this.nome = '',
      int grau = 1,
      List<String>? condicoes,
      List<String>? descricoes})
      : condicoes = _porGrau(condicoes),
        descricoes = _porGrau(descricoes) {
    this.grau = grau;
  }

  static List<String> _porGrau(List<String>? textos) => List.generate(
      grauMaximo, (i) => i < (textos?.length ?? 0) ? textos![i].trim() : '');

  int get grau => _grau;
  set grau(int valor) => _grau = valor.clamp(1, grauMaximo);

  /// Condição em vigor no grau atual ('' se não informada).
  String get condicaoAtual => condicoes[_grau - 1];

  /// Condição em vigor para exibir, com a descrição se houver.
  String get textoAtual {
    final String descricao = descricoes[_grau - 1];
    return descricao.isEmpty || !Condicao.comDescricao.contains(condicaoAtual)
        ? condicaoAtual
        : '$condicaoAtual: $descricao';
  }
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

  /// Efeito mais grave entre as aflições em vigor (Indefeso substitui
  /// Vulnerável; não se somam).
  EfeitoDefesa get efeitoDefesa {
    EfeitoDefesa pior = EfeitoDefesa.nenhum;
    for (AflicaoSofrida a in aflicoes) {
      EfeitoDefesa e =
          Condicao.porNome(a.condicaoAtual)?.defesa ?? EfeitoDefesa.nenhum;
      if (e.index > pior.index) pior = e;
    }
    return pior;
  }

  /// Esquiva ou Aparar com as condições em vigor. A metade arredonda para
  /// cima; um total já zerado ou negativo não melhora.
  int defesaAtivaAtual(int total) {
    if (total <= 0) return total;
    return switch (efeitoDefesa) {
      EfeitoDefesa.nenhum => total,
      EfeitoDefesa.metade => (total + 1) ~/ 2,
      EfeitoDefesa.zero => 0,
    };
  }

  void limparDano() {
    _ferimentos = 0;
    tonto = abatido = incapacitado = false;
  }

  void limpar() {
    limparDano();
    aflicoes.clear();
  }
}
