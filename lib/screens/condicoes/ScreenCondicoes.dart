import 'dart:typed_data';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/screens/components/printer.dart';
import 'package:fabrica_do_multiverso/script/condicoes/lib_condicoes.dart';
import 'package:fabrica_do_multiverso/script/defesas/lib_defesas.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/habilidades/lib_habilidades.dart';
import 'package:fabrica_do_multiverso/script/ofensiva/lib_ofensiva.dart';
import 'package:fabrica_do_multiverso/script/pericias/lib_pericias.dart';

/// Condições: contadores de dano e aflição para usar durante o jogo, com a
/// síntese da ficha (somente leitura) ao lado.
class ScreenCondicoes extends StatefulWidget {
  final Uint8List? imagem; // imagem do personagem, guardada na tela inicial

  const ScreenCondicoes({super.key, this.imagem});

  @override
  State<ScreenCondicoes> createState() => _ScreenCondicoesState();
}

class _ScreenCondicoesState extends State<ScreenCondicoes> {
  ManipulaCondicoes get _cond => personagem.condicoes;

  Future<void> _adicionarAflicao() async {
    AflicaoSofrida? nova =
        await abrirPopup<AflicaoSofrida>(context, const PopUpAflicao());
    if (nova == null || !mounted) return;
    setState(() => _cond.aflicoes.add(nova));
  }

  Future<void> _editarAflicao(AflicaoSofrida atual) async {
    AflicaoSofrida? nova = await abrirPopup<AflicaoSofrida>(
        context, PopUpAflicao(aflicao: atual));
    if (nova == null || !mounted) return;
    final int i = _cond.aflicoes.indexOf(atual);
    if (i >= 0) setState(() => _cond.aflicoes[i] = nova);
  }

