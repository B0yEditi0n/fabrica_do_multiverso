import 'package:fabrica_do_multiverso/screens/pericias/ScreenPericias.dart';
import 'package:fabrica_do_multiverso/screens/vantagens/ScreenVantagens.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'dart:convert';

import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:material_symbols_icons/symbols.dart';

// Import de imagens
import 'dart:io';
import 'package:file_picker/file_picker.dart';

// Salvamento de Arquivos
import 'script/download.dart';
import 'package:fabrica_do_multiverso/script/armazenamento.dart';
import 'package:fabrica_do_multiverso/script/importacao/importa_poder_supremo.dart';

// Temas
import 'package:fabrica_do_multiverso/theme/theme.dart';
// Screen de Habilidades
import 'package:fabrica_do_multiverso/screens/habilidades/ScreenHabilidades.dart';
// Screen de Defesas
import 'package:fabrica_do_multiverso/screens/defesas/ScreenDefesas.dart';
// Screens de Poderes
import 'package:fabrica_do_multiverso/screens/poderes/ScreenPoderes.dart';
// Screen de Poderes
import 'package:fabrica_do_multiverso/screens/complicacoes/ScreenComplicacoes.dart';
// Screen de Ofensiva
import 'package:fabrica_do_multiverso/screens/ofensiva/ScreenOfensiva.dart';
// Screen de Progressão (XP por sessão)
import 'package:fabrica_do_multiverso/screens/progressao/ScreenProgressao.dart';

// Compnentes
import 'package:fabrica_do_multiverso/screens/components/logErros.dart';
import 'package:fabrica_do_multiverso/screens/components/save_option_component.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Catálogos carregados antes da primeira tela
  await personagem.init();
  runApp(FabricaHerois());
}

class FabricaHerois extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fabrica de Heróis',
      theme: temaPadrao(), //(
      //   primarySwatch: Colors.blue,
      // ),
      home: const ScreenInicial(),
      routes: {
        '/home': (context) => const ScreenInicial(),
        '/habilidades': (context) => const ScreenHabilidades(),
        '/defesas': (context) => const ScreenDefesas(),
        '/poderes': (context) => const ScreenPoderes(),
        '/vantagens': (context) => const ScreenVantagens(),
        '/pericias': (context) => const ScreenPericias(),
        '/complicacoes': (context) => const ScreenComplicacoes(),
        '/ofensiva': (context) => const ScreenOfensiva(),
        '/progressao': (context) => const ScreenProgressao(),
        '/componentLog': (context) => const LogPopupError(),
      },
    );
  }
}

class ScreenInicial extends StatefulWidget {
  const ScreenInicial({super.key});

  @override
  State<ScreenInicial> createState() => _ScreenInicialState();
}

class _ScreenInicialState extends State<ScreenInicial> {
  ValidaNpPersonagem validador = ValidaNpPersonagem(); // objeto de validação
  List logError = [];

  Uint8List fileImg = Uint8List(0); // Imagem do Personagem;

  TextEditingController txtControlName = TextEditingController();
  TextEditingController txtNP = TextEditingController();

  @override
  void initState() {
    super.initState();
    txtControlName.text = personagem.nomePersonagem;
    txtNP.text = personagem.np.toString();
    _abrirUltimaFicha();
  }

  void _validaFicha() {
    // Chamado ao voltar de qualquer seção: redesenha e guarda a ficha
    setState(() {});
    _salvarLocal();
  }

  Future<void> _salvarLocal() async {
    try {
      await Armazenamento.salvar(personagem, fileImg);
    } catch (e) {
      // Falha de disco não deve interromper a edição da ficha
      debugPrint('Falha ao salvar a ficha: $e');
    }
  }

  void _mostrarFicha(Uint8List imagem) {
    // Reflete na tela a ficha que acabou de ser aberta ou criada
    setState(() {
      fileImg = imagem;
      txtControlName.text = personagem.nomePersonagem;
      txtNP.text = personagem.np.toString();
    });
  }

