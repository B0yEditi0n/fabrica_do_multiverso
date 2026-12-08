import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fabrica_do_multiverso/screens/components/botao_ajuda.dart';
import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';

// Instancia de Poderes
import 'package:fabrica_do_multiverso/script/ficha.dart' ;
import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';

// Funções e Pops adicionais
import 'package:fabrica_do_multiverso/screens/poderes/powerEdit/functions_controlEdition.dart';

import 'package:fabrica_do_multiverso/screens/poderes/powerEdit/popup_addModificadores.dart';
import 'package:fabrica_do_multiverso/screens/poderes/powerEdit/popup_OptPoderes.dart';
import 'package:fabrica_do_multiverso/screens/poderes/powerEdit/popup_inputValue.dart';
import 'package:fabrica_do_multiverso/screens/poderes/powerEdit/popup_CaracteristicaAumentada.dart';

class powerEdit extends StatefulWidget {
  final Map objEfeito;
  const powerEdit({super.key, required this.objEfeito});

  @override
  State<powerEdit> createState() => _powerEditState();
}

class _powerEditState extends State<powerEdit> {
  // Declaração
  Map objPoder = {};
  String txtAcao = "";
  String txtAlcance = "";
  String txtDuracao = "";
  
  List modificadores = [];
  List compra = [];
  List caractAumentada = [];

  bool efeitoPessoal = false;
  bool efeitoOfensivo = false;
  bool descricao = false;

  List etiquetasModificadores = [];

  int acurado = 0;
  int bonusAtaque = 0;
  
  // Inputs de controle
  TextEditingController inputTextNomePoder = TextEditingController();
  TextEditingController inputTextDesc = TextEditingController(); // Descrição de Poder (se houver)
  List<TextEditingController> listInputModText = []; // Descrição de Modificador (se houver)
  List<TextEditingController> listInputOption = []; // Descrição de para Efeitos de compra de Opções (se houver)
  
  // Caso Efeito Seja Reação Não Padrão
  TextEditingController txtReacao = TextEditingController();

  // Exclusivo de Força
  bool baseadoEmForca = false;

  // Exclusivo de Aflição
  TextEditingController priCondica = TextEditingController();
  TextEditingController segCondica = TextEditingController();
  TextEditingController terCondica = TextEditingController();
  TextEditingController inputResistido = TextEditingController(); // Supera e resistido 
  TextEditingController inputSuperado = TextEditingController();

  // Campo de graduação editável pelo teclado
  TextEditingController inputGrad = TextEditingController();
  final FocusNode focoGrad = FocusNode();

  @override
  void initState() {
    super.initState();
    // Ao sair do campo, corrige valores inválidos/fora do limite
    focoGrad.addListener(() {
      if (!focoGrad.hasFocus && mounted) _confirmaGraduacaoDigitada();
    });
    _startPower();
  }