  Widget _cartao(String titulo, List<Widget> filhos, {Widget? acao}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text(titulo,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (acao != null) acao,
            ]),
            const SizedBox(height: 8),
            ...filhos,
          ],
        ),
      ),
    );
  }

  /// Botões - e + com o valor no meio. null desliga o botão.
  Widget _contador({
    required String valor,
    required String dicaMenos,
    required String dicaMais,
    required VoidCallback? menos,
    required VoidCallback? mais,
    Key? chave,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: dicaMenos,
          icon: const Icon(Icons.remove),
          onPressed: menos,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64),
          child: Text(valor,
              key: chave,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
        ),
        IconButton.filledTonal(
          tooltip: dicaMais,
          icon: const Icon(Icons.add),
          onPressed: mais,
        ),
      ],
    );
  }

  //# Contadores

  /// [id]: condição do catálogo cuja descrição aparece como dica.
  Widget _marcacao(String rotulo, bool valor, ValueChanged<bool> aoMudar,
      {String id = ''}) {
    return FilterChip(
      label: Text(rotulo),
      tooltip: Condicao.porId(id)?.espec,
      selected: valor,
      selectedColor: Theme.of(context).colorScheme.errorContainer,
      onSelected: (v) => setState(() => aoMudar(v)),
    );
  }

  Widget _dano() {
    final int n = _cond.ferimentos;
    return _cartao(
      'Dano',
      [
        Center(
          child: _contador(
            chave: const Key('ferimentos'),
            valor: '$n',
            dicaMenos: 'Remover ferimento',
            dicaMais: 'Adicionar ferimento',
            menos: n > 0 ? () => setState(() => _cond.ferimentos--) : null,
            mais: () => setState(() => _cond.ferimentos++),
          ),
        ),
        Text(
          n == 0 ? 'Sem ferimentos' : 'Ferimentos (-$n em Resistência)',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            _marcacao('Tonto', _cond.tonto, (v) => _cond.tonto = v,
                id: 'C004'),
            _marcacao('Abatido', _cond.abatido, (v) => _cond.abatido = v),
            _marcacao('Incapacitado', _cond.incapacitado,
                (v) => _cond.incapacitado = v,
                id: 'C017'),
            _marcacao('Moribundo', _cond.moribundo,
                (v) => _cond.moribundo = v,
                id: 'C020'),
          ],
        ),
      ],
      acao: _cond.temDano
          ? IconButton(
              tooltip: 'Zerar dano',
              icon: const Icon(Icons.restart_alt),
              onPressed: () => setState(_cond.limparDano),
            )
          : null,
    );
  }

  /// Condição ativa da aflição; riscada quando outra a sobrepõe.
  List<Widget> _condicao(AflicaoSofrida a, Condicao c) {
    final ColorScheme cores = Theme.of(context).colorScheme;
    if (_cond.sobreposta(c)) {
      return [
        Text(a.texto(c),
            style: TextStyle(
                color: cores.onSurfaceVariant,
                decoration: TextDecoration.lineThrough)),
      ];
    }
    return [
      Text(a.texto(c),
          style: TextStyle(color: cores.error, fontWeight: FontWeight.w600)),
      Text(c.espec),
    ];
  }

  Widget _aflicao(AflicaoSofrida a) {
    final String nome = a.nome.isEmpty ? 'Aflição' : a.nome;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Row(children: [
          Expanded(
            child: Tooltip(
              message: 'Editar $nome',
              child: InkWell(
                onTap: () => _editarAflicao(a),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(nome,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      for (Condicao c in a.ativas) ..._condicao(a, c),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remover $nome',
            icon: const Icon(Icons.delete),
            onPressed: () => setState(() => _cond.aflicoes.remove(a)),
          ),
        ]),
      ],
    );
  }

  Widget _aflicoes() {
    return _cartao(
      'Aflições',
      [
        if (_cond.aflicoes.isEmpty) const Text('Nenhuma aflição ativa.'),
        for (AflicaoSofrida a in _cond.aflicoes) _aflicao(a),
      ],
      acao: IconButton(
        tooltip: 'Adicionar aflição',
        icon: const Icon(Icons.add),
        onPressed: _adicionarAflicao,
      ),
    );
  }

  //# Síntese da ficha (somente leitura)

  Widget _cabecalho() {
    final ColorScheme cores = Theme.of(context).colorScheme;
    final Uint8List? imagem = widget.imagem;
    final String nome = personagem.nomePersonagem.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: cores.primary.withValues(alpha: 0.2),
            foregroundImage: imagem != null && imagem.isNotEmpty
                ? MemoryImage(imagem)
                : null,
            child: Icon(BootstrapIcons.person_fill, color: cores.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome.isEmpty ? 'Personagem sem nome' : nome,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                Text('NP ${personagem.npAtual}'),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _valor(String rotulo, String valor, {bool alerta = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(rotulo)),
        const SizedBox(width: 8),
        Text(valor,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: alerta ? Theme.of(context).colorScheme.error : null)),
      ]),
    );
  }

  Widget _linhaDefesa(Map mapa) {
    final bool ehResistencia = mapa["id"] == "D004";
    final Defesa d = (ehResistencia ? Resistencia() : Defesa()).init(mapa);
    if (d.imune) return _valor(d.nome, 'Imune');
    final int total = d.bonusTotal();
    // Ferimentos reduzem a Resistência; as condições, as defesas listadas no
    // campo "afeta" do catálogo.
    final int atual = _cond.defesaAtual(
        mapa["id"], ehResistencia ? _cond.resistenciaAtual(total) : total);
    if (atual == total) return _valor(d.nome, '$total');
    // Valor reduzido, com o valor cheio ao lado
    return _valor(d.nome, '$atual (de $total)', alerta: true);
  }

  Widget _linhaHabilidade(Map mapa) {
    final Habilidade h = Habilidade().reInit(mapa);
    return _valor(h.nome, h.ausente ? '-' : '${h.valorTotal()}');
  }

  Widget _linhaPericia(Map mapa) {
    final Pericia p = Pericia()..init(mapa);
    final String escopo = "${mapa["escopo"] ?? ''}".trim();
    return _valor(escopo.isEmpty ? p.nome : '${p.nome}: $escopo',
        Ofensiva.comSinal(p.bonusTotal()));
  }

  List<Widget> _sintese() {
    // Só as perícias compradas ou com bônus de poder
    final List<Map> pericias = personagem.pericias.ListaPercias
        .where((p) =>
            (p["valor"] ?? 0) != 0 || ((p["bonus"] ?? []) as List).isNotEmpty)
        .toList();
    final List<Map> ataques = Ofensiva.linhas();
    final List<Map> vantagens = personagem.vantagens.listaVantagens;

    return [
      _cartao('Habilidades', [
        for (Map h in personagem.habilidades.listHab) _linhaHabilidade(h),
        const Divider(),
        _valor('Iniciativa', Ofensiva.comSinal(personagem.iniciativa())),
      ]),
      _cartao('Defesas',
        [for (Map d in personagem.defesas.listaDefesas) _linhaDefesa(d)]),
      _cartao('Ataques', [
        if (ataques.isEmpty) const Text('Nenhum ataque na ficha.'),
          for (Map linha in ataques)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(Ofensiva.resumo(linha)),
            ),
      ]),      
      _cartao('Perícias', [
        if (pericias.isEmpty) const Text('Nenhuma perícia comprada.'),
        for (Map p in pericias) _linhaPericia(p),
      ]),
      _cartao('Vantagens', [
        if (vantagens.isEmpty)
          const Text('Nenhuma vantagem.')
        else
          Text(vantagens.map(Printer.textoVantagem).join(', ')),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> cabecalho = [_cabecalho()];
    final List<Widget> contadores = [_dano(), _aflicoes()];
    final List<Widget> sintese = _sintese();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Condições'),
        leading: botaoVoltar(context),
        actions: [
          if (!_cond.vazio)
            IconButton(
              tooltip: 'Limpar condições',
              icon: const Icon(Icons.cleaning_services),
              onPressed: () => setState(_cond.limpar),
            ),
        ],
      ),
      body: LarguraMaxima(
        child: LayoutBuilder(
          builder: (context, limites) => SingleChildScrollView(
            padding: paddingLista(context),
            // Contadores primeiro no celular; à esquerda quando há espaço
            child: limites.maxWidth < 700
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [...cabecalho, ...sintese, ...contadores],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: [...cabecalho, ...sintese])),
                      const SizedBox(width: 12),
                      Expanded(child: Column(children: contadores)),                                          
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

//# Popup de inclusão ou edição de uma aflição sofrida
class PopUpAflicao extends StatefulWidget {
  final AflicaoSofrida? aflicao; // null = nova aflição

  const PopUpAflicao({super.key, this.aflicao});

  @override
  State<PopUpAflicao> createState() => _PopUpAflicaoState();
}

class _PopUpAflicaoState extends State<PopUpAflicao> {
  late final TextEditingController _nome =
      TextEditingController(text: widget.aflicao?.nome);
  // IDs das condições selecionadas (cópia: cancelar não altera a aflição)
  late final Set<String> _condicoes = {...?widget.aflicao?.condicoes};
  // Campo livre das condições com "desc", por ID
  late final Map<String, TextEditingController> _descricoes = {
    for (Condicao c in Condicao.catalogo)
      if (c.desc)
        c.id: TextEditingController(text: widget.aflicao?.descricoes[c.id]),
  };

  @override
  void dispose() {
    _nome.dispose();
    for (TextEditingController c in _descricoes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _botao(int grau, Condicao c) {
    final ColorScheme cores = Theme.of(context).colorScheme;
    final bool marcada = _condicoes.contains(c.id);
    return Tooltip(
      message: c.espec,
      child: Semantics(
        selected: marcada,
        child: OutlinedButton(
          key: Key('condicao$grau${c.id}'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            backgroundColor: marcada ? cores.primary : null,
            foregroundColor: marcada ? cores.onPrimary : cores.onSurface,
          ),
          onPressed: () => setState(() =>
              marcada ? _condicoes.remove(c.id) : _condicoes.add(c.id)),
          child: Text(c.nome),
        ),
      ),
    );
  }

  /// Quadrado de um grau, com os botões das condições lado a lado.
  Widget _quadrado(int grau) {
    return Container(
      key: Key('quadradoGrau$grau'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$grauº grau',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (Condicao c in Condicao.doGrau(grau)) _botao(grau, c),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
          widget.aflicao == null ? 'Nova aflição' : 'Editar aflição'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8), // espaço do rótulo flutuante
            TextField(
              key: const Key('aflicaoNome'),
              controller: _nome,
              decoration: const InputDecoration(labelText: 'Nome ou origem'),
            ),
            const SizedBox(height: 16),
            // Um grau embaixo do outro
            for (int g = 1; g <= Condicao.grauMaximo; g++) ...[
              if (g > 1) const SizedBox(height: 8),
              _quadrado(g),
            ],
            for (Condicao c in Condicao.catalogo)
              if (c.desc && _condicoes.contains(c.id)) ...[
                const SizedBox(height: 16),
                TextField(
                  key: Key('aflicaoDescricao${c.id}'),
                  controller: _descricoes[c.id],
                  decoration: InputDecoration(
                    labelText: '${c.nome} em quê?',
                    hintText: 'Ex.: ataque, um poder, uma forma',
                  ),
                ),
              ],
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          child: const Text('Cancelar'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextButton(
          child: Text(widget.aflicao == null ? 'Adicionar' : 'Salvar'),
          onPressed: () => Navigator.of(context).pop(AflicaoSofrida(
            nome: _nome.text.trim(),
            condicoes: _condicoes,
            descricoes: {
              for (var MapEntry(:key, :value) in _descricoes.entries)
                key: value.text,
            },
          )),
        ),
      ],
    );
  }
}
