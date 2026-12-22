import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/progressao/lib_progressao.dart';

/// "2026-12-02" -> "02/12/2026" (texto que não é data volta como está)
String dataExibicao(String data) {
  List<String> p = data.split('-');
  if (p.length != 3) return data;
  return '${p[2]}/${p[1]}/${p[0]}';
}

//# Tela de Progressão
// Diário de sessões: ao fim de cada sessão registra o XP (Pontos de Poder)
// e o NP ganhos. Só as sessões ativas somam na ficha.
class ScreenProgressao extends StatefulWidget {
  const ScreenProgressao({super.key});

  @override
  State<ScreenProgressao> createState() => _ScreenProgressaoState();
}

class _ScreenProgressaoState extends State<ScreenProgressao> {
  ManipulaProgressao get _prog => personagem.progressao;

  Future<void> _editar(Map registro, {required bool novo}) async {
    Map? editado = await abrirPopup<Map>(
      context,
      PopUpSessao(registro: registro, novo: novo),
    );
    // Cancelar ou voltar do sistema devolve null: nada muda
    if (editado == null) return;
    setState(() {
      if (novo) {
        _prog.adicionar(editado);
      } else {
        _prog.atualizar(editado);
      }
    });
  }

  Future<void> _limparTudo() async {
    bool confirmou = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Limpar Progressão'),
            content: const Text(
                'Todas as sessões registradas serão removidas da ficha.'),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                child: const Text('Cancelar'),
                onPressed: () => Navigator.pop(context, false),
              ),
              TextButton(
                child: const Text('Limpar'),
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ) ??
        false;
    if (confirmou) setState(() => _prog.limpar());
  }

  Widget _resumo() {
    Map<String, int> r = personagem.resumoPontos();
    int sessoes = _prog.registros.length;
    int xp = _prog.ppGanhos();
    int npGanho = _prog.npGanhos();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Text(
              'Seu herói começou no NP ${personagem.np} e agora está no '
              'NP ${personagem.npAtual} com ${r["disponivel"]} Pontos de Poder.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '$sessoes ${sessoes == 1 ? "sessão" : "sessões"} · '
              '+$xp XP (PP) · +$npGanho NP',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardSessao(Map r) {
    String titulo = (r["titulo"] as String).trim().isEmpty
        ? 'Sessão sem título'
        : r["titulo"];
    List<String> ganhos = ['+${r["pp"]} XP'];
    if (r["np"] > 0) ganhos.add('+${r["np"]} NP');
    String descricao = r["descricao"];

    return Card(
      child: InkWell(
        onTap: () => _editar(Map.from(r), novo: false),
        child: Row(
          children: [
            Switch(
              value: r["ativo"] == true,
              onChanged: (v) => setState(
                  () => _prog.atualizar({...r, "ativo": v})),
            ),
            Expanded(
              child: ListTile(
                title: Text(titulo),
                subtitle: Text([
                  '${dataExibicao(r["data"])} · ${ganhos.join(" · ")}'
                      '${r["ativo"] == true ? "" : " (inativa)"}',
                  if (descricao.isNotEmpty) descricao,
                ].join('\n'), maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
            ),
            IconButton(
              tooltip: 'Remover sessão',
              icon: const Icon(Icons.delete),
              onPressed: () => setState(() => _prog.remover(r["id"])),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mais recentes primeiro (data do jogo; empate pela ordem de criação)
    List<Map> lista = List.of(_prog.registros)
      ..sort((a, b) {
        int c = (b["data"] as String).compareTo(a["data"]);
        return c != 0 ? c : (b["id"] as int).compareTo(a["id"]);
      });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progressão'),
        actions: [
          if (lista.isNotEmpty)
            IconButton(
              tooltip: 'Limpar Progressão',
              icon: const Icon(Icons.cleaning_services),
              onPressed: _limparTudo,
            ),
        ],
      ),
      body: LarguraMaxima(
        maxima: 900,
        child: ListView(
        // Espaço no fim para o botão flutuante não cobrir o último item
        padding: ehDesktop(context) ? paddingDesktop : const EdgeInsets.fromLTRB(8, 8, 8, 88),
        children: [
          _resumo(),
          if (lista.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nenhuma sessão registrada. Ao fim de cada sessão, toque em + '
                'para registrar o XP (Pontos de Poder) ganho.',
                textAlign: TextAlign.center,
              ),
            ),
          for (Map r in lista) _cardSessao(r),
        ],
      ),
      ),
      floatingActionButton: botaoAdicionar(
        context,
        tooltip: 'Adicionar sessão',
        rotulo: 'Adicionar sessão',
        onPressed: () => _editar(_prog.novo(), novo: true),
      ),
    );
  }
}

//# Popup de inclusão/edição de uma sessão
class PopUpSessao extends StatefulWidget {
  final Map registro;
  final bool novo;

  const PopUpSessao({super.key, required this.registro, required this.novo});

  @override
  State<PopUpSessao> createState() => _PopUpSessaoState();
}

class _PopUpSessaoState extends State<PopUpSessao> {
  late final TextEditingController txtTitulo;
  late final TextEditingController txtDescricao;
  late final TextEditingController txtXp;
  late final TextEditingController txtNp;
  late String data;
  late bool ativo;

  @override
  void initState() {
    super.initState();
    Map r = widget.registro;
    txtTitulo = TextEditingController(text: r["titulo"]);
    txtDescricao = TextEditingController(text: r["descricao"]);
    txtXp = TextEditingController(text: '${r["pp"]}');
    txtNp = TextEditingController(text: '${r["np"]}');
    data = r["data"];
    ativo = r["ativo"] == true;
  }

  @override
  void dispose() {
    txtTitulo.dispose();
    txtDescricao.dispose();
    txtXp.dispose();
    txtNp.dispose();
    super.dispose();
  }

  int _valor(TextEditingController c) =>
      (int.tryParse(c.text) ?? 0).clamp(0, ManipulaProgressao.limiteValor);

  void _soma(TextEditingController c, int delta) {
    setState(() => c.text = '${(_valor(c) + delta).clamp(0, ManipulaProgressao.limiteValor)}');
  }

  Future<void> _escolherData() async {
    DateTime inicial = DateTime.tryParse(data) ?? DateTime.now();
    DateTime? escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (escolhida != null) {
      setState(() => data = ManipulaProgressao.dataHoje(escolhida));
    }
  }

  Widget _campoNumero(String rotulo, String dica, TextEditingController c,
      Key chave) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: chave,
            controller: c,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: rotulo,
              helperText: dica,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Diminuir $rotulo',
          icon: const Icon(Icons.remove),
          onPressed: () => _soma(c, -1),
        ),
        IconButton(
          tooltip: 'Aumentar $rotulo',
          icon: const Icon(Icons.add),
          onPressed: () => _soma(c, 1),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tamanho e centralização vêm de abrirPopup
    return AlertDialog(
      title: Text(widget.novo ? 'Nova sessão' : 'Sessão'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('sessaoTitulo'),
              controller: txtTitulo,
              decoration: const InputDecoration(
                labelText: 'Título',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Data do jogo'),
              subtitle: Text(dataExibicao(data)),
              onTap: _escolherData,
            ),
            const SizedBox(height: 10),
            _campoNumero('XP', 'Pontos de Poder ganhos na sessão', txtXp,
                const Key('sessaoXp')),
            const SizedBox(height: 10),
            _campoNumero('NP', 'Níveis de Poder ganhos (opcional)', txtNp,
                const Key('sessaoNp')),
            const SizedBox(height: 10),
            TextField(
              key: const Key('sessaoDescricao'),
              controller: txtDescricao,
              maxLines: 6,
              maxLength: ManipulaProgressao.limiteDescricao,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Descrição do progresso',
                border: OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ativa'),
              subtitle: const Text('Só sessões ativas somam na ficha'),
              value: ativo,
              onChanged: (v) => setState(() => ativo = v),
            ),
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
          child: Text(widget.novo ? 'Adicionar' : 'Salvar'),
          onPressed: () => Navigator.of(context).pop({
            ...widget.registro,
            "titulo": txtTitulo.text,
            "data": data,
            "descricao": txtDescricao.text,
            "ativo": ativo,
            "pp": _valor(txtXp),
            "np": _valor(txtNp),
          }),
        ),
      ],
    );
  }
}