  Future<bool> _startPower() async{
    objPoder = widget.objEfeito;
    // Reinstancia para zerar Objeto
    poder = await Efeito.init(objPoder);
    etiquetasModificadores = Efeito.gruposModificadores(poder);
    _updateData();
    //_updateData();
    return true;
  }
  _updateData(){
    // Atualiza o estado da interface após a operação assíncrona
    
    // com a reinstancia é refazer o obj
    objPoder = poder.retornaObj();

    setState(() {
      inputTextNomePoder.text = objPoder["nome"];
      inputGrad.text = '$_grad';

      // Converte as Variáveis para texto
      txtAcao    = poder.returnStrAcao();
      txtAlcance = poder.returnStrAlcance();
      txtDuracao = poder.returnStrDuracao();

      // Reação 
      txtReacao.text = objPoder["descReacao"];

      // Define os Widgets que irão aparecer
      efeitoPessoal = (objPoder["alcance"] == 0) || objPoder["defAtaque"] == true;
      if( objPoder["defAtaque"] != null ) {efeitoOfensivo = objPoder["defAtaque"];}
      descricao = poder.returnObjDefault()["desc"];
      if(descricao){
        inputTextDesc.text = poder.desc;
      }

      // Extras e Falhas
      modificadores = objPoder["modificadores"];
      for(Map mod in modificadores){
        listInputModText.add(TextEditingController(text: mod["text_desc"] != null ? mod["text_desc"] : ''));
      }

      //
      // Inputs de Tipos Especificos
      //

      // Cria Inputs de Texto para Opções (Se tiver)
      if(poder is EfeitoEscolha){
        if(objPoder["opt"] != null && objPoder["opt"].length > 0){
          compra = objPoder["opt"];

          for(Map option in objPoder["opt"]){
            listInputOption.add(TextEditingController(text: option["text_desc"] != null ? option["text_desc"] : ''));
          }
        }        
      }

      // Bonus de Acerto & CD se tiver
      if(poder is EfeitoOfensivo){
        EfeitoOfensivo poderOfensivo = poder as EfeitoOfensivo;
        bonusAtaque = poderOfensivo.totalBonusAcerto();
        acurado = poderOfensivo.bonusAcerto();
      }

      // Exclusivo de Dano
      if(poder is EfeitoDano){
        baseadoEmForca = objPoder["baseadoForca"];
      }

      // Exclusivo de Aflição
      if(poder is EfeitoAflicao && objPoder["condicoes"] != null){
        priCondica.text = objPoder["condicoes"][0];
        segCondica.text = objPoder["condicoes"][1];
        terCondica.text = objPoder["condicoes"][2];
      }

      // Salvamento de Efeitos Ofensivos (Exceto Dano)
      if(poder is EfeitoOfensivo && poder is! EfeitoDano ){
        inputResistido.text = objPoder['resistido'][0];
        inputSuperado.text = objPoder['resistido'][1];
      }

      // Opções de Caracteristica aumentada ou Crescimento
      if(poder is EfeitoBonus){
        EfeitoBonus poderBonus = poder as EfeitoBonus;
        caractAumentada = poderBonus.returnBonusList();
      }

    });
  }

  @override
  void dispose() {
    //! adição do Chat GPT ao código
    // Certifica-se de descartar todos os controladores ao finalizar
    for (var controller in listInputModText) {
      controller.dispose();
    }
    for (var controller in listInputOption) {
      controller.dispose();
    }
    inputGrad.dispose();
    focoGrad.dispose();
    super.dispose();
  }

  //# ************
  //# * WIDGETs  *
  //# ************

  // Checkbox de limitação de grau da Aflição. As opções são exclusivas:
  // marcar uma troca a anterior; desmarcar remove a falha.
  Widget _checkLimiteGrau(int opcao, String titulo, String regra){
    EfeitoAflicao aflicao = poder as EfeitoAflicao;
    // Largura fixa: dentro do Wrap o tile precisa de limite, e 300 cabe
    // num celular (uma por linha) e põe as três lado a lado no desktop.
    return SizedBox(
      width: 300,
      child: CheckboxListTile(
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(titulo),
      subtitle: Text(regra),
      value: aflicao.limiteGrau() == opcao,
      onChanged: (bool? marcado){
        setState(() {
          aflicao.setLimiteGrau(marcado == true ? opcao : EfeitoAflicao.semLimite);
          _sincronizaModificadores();
          priCondica.text = objPoder["condicoes"][0];
          segCondica.text = objPoder["condicoes"][1];
          terCondica.text = objPoder["condicoes"][2];
        });
      },
      ),
    );
  }

  Widget _alterarSalvamentoDano(String salvamento){
    EfeitoDano oDano = poder as EfeitoDano;
    String srTitulo = "Resistido por $salvamento";

    return SizedBox(
      width: 300,
      child: CheckboxListTile(
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(srTitulo),
      value: oDano.resistido[0] == salvamento,
      onChanged: (bool? marcado){
        setState(() {
          oDano.resistido[0] = salvamento;
          _sincronizaModificadores();
        });
      },
      ),
    );
  }

