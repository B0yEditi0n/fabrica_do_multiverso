import 'package:fabrica_do_multiverso/script/poderes/lib_custos.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/screens/poderes/poderes/cartao_poder.dart';

//Screens
import 'package:fabrica_do_multiverso/screens/poderes/ScreenEditorPoderes.dart';
// popups
import 'package:fabrica_do_multiverso/screens/poderes/poderes/popup_addPoderes.dart';

// Lib de Poderes
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_pacoteEfeitos.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_areaCopia.dart';

class ControladorDePacotes extends StatefulWidget {
  final Map objPacote;

  const ControladorDePacotes({super.key, required this.objPacote});

  @override
  State<ControladorDePacotes> createState() => _ControladorDePacotesState();
}

class _ControladorDePacotesState extends State<ControladorDePacotes> {
  //# Declarações
  PacotesEfeitos pacote = PacotesEfeitos();
   
  int indexPoder = -1;
  bool retornoDePacote = true;
  Map objPacote = {};
  Map objPoder = {}; // Retorno objtido de chamadas
  List poderes = [];
  bool nomearEfeitos = true;

  // Controle de texto
  TextEditingController nomePoder = TextEditingController();
  @override
  void initState() {
    super.initState();
    _inicializarVariaveis();
  }

  void _updateAfterCreate(Efeito efeito) async {

    pacote.addPoder(efeito.retornaObj());
    setState(() {
      objPacote = pacote.retornaObj();
    });

    setState((){
      poderes = pacote.efeitos;
    });
    
  }

