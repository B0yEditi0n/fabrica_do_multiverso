import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/screens/components/botao_ajuda.dart';
import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';
import 'package:flutter/services.dart';

// Popups
import 'package:fabrica_do_multiverso/screens/pericias/functions/addPericias.dart';

// Biblioteca de Pericias
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/pericias/lib_pericias.dart';

class ScreenPericias extends StatefulWidget {
  const ScreenPericias({super.key});
  @override
  _ScreenPericiasState createState() => _ScreenPericiasState();
}

class _ScreenPericiasState extends State<ScreenPericias> {
  List<Map> listaPercias = []; // Pericias Adiconais
  Pericia pericia = Pericia(); // Classe de Manipulação
  Map mapPericiaReturn = {};   // Mapa de Retorno
  int custoTotal = 0;          // Custo total

  List<TextEditingController> listInputs = [];

  //* Constante de estilo
  TextStyle headPericias = const TextStyle(fontFamily: "Impact", height: 45);

  @override
  void initState() {
    super.initState();
    _initProg();
    _initialStete();
  }

  void _initProg() {
    listaPercias = personagem.pericias.ListaPercias;
  }
  Future<bool> _updateTextInputList(){
    setState(() {
      // Adiciona e Remove input Text
      // conforme a quantidade de perícias
      if(listaPercias.length > listInputs.length){
        while(listaPercias.length > listInputs.length){
          listInputs.add(TextEditingController(text: "0"));
        }
      }else if(listaPercias.length < listInputs.length){
        while(listaPercias.length < listInputs.length){
          listInputs.removeLast();
        }
      }
    });
    
    return Future<bool>.value(true);
  }

  void _initialStete() {
    setState(() {
      // define custo total
      custoTotal = personagem.pericias.calculaTotal();

      // Instancia campos de input
      for (Map p in listaPercias) {
          listInputs.add(TextEditingController(text: p["valor"].toString()));
      }
    });
  }

  void appendNewListFields(){
    // anexa a lista
    if(mapPericiaReturn.isNotEmpty){
      // updateNewFields(){
      Pericia periAddicional;
      if(mapPericiaReturn["class"] == "PericiaAdiciona"){
        periAddicional = PericiaAdiciona();
      }else if(mapPericiaReturn["class"] == "PericiaAddAcerto"){
        periAddicional = PericiaAddAcerto();
      }else{
        // caso haja futuras Implementações
        periAddicional = Pericia();
      }

      periAddicional.init(mapPericiaReturn);

      setState((){
        listaPercias.add(periAddicional.returnObj());
      });
      _updateTextInputList();
      
      // Atualiza Lista de Bonus de Adição
      personagem.validador.updatePericiaBonus();

    }
  }

  void _alterarValor(int index, String value) {
    if (RegExp(r'^[0-9]').hasMatch(value)) {
      listaPercias[index]["valor"] = int.parse(value);
    }
    setState(() {
      custoTotal = personagem.pericias.calculaTotal();
    });

    // Atualiza Lista de Bonus de Adição
    personagem.validador.updatePericiaBonus();
  }

  void _remover(int index) {
    // Remove dos Poderes associados a esse bonus
    // (especialidades não têm idCriacao nem bônus em poderes)
    final String? idCriacao = listaPercias[index]["idCriacao"];
    if (idCriacao != null) {
      personagem.validador.deletePericiaWhere(idCriacao);
    }

    setState(() {
      listaPercias.removeAt(index);
      // Mantém os campos alinhados com a lista e o custo atualizado
      if (index < listInputs.length) {
        listInputs.removeAt(index);
      }
      custoTotal = personagem.pericias.calculaTotal();
    });
  }

  Future<void> _editar(int index) async {
    //? efetua o loading novament para alteração de pericias adicionais
    if (["PericiaAdiciona", "PericiaAddAcerto"].contains(listaPercias[index]["classe"])) {
      Map mapPericiaReturn;
      mapPericiaReturn = await abrirPopup<Map>(
            context, PopUpAddSkill(obj: listaPercias[index])
          ) ?? {};
      if (mapPericiaReturn.isNotEmpty) {
        if (mapPericiaReturn["remove"] == null || mapPericiaReturn["remove"] == false) {
          Pericia mntPericia;
          if (mapPericiaReturn["class"] == "PericiaAddAcerto") {
            mntPericia = PericiaAddAcerto();
          } else if (mapPericiaReturn["class"] == "PericiaAdiciona") {
            mntPericia = PericiaAdiciona();
          } else {
            mntPericia = Pericia();
          }

          mntPericia.init(mapPericiaReturn);

          setState(() {
            listaPercias[index] = mntPericia.returnObj();
          });
        } else if (mapPericiaReturn["remove"] == true) { // caso remove venha true é um pedido de remoção
          // Atualiza as Lista de perícias
          setState(() {
            listaPercias.removeAt(index);
          });
          _updateTextInputList();
        }

        // Atualiza Lista de Bonus de Adição
        personagem.validador.updatePericiaBonus();
      }
    }
  }

  Future<void> _adicionar() async {
    mapPericiaReturn = await abrirPopup<Map>(
          context, PopUpAddSkill(obj: {})
        ) ?? {};
    appendNewListFields();
  }