  // Refaz a lista de modificadores e seus campos de descrição depois de
  // uma alteração feita fora do popup (os índices podem ter mudado).
  void _sincronizaModificadores(){
    objPoder = poder.retornaObj();
    modificadores = objPoder["modificadores"];
    List<TextEditingController> antigos = listInputModText;
    listInputModText = [
      for(Map mod in modificadores)
        TextEditingController(text: mod["text_desc"] ?? '')
    ];
    WidgetsBinding.instance.addPostFrameCallback((_){
      for(var c in antigos){ c.dispose(); }
    });
  }

  // Graduação atual (alguns efeitos não têm o campo)
  int get _grad => (objPoder["graduacao"] as num?)?.toInt() ?? 0;

  // Grava a graduação escolhida no botão de números
  // (atualizaCampo: false enquanto o usuário digita, para não mexer no cursor)
  void _defineGraduacao(int valor, {bool atualizaCampo = true}) {
    setState(() {
      poder.setGrad(valor);
      objPoder = poder.retornaObj();
      // atualização de efeito crescimento
      if (poder is EfeitoCrescimento) {
        caractAumentada = (poder as EfeitoCrescimento).returnBonusList();
      }
      if (atualizaCampo) inputGrad.text = '$_grad';
    });
  }

  // Limites da graduação escolhível
  static const int _gradMin = 1;
  static const int _gradMax = 20;

  // Enquanto digita: aplica só valores válidos dentro do limite
  void _graduacaoDigitada(String texto) {
    final int? valor = int.tryParse(texto);
    if (valor != null && valor >= _gradMin && valor <= _gradMax && valor != _grad) {
      _defineGraduacao(valor, atualizaCampo: false);
    }
  }

  // Ao confirmar/sair do campo: ajusta ao limite e reescreve o texto
  void _confirmaGraduacaoDigitada() {
    final int? valor = int.tryParse(inputGrad.text);
    if (valor == null) {
      setState(() => inputGrad.text = '$_grad');
      return;
    }
    _defineGraduacao(valor.clamp(_gradMin, _gradMax));
  }

