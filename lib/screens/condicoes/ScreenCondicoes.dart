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
    double tamanho = 40,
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
                  TextStyle(fontSize: tamanho, fontWeight: FontWeight.w800)),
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

  Widget _marcacao(String rotulo, bool valor, ValueChanged<bool> aoMudar) {
    return FilterChip(
      label: Text(rotulo),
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
            _marcacao('Tonto', _cond.tonto, (v) => _cond.tonto = v),
            _marcacao('Abatido', _cond.abatido, (v) => _cond.abatido = v),
            _marcacao('Incapacitado', _cond.incapacitado,
                (v) => _cond.incapacitado = v),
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

  Widget _aflicao(AflicaoSofrida a) {
    final String nome = a.nome.isEmpty ? 'Aflição' : a.nome;
    final Condicao? condicao = Condicao.porNome(a.condicaoAtual);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                if (a.condicaoAtual.isNotEmpty)
                  Text(a.textoAtual,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600)),
                if (condicao != null) Text(condicao.resumo),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remover $nome',
            icon: const Icon(Icons.delete),
            onPressed: () => setState(() => _cond.aflicoes.remove(a)),
          ),
        ]),
        Center(
          child: _contador(
            valor: '${a.grau}º grau',
            tamanho: 20,
            dicaMenos: 'Diminuir grau de $nome',
            dicaMais: 'Aumentar grau de $nome',
            menos: a.grau > 1 ? () => setState(() => a.grau--) : null,
            mais: a.grau < AflicaoSofrida.grauMaximo
                ? () => setState(() => a.grau++)
                : null,
          ),
        ),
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
    // Ferimentos reduzem a Resistência; Vulnerável e Indefeso, as defesas
    // ativas (Esquiva e Aparar). Fortitude e Vontade não mudam.
    final int atual = switch (mapa["id"]) {
      "D004" => _cond.resistenciaAtual(total),
      "D001" || "D002" => _cond.defesaAtivaAtual(total),
      _ => total,
    };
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
      _cartao('Defesas',
          [for (Map d in personagem.defesas.listaDefesas) _linhaDefesa(d)]),
      _cartao('Habilidades', [
        for (Map h in personagem.habilidades.listHab) _linhaHabilidade(h),
        const Divider(),
        _valor('Iniciativa', Ofensiva.comSinal(personagem.iniciativa())),
      ]),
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
    final List<Widget> contadores = [_cabecalho(), _dano(), _aflicoes()];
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
                    children: [...contadores, ...sintese],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: contadores)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(children: sintese)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

//# Popup de inclusão de uma aflição sofrida
class PopUpAflicao extends StatefulWidget {
  const PopUpAflicao({super.key});

  @override
  State<PopUpAflicao> createState() => _PopUpAflicaoState();
}

class _PopUpAflicaoState extends State<PopUpAflicao> {
  final TextEditingController _nome = TextEditingController();
  // Condição escolhida para cada grau ('' = nenhuma)
  final List<String> _condicoes = List.filled(AflicaoSofrida.grauMaximo, '');
  final List<TextEditingController> _descricoes = List.generate(
      AflicaoSofrida.grauMaximo, (_) => TextEditingController());
  int _grau = 1;

  @override
  void dispose() {
    _nome.dispose();
    for (TextEditingController c in _descricoes) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nova aflição'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8), // espaço do rótulo flutuante
            TextField(
              key: const Key('aflicaoNome'),
              controller: _nome,
              decoration: const InputDecoration(labelText: 'Nome ou origem'),
            ),
            const SizedBox(height: 16),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (int g = 1; g <= AflicaoSofrida.grauMaximo; g++)
                  ButtonSegment(value: g, label: Text('$gº')),
              ],
              selected: {_grau},
              onSelectionChanged: (s) => setState(() => _grau = s.first),
            ),
            for (int i = 0; i < _condicoes.length; i++) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: Key('aflicaoCondicao${i + 1}'),
                initialValue: _condicoes[i],
                isExpanded: true,
                menuMaxHeight: 400,
                decoration:
                    InputDecoration(labelText: 'Condição do ${i + 1}º grau'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Nenhuma')),
                  for (Condicao c in Condicao.todas)
                    DropdownMenuItem(value: c.nome, child: Text(c.nome)),
                ],
                onChanged: (v) => setState(() => _condicoes[i] = v ?? ''),
              ),
              if (Condicao.comDescricao.contains(_condicoes[i])) ...[
                const SizedBox(height: 16),
                TextField(
                  key: Key('aflicaoDescricao${i + 1}'),
                  controller: _descricoes[i],
                  decoration: InputDecoration(
                    labelText: '${_condicoes[i]} em quê?',
                    hintText: 'Ex.: ataque, Percepção, um poder',
                  ),
                ),
              ],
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
          child: const Text('Adicionar'),
          onPressed: () => Navigator.of(context).pop(AflicaoSofrida(
            nome: _nome.text.trim(),
            grau: _grau,
            condicoes: _condicoes,
            descricoes: [for (TextEditingController c in _descricoes) c.text],
          )),
        ),
      ],
    );
  }
}