  void _aviso(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _copiar(int index) {
    AreaDeCopia.copiar(pacote.efeitos[index]);
    _aviso('Poder copiado: ${AreaDeCopia.nomeCopia}');
  }

  void _colar() {
    // Mesmas regras de aninhamento do "Adicionar"
    String? recusa = AreaDeCopia.motivoRecusa(pacote.getType());
    if (recusa != null) {
      _aviso(recusa);
      return;
    }
    pacote.addPoder(AreaDeCopia.colar(
      idPacoteDestino: pacote.idCriacao(),
      tipoDestino: pacote.getType(),
    ));
    setState(() {
      objPacote = pacote.retornaObj();
      poderes = pacote.efeitos;
    });
    _aviso('Poder colado: ${AreaDeCopia.nomeCopia}');
  }

  Future<void> _addPoderes(Map objEfeito) async{
    if(objEfeito["colar"] == true){
      _colar();
      return;
    }

    if(!["EfeitosAlternativos", "PacotesEfeitos"].contains(objEfeito["class"])){
      await personagem.poderes.instanciaPoder(objEfeito)
      .then((Efeito efeito)=>
        _updateAfterCreate(efeito)
      );
    }else{
      PacotesEfeitos enpacotado = PacotesEfeitos();
      await enpacotado.instanciarMetodo(objEfeito)
      .then((resulte) async => {
        // Apos a chamada atualiza a lista
        pacote.efeitos.add(enpacotado.retornaObj()),
        setState(() {
          objPacote = pacote.retornaObj();
        }),

        setState(() {
          poderes = pacote.efeitos;
        }),
      });
    }
  }

  void _inicializarVariaveis(){
    // inicialização do objeto
    objPacote = widget.objPacote;
    pacote.instanciarMetodo(objPacote);
    poderes.addAll(objPacote["efeitos"]);

    // define se os efeitos adionados devem ter nome
    if(["R", "E", "D"].contains(pacote.getType())){ nomearEfeitos = true; }
    if(["L"].contains(pacote.getType())){ nomearEfeitos = false; }

    nomePoder.text = pacote.nomePacote;
  }

  Future<void> _remover(int index) async {
    Map efeitoEnpacotado = pacote.efeitos[index];
    // Aciona o destrutor
    if(efeitoEnpacotado["class"] != "PacotesEfeitos"){
      // Classe correta, para que bônus aplicados na ficha sejam retirados
      Efeito deadPower = Efeito.porClasse(efeitoEnpacotado["class"]);
      await deadPower.reinstanciarMetodo(pacote.efeitos[index]);
      deadPower.destrutor();
    }else{
      PacotesEfeitos deadPackege = PacotesEfeitos();
      await deadPackege.instanciarMetodo(pacote.efeitos[index]);
      deadPackege.destrutor();
    }

    pacote.efeitos.removeAt(index);
    setState(() {

      poderes = pacote.efeitos;
    });
  }

  Future<void> _abrir(int index) async {
    atualizarValores(){
      setState(() {
        poderes = pacote.efeitos;
      });
    }

    Map? returnObjPoder;
    Map inputObjEfeito = poderes[index];

    if(!["EfeitosAlternativos", "PacotesEfeitos"].contains(poderes[index]["class"])){

      returnObjPoder = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => powerEdit(objEfeito: inputObjEfeito)),
      );
    }else{
      returnObjPoder = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ControladorDePacotes(objPacote: inputObjEfeito)),
      );
    }
    if(returnObjPoder != null && returnObjPoder.isNotEmpty){
      pacote.efeitos[index] = returnObjPoder;
    }
    atualizarValores();
  }

  Future<void> _adicionar() async {
    objPoder = {};
    objPoder = await abrirPopup<Map>(
      context,
      DynamicDialog(tipo: objPacote["tipo"], descNome: nomearEfeitos),
    ) ?? {};
    //! Atualiza a Lista de poderes
    if(objPoder.isNotEmpty){
      _addPoderes(objPoder);
    }
  }

  Widget _botaoAdicionar() {
    return botaoAdicionar(
      tooltip: 'Adicionar Poder',
      rotulo: 'Adicionar poder',
      onPressed: _adicionar,
    );
  }

  Widget _cartao(int index) {
    final Map p = poderes[index];
    final bool ePacote = ["EfeitosAlternativos", "PacotesEfeitos"].contains(p["class"]);
    final String pontos = "${CustoPoderes.custoBruto(p)} pontos";
    return CartaoPoder(
      titulo: ePacote ? "${p["efeito"]}: ${p["nome"]}" : "${p["nome"]}",
      subtitulo: ePacote ? pontos : "${p["efeito"]} ${p["graduacao"]} • $pontos",
      efeitos: ePacote ? CartaoPoder.nomesEfeitos(p["efeitos"]) : const [],
      onTap: () => _abrir(index),
      onCopiar: () => _copiar(index),
      onRemover: () => _remover(index),
    );
  }

  Widget _campoNome() {
    return TextField(
      controller: nomePoder,
      style: const TextStyle(

      ),
      onChanged: (valor) =>{
        pacote.nomePacote = nomePoder.text,
        objPacote = pacote.retornaObj(),
      },
    );
  }

  Widget _seletorRemovivel() {
    return DropdownButton<int>(
      isExpanded: true,
      itemHeight: 56,
      value: pacote.removivel,
      items: const [
        DropdownMenuItem(value: 0, child: Text('Não removível')),
        DropdownMenuItem(value: 1, child: Text('Removível (-1 a cada 5 pontos)')),
        DropdownMenuItem(value: 2, child: Text('Facilmente removível (-2 a cada 5 pontos)')),
      ],
      onChanged: (valor) => setState(() {
        pacote.removivel = valor ?? 0;
        objPacote = pacote.retornaObj();
      }),
    );
  }

  // Falha Removível: só em pacotes simples que não são equipamento
  bool _podeSerRemovivel() =>
    pacote.getType() == "R" && !_eEquipamento();

  bool _eEquipamento() => CustoPoderes.eEquipamento(pacote.retornaObj());

  String _textoTotal() => _eEquipamento()
    ? 'Total: ${CustoPoderes.custoBruto(pacote.retornaObj())}'
    : 'Total: ${pacote.custearAlteracoes()}';

  Widget _tela() {
    return Scaffold(
      appBar: AppBar(
        title: Text(objPacote["nome"] != ""
          ? "${objPacote["nome"]}"
          : "Poderes de (${objPacote["efeito"]})"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(pacote.retornaObj()),
        ),
        actions: [TotalBarra(_textoTotal())],
      ),
      body: LarguraMaxima(
        maxima: 1200,
        child: SingleChildScrollView(
          padding: paddingLista(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  // Lado a lado em telas largas, um embaixo do outro no celular
                  child: Flex(
                    direction: ehCelular(context) ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        fit: ehCelular(context) ? FlexFit.loose : FlexFit.tight,
                        child: _campoNome(),
                      ),
                      if (_podeSerRemovivel()) ...[
                        const SizedBox(width: 24, height: 12),
                        Flexible(
                          fit: ehCelular(context) ? FlexFit.loose : FlexFit.tight,
                          child: _seletorRemovivel(),
                        ),
                      ],
                      if (_eEquipamento()) ...[
                        const SizedBox(width: 24, height: 12),
                        const Text('Custa pontos de equipamento'),
                      ],
                    ],
                  ),
                ),
              ),
              if (poderes.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Text('Nenhum poder neste pacote.', textAlign: TextAlign.center),
                ),
              GradePoderes(cartoes: [
                for (int i = 0; i < poderes.length; i++) _cartao(i),
              ]),
            ],
          ),
        ),
      ),
      floatingActionButton: _botaoAdicionar(),
    );
  }

  //# Widgets
  @override
  Widget build(BuildContext context) {
    // Voltar pelo botão do sistema também devolve o pacote editado
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if(!didPop){ Navigator.of(context).pop(pacote.retornaObj()); }
      },
      child: _tela(),
    );
  }
}