  Widget _cartaoDesktop(int index) {
    final Pericia pericia = Pericia();
    final bool editavel =
        ["PericiaAdiciona", "PericiaAddAcerto"].contains(listaPercias[index]["classe"]);
    final String nome = listaPercias[index]["escopo"] != null
        ? "${listaPercias[index]["nome"]}: (${listaPercias[index]["escopo"]})"
        : listaPercias[index]["nome"];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: editavel ? () => _editar(index) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                  BotaoAjuda(modulo: 'pericias', id: listaPercias[index]["id"]),
                  if (listaPercias[index]["classe"] != "Pericia")
                    IconButton(
                      tooltip: 'Remover perícia',
                      icon: const Icon(Icons.delete),
                      onPressed: () => _remover(index),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: index < listInputs.length
                        ? TextField(
                            controller: listInputs[index],
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(labelText: 'Grad.'),
                            onChanged: (value) => _alterarValor(index, value),
                          )
                        : const SizedBox(),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      pericia.init(listaPercias[index])
                          ? "Total ${pericia.bonusTotal()}"
                          : "Total",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _layoutDesktop() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perícias'),
        leading: botaoVoltar(context),
        actions: [TotalBarra('Total: $custoTotal')],
      ),
      body: LarguraMaxima(
        maxima: 1200,
        child: GridView.builder(
          padding: paddingDesktop,
          gridDelegate: gradeDesktop(larguraItem: 300, alturaItem: 140),
          itemCount: listaPercias.length,
          itemBuilder: (context, index) => _cartaoDesktop(index),
        ),
      ),
      floatingActionButton: botaoAdicionar(
        context,
        tooltip: 'Adicionar Poder',
        rotulo: 'Adicionar perícia',
        onPressed: _adicionar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ehDesktop(context)) return _layoutDesktop();

    double screenWidth = MediaQuery.of(context).size.width;
    //print(screenWidth); // deixar guardado para futuros debug
    int crossAxisCount = 2;
    crossAxisCount = screenWidth > 700 ? 2 : 1;
    return Scaffold(
        appBar: AppBar(
          //backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('Pericias'),
          leading: botaoVoltar(context),
        ),
        body: SafeArea(child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
            // Grid de Pericias
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: GridView.builder(
                  // Espaço no fim para o botão flutuante não cobrir o último item
                  padding: const EdgeInsets.only(bottom: 88),
                  //; configurações de grid
                  //; para deixar mais proximo de uma ficha 2 colunas de pericias
                   gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount, // Define o número de colunas
                    crossAxisSpacing: 8,  // Espaço horizontal entre os itens
                    mainAxisSpacing: 1.0,  // Espaço vertical entre os itens
                    // Altura fixa: a proporção cortava o item em celulares estreitos
                    mainAxisExtent: 150,
                                
                    
                  ),
                                
                  itemCount: listaPercias.length,
                  itemBuilder: (context, index){
                    Pericia pericia = Pericia();

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                                
                      child: GestureDetector(
                        // Área inteira do item responde ao toque
                        behavior: HitTestBehavior.opaque,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            //# Titulo da Perícia
                            Flexible(child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [

                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        listaPercias[index]["escopo"] != null
                                          ? "${listaPercias[index]["nome"]}: (${listaPercias[index]["escopo"]})"
                                          : listaPercias[index]["nome"],
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    BotaoAjuda(modulo: 'pericias', id: listaPercias[index]["id"]),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                SizedBox(
                                  height: 80,
                                  child: Row(
                                    // Largura conforme o conteúdo: o total não é cortado
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [

                                      SizedBox(
                                        width: 80,
                                        // # preenchimento da graduação
                                        child: index < listInputs.length ? 
                                        TextField(
                                          controller: listInputs[index],
                                          keyboardType: TextInputType.number,
                                          inputFormatters: <TextInputFormatter>[
                                            FilteringTextInputFormatter.digitsOnly
                                          ],
                                          textAlign: TextAlign.center,
                                          decoration: const InputDecoration(
                                            border: OutlineInputBorder(),
                                          ),
                                          onChanged: (value) => _alterarValor(index, value),
                                        ) : const SizedBox(),
                                      ),
                                  
                                      const SizedBox(width: 10),
                                      // o metodo init pode não carregar a tempo da chamda de bonusTotal
                                      // para evitar problemas refiz a chamada
                                      pericia.init(listaPercias[index])
                                        ? Text("Total: ${pericia.bonusTotal()}") 
                                        : const Text("Total: "), 
                                    ],
                                  ),
                                ),
                              ],
                            )),
                            listaPercias[index]["classe"] != "Pericia" ?
                            IconButton(
                              icon: const Icon(Icons.delete),

                              onPressed: () => _remover(index),
                            ) : const SizedBox(),
                          ],
                        ),

                        onTap: () => _editar(index),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: SizedBox(
                child: Text('Total: ${custoTotal.toString()}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
              ),
            )
          ]
                ),
        )),

      //# Botão de Adicionar novas Perícias
      floatingActionButton: botaoAdicionar(
        context,
        tooltip: 'Adicionar Poder',
        rotulo: 'Adicionar perícia',
        onPressed: _adicionar,
      ),
    );
  }
}