  Future<int?> _escolherPersonagem(List<String> nomes) {
    // Portfólio do Poder Supremo com vários personagens
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Qual personagem importar?'),
        children: [
          for (int i = 0; i < nomes.length; i++)
            SimpleDialogOption(
              child: Text(nomes[i]),
              onPressed: () => Navigator.pop(context, i),
            ),
        ],
      ),
    );
  }

  void _mostrarMensagens(String titulo, List<String> mensagens) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: SizedBox(
          width: 400,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (String m in mensagens)
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(m),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Fechar'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirUltimaFicha() async {
    // Ao abrir o aplicativo continua da ficha guardada (só existe uma)
    try {
      Map? dados = await Armazenamento.carregar();
      if (dados == null) return;
      personagem = Ficha();
      await personagem.init();
      await personagem.reInit(dados["ficha"]);
      if (mounted) _mostrarFicha(dados["imagem"]);
    } catch (e) {
      debugPrint('Falha ao abrir a ficha guardada: $e');
    }
  }

  Future<void> _novaFicha() async {
    // O aplicativo gerencia uma ficha por vez: começar outra descarta a atual
    bool confirmou = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Nova ficha'),
            content: const Text(
                'A ficha atual será apagada deste aparelho. Use "Baixar Ficha" antes se quiser guardá-la.'),
            actionsAlignment: MainAxisAlignment.center,
            actionsOverflowAlignment: OverflowBarAlignment.center,
            actions: [
              TextButton(
                child: const Text('Cancelar'),
                onPressed: () => Navigator.pop(context, false),
              ),
              TextButton(
                child: const Text('Apagar e começar'),
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmou) return;

    try {
      await Armazenamento.limpar();
    } catch (e) {
      debugPrint('Falha ao apagar a ficha guardada: $e');
    }
    personagem = Ficha();
    await personagem.init();
    if (mounted) _mostrarFicha(Uint8List(0));
  }

  Widget _linhaPontos(String rotulo, int? valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(rotulo), Text('$valor')],
      ),
    );
  }

  Widget _resumoPontos() {
    Map<String, int> r = personagem.resumoPontos();
    bool estourou = r["restante"]! < 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Text(
              'Pontos de poder: ${r["total"]} / ${r["disponivel"]}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: estourou ? Theme.of(context).colorScheme.error : null,
              ),
            ),
            Text(estourou
                ? '${-r["restante"]!} acima do disponível'
                : '${r["restante"]} restantes'),
            // Progressão: só aparece quando há sessões registradas
            if (personagem.progressao.registros.isNotEmpty) ...[
              const Divider(),
              Text(
                'NP ${personagem.np} → NP ${personagem.npAtual}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              _linhaPontos('Base (NP ${personagem.np} × ${Ficha.pontosPorNp})',
                  r["disponivelBase"]),
              _linhaPontos('Progressão (XP)', r["progressao"]),
            ],
            const Divider(),
            _linhaPontos('Habilidades', r["habilidades"]),
            _linhaPontos('Defesas', r["defesas"]),
            _linhaPontos('Perícias', r["pericias"]),
            _linhaPontos('Vantagens', r["vantagens"]),
            _linhaPontos('Poderes', r["poderes"]),
            if (r["equipamentoUsado"]! > 0 || r["equipamentoDisponivel"]! > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    'Pontos de equipamento: ${r["equipamentoUsado"]} / ${r["equipamentoDisponivel"]}'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _escolherImagem() async {
    try {
      FilePickerResult respostaPath = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        dialogTitle: "Imagem de Herói",
        initialDirectory: "",
        lockParentWindow: false,
      ) as FilePickerResult;

      final Uint8List imgUploaded;
      if (kIsWeb) {
        imgUploaded = respostaPath.files.first.bytes!;
      } else {
        String pathFile = respostaPath.files.first.path as String;
        imgUploaded = File(pathFile).readAsBytesSync();
      }

      setState(() {
        fileImg = imgUploaded;
      });
      _salvarLocal();
    } catch (e) {
      // typeError
      print(e.toString());
    }
  }

  Future<void> _upload() async {
    Download upload = Download();
    var ficha = await upload.uploadFicha(escolherPersonagem: _escolherPersonagem);
    // Upload cancelado ou inválido: mantém ficha e imagem atuais
    if (ficha.isNotEmpty) {
      personagem = Ficha();
      await personagem.init();
      await personagem.reInit(ficha);
      if (upload.importadoPoderSupremo) PoderSupremo.finalizar();
      _mostrarFicha(upload.img);
      await _salvarLocal();
      // A seção aberta no painel foi montada com a ficha anterior
      if (_secao != 0) setState(() => _secao = 0);
    }
    if (!mounted) return;
    if (upload.erro.isNotEmpty) {
      _mostrarMensagens('Não foi possível importar', [upload.erro]);
    } else if (upload.avisos.isNotEmpty) {
      _mostrarMensagens('Ficha importada do Poder Supremo', upload.avisos);
    }
  }

  void _mostrarAvisos() {
    showDialog(
      context: context,
      builder: (context) => LogPopupError(erros: logError),
    );
  }

  //# Layout de computador
  // Menu lateral fixo à esquerda; a seção escolhida abre no painel à direita,
  // com navegação própria (o editor de poderes abre dentro do painel).

  // Seções do menu (mesmos ícones do menu do celular)
  static final List<(String, IconData, Widget Function())> _secoes = [
    ('Habilidades', BootstrapIcons.yin_yang, () => const ScreenHabilidades()),
    ('Defesas', Icons.shield, () => const ScreenDefesas()),
    ('Ofensiva', Symbols.swords, () => const ScreenOfensiva()),
    ('Poderes', BootstrapIcons.battery_charging, () => const ScreenPoderes()),
    ('Vantagens', Icons.paid, () => const ScreenVantagens()),
    ('Perícias', BootstrapIcons.tools, () => const ScreenPericias()),
    ('Complicações', Icons.personal_injury, () => const ScreenComplicacoes()),
    ('Progressão', Icons.trending_up, () => const ScreenProgressao()),
  ];

  int _secao = 0; // 0 = Visão geral; i = _secoes[i - 1]
  GlobalKey<NavigatorState> _navPainel = GlobalKey<NavigatorState>();
  Timer? _autoSalvar;
  String _ultimoJson = '';

  @override
  void dispose() {
    _autoSalvar?.cancel();
    txtControlName.dispose();
    txtNP.dispose();
    super.dispose();
  }

  // No computador a seção fica aberta sem "voltar" para a tela inicial, que
  // é quando o celular salva. Aqui a ficha é conferida a cada poucos segundos:
  // se mudou, salva e atualiza o resumo do menu.
  void _iniciarAutoSalvar() {
    _autoSalvar ??= Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !ehDesktop(context)) return;
      String atual;
      try {
        atual = json.encode(personagem.returnObjJson());
      } catch (_) {
        return;
      }
      if (atual == _ultimoJson) return;
      _ultimoJson = atual;
      setState(() {});
      _salvarLocal();
    });
  }

  // Fecha o editor de poder/pacote aberto no painel. Ele só devolve o que
  // foi editado ao fechar: sem isso, sair pelo menu perderia a edição.
  Future<void> _fecharEditores() async {
    final NavigatorState? painel = _navPainel.currentState;
    while (painel != null && painel.mounted && painel.canPop()) {
      await painel.maybePop();
      // Deixa a tela de baixo gravar o poder devolvido antes de seguir
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> _irPara(int secao) async {
    await _fecharEditores();
    if (!mounted) return;
    if (secao != _secao) {
      setState(() {
        _secao = secao;
        // Seção nova a cada troca, como no celular
        _navPainel = GlobalKey<NavigatorState>();
      });
    }
    _salvarLocal();
  }

  Future<void> _salvarExportar() async {
    await _fecharEditores();
    if (!mounted) return;
    showDialog(
        context: context, builder: (context) => SavePopUp(fileImg: fileImg));
  }

  Widget _layoutDesktop() {
    _iniciarAutoSalvar();
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _menuLateral(),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: PainelDesktop(
              child: ClipRect(
                child: _secao == 0
                    ? _visaoGeralDesktop()
                    : Navigator(
                        key: _navPainel,
                        onGenerateRoute: (_) => MaterialPageRoute(
                          builder: (_) => _secoes[_secao - 1].$3(),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemMenu({
    required IconData icone,
    required String titulo,
    required VoidCallback onTap,
    bool selecionado = false,
    Widget? trailing,
  }) {
    final ColorScheme cores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        selected: selecionado,
        selectedColor: cores.primary,
        selectedTileColor: cores.primary.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icone, size: 22),
        title: Text(
          titulo,
          style: TextStyle(
            fontSize: 15,
            fontWeight: selecionado ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  Widget _cabecalhoMenu() {
    final ColorScheme cores = Theme.of(context).colorScheme;
    final Map<String, int> r = personagem.resumoPontos();
    final bool estourou = r["restante"]! < 0;
    final int disponivel = r["disponivel"]!;
    final String nome = personagem.nomePersonagem.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: cores.primary.withValues(alpha: 0.2),
                foregroundImage:
                    fileImg.isNotEmpty ? MemoryImage(fileImg) : null,
                child: Icon(BootstrapIcons.person_fill, color: cores.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome.isEmpty ? 'Personagem sem nome' : nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text('NP ${personagem.npAtual}',
                        style: TextStyle(color: cores.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text('Pontos de poder', overflow: TextOverflow.ellipsis),
              ),
              Text(
                '${r["total"]} / $disponivel',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: estourou ? cores.error : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: disponivel <= 0
                  ? 0
                  : (r["total"]! / disponivel).clamp(0.0, 1.0),
              color: estourou ? cores.error : cores.primary,
              backgroundColor: cores.onSurface.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuLateral() {
    final ColorScheme cores = Theme.of(context).colorScheme;
    return Material(
      color: cores.surfaceContainerLow,
      child: SizedBox(
        width: 272,
        child: Column(
          children: [
            _cabecalhoMenu(),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  _itemMenu(
                    icone: BootstrapIcons.person_vcard,
                    titulo: 'Visão geral',
                    selecionado: _secao == 0,
                    onTap: () => _irPara(0),
                  ),
                  for (int i = 0; i < _secoes.length; i++)
                    _itemMenu(
                      icone: _secoes[i].$2,
                      titulo: _secoes[i].$1,
                      selecionado: _secao == i + 1,
                      onTap: () => _irPara(i + 1),
                    ),
                  const Divider(height: 16),
                  _itemMenu(
                    icone: BootstrapIcons.exclamation_triangle_fill,
                    titulo: 'Avisos',
                    onTap: _mostrarAvisos,
                    trailing: logError.isEmpty
                        ? null
                        : Badge(
                            label: Text('${logError.length}'),
                            backgroundColor: cores.error,
                          ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  _itemMenu(
                    icone: BootstrapIcons.floppy2_fill,
                    titulo: 'Salvar / exportar',
                    onTap: _salvarExportar,
                  ),
                  _itemMenu(
                    icone: BootstrapIcons.file_arrow_up_fill,
                    titulo: 'Upload',
                    onTap: _upload,
                  ),
                  _itemMenu(
                    icone: BootstrapIcons.arrow_clockwise,
                    titulo: 'Nova ficha',
                    onTap: () async {
                      await _novaFicha();
                      if (mounted && _secao != 0) setState(() => _secao = 0);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagemDesktop() {
    final ColorScheme cores = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InkWell(
              onTap: _escolherImagem,
              child: fileImg.isNotEmpty
                  ? Image.memory(fileImg, fit: BoxFit.cover)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(BootstrapIcons.image,
                            size: 56, color: cores.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text('Clique para escolher a imagem do herói',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: cores.onSurfaceVariant)),
                      ],
                    ),
            ),
            if (fileImg.isNotEmpty)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    iconSize: 20,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    tooltip: 'Remover imagem',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      setState(() => fileImg = Uint8List(0));
                      _salvarLocal();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _visaoGeralDesktop() {
    return Scaffold(
      appBar: AppBar(title: const Text('Visão Geral do Personagem')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: LarguraMaxima(
          maxima: 1000,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 300, child: _imagemDesktop()),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: txtControlName,
                                decoration: const InputDecoration(
                                    labelText: "Nome do Personagem"),
                                onChanged: (value) {
                                  setState(
                                      () => personagem.nomePersonagem = value);
                                  _salvarLocal();
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextField(
                                controller: txtNP,
                                decoration: const InputDecoration(
                                    labelText: "Nível de Poder inicial"),
                                keyboardType: TextInputType.number,
                                inputFormatters: <TextInputFormatter>[
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                onChanged: (value) {
                                  if (int.tryParse(value) != null) {
                                    setState(() =>
                                        personagem.np = int.parse(value));
                                    _salvarLocal();
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _resumoPontos(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Salvar / exportar ficha',
        child: const Icon(BootstrapIcons.floppy2_fill),
        onPressed: () => showDialog(
            context: context,
            builder: (context) => SavePopUp(fileImg: fileImg)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    logError = validador.validacaoGeral();

    // Computador: menu fixo + painel. Celular: layout original abaixo.
    if (ehDesktop(context)) return _layoutDesktop();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visão Geral do Pesonagem'),
      ),
      drawer: Drawer(
        // Navegação presa no topo e Upload/Nova ficha presos embaixo;
        // em telas baixas o menu inteiro rola em vez de estourar.
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        const SizedBox(height: 25),
                        ListTile(
                          leading: const Icon(BootstrapIcons.yin_yang),
                          title: const Text('Habilidades'),
                          onTap: () {
                            Navigator.pushNamed(context, '/habilidades')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.shield),
                          title: const Text('Defesas'),
                          onTap: () {
                            Navigator.pushNamed(context, '/defesas')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(Symbols.swords),
                          title: const Text('Ofensiva'),
                          onTap: () {
                            Navigator.pushNamed(context, '/ofensiva')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(BootstrapIcons.battery_charging),
                          title: const Text('Poderes'),
                          onTap: () {
                            Navigator.pushNamed(context, '/poderes')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.paid),
                          title: const Text('Vantagens'),
                          onTap: () {
                            Navigator.pushNamed(context, '/vantagens')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(BootstrapIcons.tools),
                          title: const Text('Perícias'),
                          onTap: () {
                            Navigator.pushNamed(context, '/pericias')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.personal_injury),
                          title: const Text('Complicações'),
                          onTap: () {
                            Navigator.pushNamed(context, '/complicacoes')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.trending_up),
                          title: const Text('Progressão'),
                          onTap: () {
                            Navigator.pushNamed(context, '/progressao')
                                .then((value) => _validaFicha());
                          },
                        ),
                        ListTile(
                          leading: const Icon(
                              BootstrapIcons.exclamation_triangle_fill),
                          title: Text('Avisos ${logError.length}'),
                          onTap: _mostrarAvisos,
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Divider(),
                        ListTile(
                          leading:
                              const Icon(BootstrapIcons.file_arrow_up_fill),
                          title: const Text('Upload'),
                          onTap: _upload,
                        ),
                        ListTile(
                          leading: const Icon(BootstrapIcons.arrow_clockwise),
                          title: const Text('Nova ficha'),
                          onTap: () {
                            Navigator.pop(context);
                            _novaFicha();
                          },
                        ),
                        const Divider(),
                        const SizedBox(height: 25)
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            //; descomentar quando for colcoar titulo
            // const Text(
            //   'Fabrica de Heróis',
            //   style: TextStyle(
            //     fontFamily: 'Impact',
            //     fontSize: 20,
            //   ),
            // ),

            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: fileImg.isNotEmpty
                      ? Image.memory(
                          fileImg,
                          height: 300,
                        )
                      : const Icon(BootstrapIcons.image, size: 50),
                  onPressed: _escolherImagem,
                ),

                // Botão de remover imagem (só aparece se houver imagem)
                if (fileImg.isNotEmpty)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        iconSize: 20,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        tooltip: 'Remover imagem',
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () {
                          setState(() {
                            fileImg = Uint8List(0);
                          });
                          _salvarLocal();
                        },
                      ),
                    ),
                  ),
              ],
            ),

            // IconButton(
            //   icon: fileImg.isNotEmpty
            //       ? Image.memory(
            //           fileImg,
            //           height: 300,
            //         )
            //       : const Icon(BootstrapIcons.image, size: 50),
            //   onPressed: () async {
            //     try {
            //       FilePickerResult respostaPath =
            //           await FilePicker.platform.pickFiles(
            //         type: FileType.image,
            //         allowMultiple: false,
            //         dialogTitle: "Imagem de Herói",
            //         initialDirectory: "",
            //         lockParentWindow: false,
            //       ) as FilePickerResult;

            //       final Uint8List imgUploaded;
            //       if (kIsWeb) {
            //         imgUploaded = respostaPath.files.first.bytes!;
            //       } else {
            //         String pathFile = respostaPath.files.first.path as String;
            //         imgUploaded = File(pathFile).readAsBytesSync();
            //       }

            //       setState(() {
            //         fileImg = imgUploaded;
            //       });
            //       _salvarLocal();
            //     } catch (e) {
            //       // typeError
            //       print(e.toString());
            //     }
            //   },
            // ),

            const SizedBox(height: 50),

            Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    children: [
                      //? Nome
                      SizedBox(
                        width: (MediaQuery.of(context).size.width * 0.6),
                        child: TextField(
                          controller: txtControlName,
                          decoration: const InputDecoration(
                              hintText: "Nome do Personagem"),
                          onChanged: (value) {
                            personagem.nomePersonagem = value;
                            _salvarLocal();
                          },
                        ),
                      ),

                      const SizedBox(width: 10),

                      //? NP
                      SizedBox(
                        width: (MediaQuery.of(context).size.width * 0.3),
                        child: TextField(
                          controller: txtNP,
                          decoration:
                              const InputDecoration(hintText: "Nível de Poder inicial"),
                          keyboardType: TextInputType.number,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          onChanged: (value) {
                            if (int.tryParse(value) != null) {
                              // Recalcula pontos disponíveis e validação
                              setState(() => personagem.np = int.parse(value));
                              _salvarLocal();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ]),

            const SizedBox(height: 20),
            Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _resumoPontos(),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Salvar / exportar ficha',
        child: const Icon(BootstrapIcons.floppy2_fill),
        onPressed: () async {
          showDialog(
              context: context,
              builder: (context) => SavePopUp(fileImg: fileImg));
        },
      ),
    );
  }
}