  @override
  Widget build(BuildContext context) {
    // Voltar pelo botão do sistema também devolve o poder editado
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if(!didPop){ Navigator.of(context).pop(poder.retornaObj()); }
      },
      child: Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Edição do Poder'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
            onPressed: () async => {
              // Salva Alterações
              setState(() {
                //personagem.poderes.poderesLista[widget.idPoder] = poder.retornaObj();
              }),
              
              // Fecha A Aplicação
              Navigator.of(context).pop(poder.retornaObj())
            }
        ), 
      ),


      body: SafeArea(child: SingleChildScrollView(
        child: Padding(

          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            
            children: [
              //******************************** */
              //# Nome Efeito e Graduação         *
              //******************************** */
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 10.0, // Espaço horizontal entre os itens
                  runSpacing: 15.0, // Espaço vertical entre as linhas
                  children: [

                    //
                    //# Nome do Poder
                    //

                    SizedBox(
                      width: 400,
                      child: TextField(
                        controller: inputTextNomePoder,
                        decoration: const InputDecoration(hintText: 'Nome do Poder'),
                        onChanged: (String value) async{
                          poder.nome = value;
                          objPoder["nome"] = value;
                        },
                      )
                    ),
                     
                    Column(
                      mainAxisSize: MainAxisSize.min,

                      //
                      //# Efeito & Graduação
                      //

                      children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Flexible: nomes longos quebram linha em telas estreitas
                              Flexible(
                                child: Text('${objPoder["efeito"]} ${objPoder["graduacao"]}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  )
                                ),
                              ),
                              BotaoAjuda(
                                modulo: BotaoAjuda.moduloPoder(objPoder["e_id"]),
                                id: objPoder["e_id"],
                                tamanho: 22,
                              ),
                            ],
                          ),

                          // Botão de números da graduação
                          // (efeitos de compra ou bônus não têm graduação escolhível)
                          if(poder is! EfeitoCompra
                          && objPoder["class"] != "EfeitoBonus")
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Diminuir graduação',
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: _grad > _gradMin
                                    ? () => _defineGraduacao(_grad - 1)
                                    : null,
                                ),
                                // Campo editável pelo teclado (1 a 20)
                                SizedBox(
                                  width: 56,
                                  child: TextField(
                                    key: const Key('graduacaoPoder'),
                                    controller: inputGrad,
                                    focusNode: focoGrad,
                                    textAlign: TextAlign.center,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(2),
                                    ],
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(vertical: 6),
                                    ),
                                    onChanged: _graduacaoDigitada,
                                    onSubmitted: (_) => _confirmaGraduacaoDigitada(),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Aumentar graduação',
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: _grad < _gradMax
                                    ? () => _defineGraduacao(_grad + 1)
                                    : null,
                                ),
                              ],
                            ),

                          // Check Box de Ataque
                          Visibility(
                            visible: efeitoPessoal, 
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              
                              children: [
                                const Text('Ofensivo: '),
                                Checkbox(
                                  value: efeitoOfensivo,
                                  onChanged: (bool? value) {
                                    setState(() {
                                      efeitoOfensivo = value!;
                                      poder.definirComoAtaque(efeitoOfensivo);
                                      // atualiza marcas de texto
                                        txtAcao    = poder.returnStrAcao();
                                        txtAlcance = poder.returnStrAlcance();
                                        txtDuracao = poder.returnStrDuracao();
                                    });
                                  },
                                ),
                              ],
                            )                        
                          ),
                        ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 30),
              //****************************
              //# Check Box Salvamento
              //****************************
              poder is EfeitoOfensivo && poder is! EfeitoDano ?
              SizedBox(
                child: Wrap(
                  direction: Axis.horizontal,
                  runSpacing: 15,
                  spacing: 50,
                  children: [
                    // Expanded( child: 
                    SizedBox( width: 400.0, child: 
                      TextField(  
                        controller: inputResistido,
                        decoration: const InputDecoration(hintText: 'Resistido'),
                        onChanged: (String value) {
                          EfeitoAflicao oAflicao = poder as EfeitoAflicao;
                          oAflicao.resistido[0] = value;
                          objPoder["resistido"][0] = value;
                        },
                      ),
                    ),
                    // Expanded( child: 
                    SizedBox( width: 400.0, child: 
                      TextField(
                        controller: inputSuperado,
                        decoration: const InputDecoration(hintText: 'Superado'),
                        onChanged: (String value) {
                          EfeitoAflicao oAflicao = poder as EfeitoAflicao;
                          oAflicao.resistido[1] = value;
                          objPoder["resistido"][1] = value;
                        },
                      ),
                    ),
                  ],
                ),
              ) : const SizedBox(),

              const SizedBox(height: 30),

              //****************************
              //# Ação, Alcance e Duração
              //****************************
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 8.0, // Espaço horizontal entre os itens
                  runSpacing: 5.0, // Espaço vertical entre as linhas
                  direction: Axis.horizontal,
                  children: [
                  // *****************
                  //      Ação
                  // *****************
                  Wrap(children: [
                    Wrap(                  
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_circle_left, size: 38),
                          onPressed: (){
                            // Chama função externa devido ao tamanho
                            // da lógica de validação
                            int novoValor = alteraAcao(objPoder["acao"], -1);
                            setState(() {
                              poder.alteraAcao(novoValor);
                              txtAcao = poder.returnStrAcao();

                              // Atualiza o objeto e os custos
                              objPoder = poder.retornaObj();
                            });
                          }
                        ),                     
                  
                        SizedBox(
                          width: 80,
                          child: Text(
                            txtAcao, // Atual ação
                            textAlign: TextAlign.center,
                          ),
                        ),                      
                  
                        IconButton(
                          icon: const Icon(Icons.arrow_circle_right, size: 38),
                          onPressed: (){
                            // Chama função externa devido ao tamanho
                            // da lógica de validação
                            int novoValor = alteraAcao(objPoder["acao"], 1);
                            setState(() {
                              poder.alteraAcao(novoValor);
                              txtAcao = poder.returnStrAcao();

                              // Atualiza o objeto e os custos
                              objPoder = poder.retornaObj();
                            });
                          }
                        ),
                      ],
                      
                    ),
                    // Caso seja reação Especificar
                    (objPoder["acao"] == 4) 
                    ?SizedBox(width: 300, child: 
                    TextField(
                      controller: txtReacao,
                      decoration: const InputDecoration(hintText: 'Circunstância gatilho'),
                      onChanged: (String value) {
                        poder.descReacao = txtReacao.text;
                        objPoder["descReacao"] = txtReacao.text;                        
                      },
                    ))
                    : const SizedBox()
                  ]),
                  
                  // *****************
                  //     Alcance
                  // *****************
                
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_circle_left, size: 38),
                        onPressed: (){
                          int novoValor = alteraAlcance(objPoder["alcance"], -1);
                          setState(() {
                            poder.alteraAlcance(novoValor);
                            txtAlcance = poder.returnStrAlcance();

                            // Atualiza o objeto e os custos
                            objPoder = poder.retornaObj();
                          });
                        }
                      ),
                
                      SizedBox(
                        width: 80,
                        child: Text(
                          txtAlcance, // Atual Alcance
                          textAlign: TextAlign.center,
                        ),
                      ),                      
                
                      IconButton(
                        icon: const Icon(Icons.arrow_circle_right, size: 38),
                        onPressed: (){
                          // Chama função externa devido ao tamanho
                          // da lógica de validação
                          int novoValor = alteraAlcance(objPoder["alcance"], 1);
                          setState(() {
                            poder.alteraAlcance(novoValor);
                            txtAlcance = poder.returnStrAlcance();

                            // Atualiza o objeto e os custos
                            objPoder = poder.retornaObj();
                          });
                        }
                      ),
                    ],
                  ),
                  
                  // *****************
                  //     Duração
                  // *****************
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_circle_left, size: 38),
                        onPressed: (){
                          int novoValor = alteraDuracao(objPoder["duracao"], -1);
                          setState(() {
                            poder.alteraDuracao(novoValor);
                            txtDuracao = poder.returnStrDuracao();
                            // Talvez altere a ação
                            txtAcao = poder.returnStrAcao();

                            // Atualiza o objeto e os custos
                            objPoder = poder.retornaObj();
                          });
                        }
                      ),
                
                      SizedBox(
                        width: 100,
                        child: Text(
                          txtDuracao, // Atual Duracao
                          textAlign: TextAlign.center,
                        ),
                      ),                      
                
                      IconButton(
                        icon: const Icon(Icons.arrow_circle_right, size: 38),
                        onPressed: (){
                          // Chama função externa devido ao tamanho
                          // da lógica de validação
                          int novoValor = alteraDuracao(objPoder["duracao"], 1);
                          setState(() {
                            poder.alteraDuracao(novoValor);
                            txtDuracao = poder.returnStrDuracao();
                            // Talvez altere a ação
                            txtAcao = poder.returnStrAcao();

                            // Atualiza o objeto e os custos
                            objPoder = poder.retornaObj();
                          });
                        }
                      ),
                    ],
                  )],
                ),
              ),

              const SizedBox(height: 30),

              //***************************************************
              //# Widgets Ofensivos CD, Acerto
              //***************************************************

              poder is EfeitoOfensivo ? 
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceAround,
                  direction: Axis.horizontal,
                  children: [

                    // CD

                    SizedBox(
                      child: Text('CD: ${objPoder["cd"]}',
                        style: const TextStyle(
                          fontSize: 35,
                          fontWeight: FontWeight.bold,
                          
                        )
                      ),
                    ),

                    // ACERTO

                    objPoder["alcance"]!= null && objPoder["alcance"] != 3 ? TextButton(
                        child: Text('Acerto $bonusAtaque',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.normal,
                        ),),
                        onPressed: () async{
                          
                          if(poder is EfeitoOfensivo){
                            // chama um popupItem
                            int? valor = await abrirPopup<int>(
                                context,
                                PoupInputIntValue(intValue: acurado, titulo: 'Valor de Acerto'),
                            );
                            // Voltar do sistema devolve null: mantém o acerto
                            if(valor == null) return;
                            acurado = valor;
                            setState(() {
                              EfeitoOfensivo poderOfensivo = poder as EfeitoOfensivo;
                              poderOfensivo.addBonus(acurado);
                              bonusAtaque = poderOfensivo.totalBonusAcerto();
                            });
                          }
                      }
                    ) : const SizedBox(),

                    // BASEADO EM FORÇA (apenas para dano) 

                    poder is EfeitoDano ?
                      Column(
                        children: [
                          const Text("Baseado em Força"),
                          Checkbox(
                            value: baseadoEmForca,
                            onChanged: (value) => setState((){
                              baseadoEmForca = value!;
                              EfeitoDano objectDano = poder as EfeitoDano;
                              objectDano.baseadoForca = baseadoEmForca;
                            }),
                          )
                        ],
                      ): const SizedBox(),
                  ],
                ),
              ) : const SizedBox(),

              // Checa se o efeito exige descrição
              descricao ? 
                Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    //inputTextDesc
                    TextField(
                        controller: inputTextDesc,
                        decoration: const InputDecoration(hintText: 'Descrição'),
                        onChanged: (String value) {
                          poder.desc = value;
                          objPoder["descricao"] = value;
                        },
                    ),
                  ],
                )
              : const SizedBox(),

              const SizedBox(height: 30),

              //***************************************************
              //# Campos de Condições pra Aflições
              //***************************************************

              poder is EfeitoAflicao ? Wrap(
                alignment: WrapAlignment.spaceEvenly,
                direction: Axis.horizontal,
                spacing: 10.0, // Espaço horizontal entre os itens
                runSpacing: 15.0, // Espaço vertical entre as linhas                  
                children: [
                  SizedBox(
                    width: 200,
                    child: TextField(
                      controller: priCondica,
                      enabled: (poder as EfeitoAflicao).condicaoAtiva(0),
                      onChanged: (String value){
                        // Força o cast
                        EfeitoAflicao poderCompra = poder as EfeitoAflicao;
                        poderCompra.addCondicao(0, value);
                      },
                      decoration: const InputDecoration(hintText: 'Primeira Condição'),
                    ),
                  ),
              
                  SizedBox(
                    width: 200,
                    child: TextField(
                      controller: segCondica,
                      enabled: (poder as EfeitoAflicao).condicaoAtiva(1),
                      onChanged: (String value){
                        // Força o cast
                        EfeitoAflicao poderCompra = poder as EfeitoAflicao;
                        poderCompra.addCondicao(1, value);                        
                      },
                      decoration: const InputDecoration(hintText: 'Segunda Condição',),
                    ),
                  ),
              
                  SizedBox(
                    width: 200,
                    child: TextField(
                      controller: terCondica,
                      enabled: (poder as EfeitoAflicao).condicaoAtiva(2),
                      onChanged: (String value){
                        // Força o cast
                        EfeitoAflicao poderCompra = poder as EfeitoAflicao;
                        poderCompra.addCondicao(2, value);
                      },
                      decoration: const InputDecoration(hintText: 'Terceira Condição',),
                    ),
                  )
                ],
              ) : const SizedBox(),

              const SizedBox(height: 30),

              //***************************************************
              //# Campos de Compra (Especifico pra alguns efeitos)
              //***************************************************
              
              poder is EfeitoEscolha ? Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).colorScheme.primary),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.20,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: compra.length,
                        itemBuilder: (BuildContext context, int index) {
                          return ListTile(
                            title: Row(
                              children: [
                                // Identifica a opção comprada
                                Flexible(child: Text('${compra[index]["desc"]} ${compra[index]["valor"]}')),

                                // Input de Descrição *se tiver
                                // (divide a linha com o nome em vez de 20% da tela)
                                if(compra[index]["espec"] != null && compra[index]["espec"]) ...[
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: TextField(
                                        controller: listInputOption[index],
                                        onChanged: (String value){
                                          // Força o cast
                                          EfeitoEscolha poderCompra = poder as EfeitoEscolha;
                                          poderCompra.setOptDesc(compra[index]["ID"], value);
                                          poder.reinstanciarMetodo(poderCompra.retornaObj());
                                        },
                                        decoration: const InputDecoration(
                                          hintText: '',
                                        ),
                                      
                                      ),
                                    ),
                                ],
                              ]
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () =>{
                                setState(() {
                                  // força um cast para acessar metodos de compra
                                  EfeitoEscolha poderCompra = poder as EfeitoEscolha;
                                  
                                  poderCompra.rmOpt(compra[index]["ID"]);
                                  listInputOption.removeAt(index);
                                  compra = poder.retornaObj()["opt"];
                                  
                                  
                                  // Atualiza o objeto inteiro
                                  objPoder = poder.retornaObj();
                                })
                              },
                              ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextButton(
                        child: Text('Adicionar Compra de ${objPoder["efeito"]}'),
                        onPressed: () async => {
                          await abrirPopup(context, AddOptCompra()).then((result)=>{
                            // Atualizar a Lista do Que Saiu
                            setState(() {
                              compra = poder.retornaObj()["opt"];
                              while(compra.length > listInputOption.length){
                                listInputOption.add(TextEditingController());
                              }
                              // Atualiza o objeto inteiro
                              objPoder = poder.retornaObj();
                            })
                          })
                        },
                      ),
                    ),
                  ],
                ),
              ) : const SizedBox(),

              //# Caracteristica Aumentada ou Habilidade Aumentada
              poder is EfeitoBonus && poder is! EfeitoCrescimento ? Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).colorScheme.primary),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.35,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: caractAumentada.length,
                        itemBuilder: (BuildContext context, int index) {
                          return ListTile(
                            title: Row(
                              children: [
                                // Identifica a opção comprada
                                TextButton(
                                  child: Text('${caractAumentada[index]["nome"]} ${caractAumentada[index]["valor"]}'),
                                  onPressed: () async{
                                      EfeitoBonus poderBonus = poder as EfeitoBonus;
                                      await abrirPopup<int>(
                                        context,
                                        PoupInputIntValue(
                                          iniValor: 0,
                                          intValue: caractAumentada[index]["valor"],
                                          titulo: "Valor de ${caractAumentada[index]["nome"]}"
                                        ),
                                      ).then((result){
                                        // Atualizar a Lista do Que Saiu (voltar do sistema: null, nada muda)
                                        if (result != null && poder is! EfeitoCrescimento){
                                          caractAumentada[index]["valor"] = result;
                                          poderBonus.addBonus(caractAumentada[index]);
                                          setState(() {                                            
                                            caractAumentada = [];
                                            caractAumentada.addAll(poderBonus.returnBonusList());
                                            objPoder = poder.retornaObj();
                                          });
                                        }
                                      });
                                  },
                                ),
                              ]
                            ),
                            
                            trailing:
                              poder is! EfeitoCrescimento ?
                                IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () =>{
                                  setState(() {
                                    EfeitoBonus poderBonus = poder as EfeitoBonus;
                                    poderBonus.removeIndexBonus(index);
                                    caractAumentada = [];
                                    caractAumentada.addAll(poderBonus.returnBonusList());
                                    objPoder = poder.retornaObj();
                                  })
                                },
                                ) : const SizedBox(),
                          );
                        },
                      ),
                    ),
                    poder is! EfeitoCrescimento ? 
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextButton(
                        child: Text('Adicionar Compra de ${objPoder["efeito"]}'),
                        onPressed: () async {

                          EfeitoBonus poderBonus = poder as EfeitoBonus;

                          await abrirPopup<Map>(context, AddCaractAumet(caracteristica:{})).then((result){
                            // Atualizar a Lista do Que Saiu (voltar do sistema: null, nada muda)
                            if(result != null && result.isNotEmpty ){
                              // Verifica se já foi adicionado
                              poderBonus.addBonus(result);
                              setState(() {
                                caractAumentada = [];
                                caractAumentada.addAll(poderBonus.returnBonusList());
                                objPoder = poder.retornaObj();
                              });
                            }
                            
                          });
                        },
                      ),
                    ) : const SizedBox(),
                  ],
                ),
              ) : const SizedBox(),

              const SizedBox(height: 30),

              //********************************
              //# Campos de Extra e Falha
              //********************************
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).colorScheme.primary),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.40, // 40% da altura da tela,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: modificadores.length,
                        itemBuilder: (BuildContext context, int index) {
                          return ListTile(
                            title: Row(
                              children: [
                                // Identifica o Modificador
                                Flexible(child: Text('${modificadores[index]["nome"]} ${modificadores[index]["grad"] > 1 ? modificadores[index]["grad"] : ''}')),

                                // Input de Descrição *se tiver
                                // (divide a linha com o nome em vez de 20% da tela)
                                if(modificadores[index]["desc"]) ...[
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: TextField(
                                        controller: listInputModText[index],
                                        onChanged: (value){
                                         
                                          poder.setDescMod(modificadores[index]["m_id"], value);
                                          
                                        },
                                        decoration: const InputDecoration(  
                                          hintText: '',
                                        ),
                                      
                                      ),
                                    ),
                                ],
                              ]
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () =>{
                                setState(() {
                                  poder.delModificador(modificadores[index]["m_id"]);
                                  listInputModText.removeAt(index);
                                  modificadores = poder.retornaObj()["modificadores"];
                                  
                                  // Atualiza o objeto inteiro
                                  objPoder = poder.retornaObj();
                                })
                              },
                              ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextButton(
                        child: const Text('Adicionar Modificador'),
                        onPressed: () async => {
                          await abrirPopup(context, AddModificadorSelecionador(etiquetas: Efeito.gruposModificadores(poder))).then((result)=>{
                            // Atualizar a Lista do Que Saiu
                            setState(() {
                              modificadores = objPoder["modificadores"];

                              while(modificadores.length > listInputModText.length){
                                listInputModText.add(TextEditingController());
                              }
                              // Atualiza o objeto inteiro
                              objPoder = poder.retornaObj();

                            })
                          })
                        },
                      ),
                    ),
                  ],
                ),
              ),

              //********************************
              //# Limitação de Grau (Aflição)
              //********************************
              if(poder is EfeitoAflicao) ...[
                // Uma linha só em telas largas; quebra em lista no celular
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 10.0,
                  children: [
                    _checkLimiteGrau(EfeitoAflicao.semTerceira,
                      'Remover 3ª condição', 'Grau Limitado (-1 por graduação)'),
                    _checkLimiteGrau(EfeitoAflicao.semSegundaTerceira,
                      'Remover 2ª e 3ª condição', 'Grau Limitado 2 (-2 por graduação)'),
                    _checkLimiteGrau(EfeitoAflicao.apenasTerceira,
                      'Remover 1ª e 2ª condição', 'Limitado a Terceiro Grau (-1 por graduação)'),
                  ],
                )
              ],

              if(poder is EfeitoDano) ...[
                // Uma linha só em telas largas; quebra em lista no celular
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 10.0,
                  children: [
                    _alterarSalvamentoDano('Resistência'),
                    _alterarSalvamentoDano('Vontade'),
                    _alterarSalvamentoDano('Fortitude'),

                  ],
                )
              ],


              const SizedBox(height: 30),

              //# Pontos Gastos */
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${objPoder["custo"]} pontos de poder',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)
                  )
                ],
              )

            ],
          ),
        ),
      )),
      ),
    );
  }
}