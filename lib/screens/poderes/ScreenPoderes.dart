import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_pacoteEfeitos.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_custos.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_areaCopia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/screens/poderes/poderes/cartao_poder.dart';

// Screens de poderes
import 'package:fabrica_do_multiverso/screens/poderes/ScreenEditorPoderes.dart';
import 'package:fabrica_do_multiverso/screens/poderes/ScreenControlePacote.dart';
import 'package:fabrica_do_multiverso/screens/poderes/poderes/popup_addPoderes.dart';

// Instancia de Poderes
import 'package:fabrica_do_multiverso/script/ficha.dart';

class ScreenPoderes extends StatefulWidget {
  const ScreenPoderes({super.key});

  @override
  State<ScreenPoderes> createState() => _ScreenPoderesState();
}

class _ScreenPoderesState extends State<ScreenPoderes> {
  // Declaração de Variáveis
  List poderes = [];
  Map objEfeito = {};
  @override

  void initState() {
    super.initState();
    _carregarDados(); // Carrega os dados ao iniciar o estado
  }
  Future<void> _carregarDados() async {
    // Carrega poderes já instanciados
    setState(() {
      //List poderes = [];
      poderes = personagem.poderes.listaDePoderes();  
    });
  }
  void _aviso(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _copiar(int index) {
    AreaDeCopia.copiar(personagem.poderes.poderesLista[index]);
    _aviso('Poder copiado: ${AreaDeCopia.nomeCopia}');
  }

  void _colar() {
    String? recusa = AreaDeCopia.motivoRecusa(null);
    if (recusa != null) {
      _aviso(recusa);
      return;
    }
    personagem.poderes.poderesLista.add(AreaDeCopia.colar());
    _carregarDados();
    _aviso('Poder colado: ${AreaDeCopia.nomeCopia}');
  }

  Future _addPoderes(Map objPoder) async{
    if(objEfeito["colar"] == true){
      _colar();
      return;
    }
    if(!["EfeitosAlternativos", "PacotesEfeitos"].contains(objEfeito["class"])){
      await personagem.poderes.novoPoder(objEfeito["nome"], objEfeito["e_id"], objEfeito["class"]);
    }else{
      await personagem.poderes.novoPacote(objEfeito["nome"], objEfeito["tipo"], objEfeito["efeito"], objEfeito["removivel"] ?? 0);
    }
    _carregarDados();
  }

  Future<void> _remover(int index) async {
    // Aciona o destrutor
    Map objInit = personagem.poderes.poderesLista[index];

    if(objInit["class"] != "PacotesEfeitos"){
      Efeito killPower = Efeito.porClasse(objInit["class"]);
      await killPower.reinstanciarMetodo(objInit);
      killPower.destrutor();
    }else{
      PacotesEfeitos killEfeitos = PacotesEfeitos();
      await killEfeitos.instanciarMetodo(objInit);
      killEfeitos.destrutor();
    }

    personagem.poderes.poderesLista.removeAt(index);
    setState(() {
      poderes = personagem.poderes.listaDePoderes();
    });
  }

  Future<void> _abrir(int index) async {
    atualizarValores(){
      setState(() {
        poderes = personagem.poderes.listaDePoderes();
      });
    }
    Map? returnObjPoder;
    Map inputObjEfeito = personagem.poderes.poderesLista[index];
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
    };
    // Voltar pelo botão do sistema não devolve nada: mantém o poder
    if(returnObjPoder != null && returnObjPoder.isNotEmpty){
      personagem.poderes.poderesLista[index] = returnObjPoder;
    }

    // Atualiza os Poderes
    atualizarValores();
  }

  Future<void> _adicionar() async {
    objEfeito = {};
    objEfeito = await abrirPopup<Map>(
      context,
      DynamicDialog(tipo: "", descNome: true),
    ) ?? {};
    //! Atualiza a Lista de poderes
    if(objEfeito.isNotEmpty){
      _addPoderes(objEfeito);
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
    final Map item = personagem.poderes.poderesLista[index];
    final String pontos = ePacote && CustoPoderes.eEquipamento(item)
      ? "${CustoPoderes.custoBruto(item)} pontos de equipamento"
      : "${CustoPoderes.custoItem(item)} pontos";
    return CartaoPoder(
      titulo: ePacote ? "${p["efeito"]}: ${p["nome"]}" : "${p["nome"]}",
      subtitulo: ePacote ? pontos : "${p["efeito"]} ${p["graduacao"]} • $pontos",
      efeitos: ePacote ? CartaoPoder.nomesEfeitos(p["efeitos"]) : const [],
      onTap: () => _abrir(index),
      onCopiar: () => _copiar(index),
      onRemover: () => _remover(index),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Poderes'),
        leading: botaoVoltar(context),
        actions: [TotalBarra('Total: ${personagem.poderes.calculaTotal()}')],
      ),
      body: LarguraMaxima(
        maxima: 1200,
        child: poderes.isEmpty
          ? const Center(child: Text('Nenhum poder adicionado.'))
          : SingleChildScrollView(
              padding: paddingLista(context),
              child: GradePoderes(cartoes: [
                for (int i = 0; i < poderes.length; i++) _cartao(i),
              ]),
            ),
      ),
      floatingActionButton: _botaoAdicionar(),
    );
  }
}
