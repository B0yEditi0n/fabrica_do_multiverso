import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/botao_ajuda.dart';
import 'package:fabrica_do_multiverso/screens/components/abrir_popup.dart';
import 'package:flutter/services.dart'; 
// Bibliotecas
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/vantagens/lib_vantagens.dart';
// pop up
import 'package:fabrica_do_multiverso/screens/vantagens/functions/addVantagens.dart';

class ScreenVantagens extends StatefulWidget {
  const ScreenVantagens({super.key});
  @override
  State<ScreenVantagens> createState() => _ScreenVantagensState();
}

class _ScreenVantagensState extends State<ScreenVantagens> {
  int cutoTotal = 0;

  List repertorioVantagens = [];
  List vantagensDisponiveis = [];
  List addVantagens = personagem.vantagens.listaVantagens;
  
  Map objVantagems = {};

  // Carrega dados do JSON
  @override
  void initState() {
    //TODO: implement initState
    super.initState();
    _carregaDados();
  }
  void _carregaDados() async {
    // Mesmo catálogo usado pelo motor (tetos de graduação)
    // Cópias: o popup escreve nos mapas e o catálogo é compartilhado
    repertorioVantagens = (await Vantagem.carregarCatalogo()).map((v) => Map.from(v)).toList();
    
    // Checa o que já foi adicionado
    setState(() {
      cutoTotal = personagem.vantagens.cutoTotal();
    });

    // remove já adicionados
    updateAvaliableAdvantage();    
  }

  void _addNewAdvantage(Map obj){
    setState((){
      addVantagens.add(obj);
      cutoTotal = personagem.vantagens.cutoTotal();
      // Remove dos Disponíveis
      vantagensDisponiveis.removeWhere((v) => v["id"] == obj["id"]);
    });
  }
  void updateAvaliableAdvantage(){
    // refaz a list de vantagens disponíveis
    vantagensDisponiveis = [];
    vantagensDisponiveis.addAll(repertorioVantagens);
    for(Map addedVantage in addVantagens){
      vantagensDisponiveis.removeWhere((e) => addedVantage["id"] == e["id"]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        //backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Vantagens'),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async => {
              // Fecha A Aplicação & passando alterações
              Navigator.of(context).pop()
            }),
      ),

      body: SafeArea(child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              // Espaço no fim para o botão flutuante não cobrir o último item
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: addVantagens.length,
              itemBuilder: (BuildContext context, int index){

                Vantagem currentVatagem = Vantagem();
                currentVatagem.init(addVantagens[index]);
                
                return InkWell(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 10.0),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 15.0),
                            child: Row(children:[
                              Expanded(
                                child: 
                                currentVatagem.returnTotalGrad() == 1 
                                ? Text(
                                  "${addVantagens[index]["nome"]} ${addVantagens[index]["txtDec"].isNotEmpty
                                    ? '(${addVantagens[index]["txtDec"]})' 
                                    : ""
                                  }", 
                                textAlign: TextAlign.center,
                                )
                                : Text(
                                  "${addVantagens[index]["nome"]}[${currentVatagem.returnTotalGrad()}] ${addVantagens[index]["txtDec"].isNotEmpty 
                                    ? '(${addVantagens[index]["txtDec"]})' 
                                    : ""
                                  }", 
                                  textAlign: TextAlign.center,
                                )
                              ),
                              BotaoAjuda(modulo: 'vantagens', id: addVantagens[index]["id"]),
                              IconButton(
                              icon: const  Icon(Icons.delete),
                              onPressed: () =>{  
                                  // Vantagens concedidas por poder só saem junto com o poder
                                  if(addVantagens[index]["addByPower"] != true){
                                    setState(() {
                                      addVantagens.removeAt(index);
                                      cutoTotal = personagem.vantagens.cutoTotal();
                                      // Devolve a vantagem removida à lista de disponíveis
                                      updateAvaliableAdvantage();
                                    })
                                  }
                                  
                                }
                              ),
                            ]),
                          ),
                        ),
                      )
                    ]
                  ),
                  onTap: () async{
                    // Ao selecionar uma vantagem já adicionada
                    if(addVantagens[index]["desc"] 
                    || addVantagens[index]["graduado"]){
                      objVantagems = {};
                      objVantagems = await abrirPopup<Map>(
                        context,
                        // Edita uma cópia: cancelar não altera a vantagem da ficha
                        PopUpAddVantagem(repertorioVantagens: vantagensDisponiveis, obj: Map.from(addVantagens[index]))
                      ) ?? {};
                      
                      if(objVantagems.isNotEmpty){ 
                        addVantagens[index] = objVantagems;
                        setState(() {                        
                          cutoTotal = personagem.vantagens.cutoTotal();
                        });
                      }
                    }
                
                  },
                
                );
              },
              
            
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(15.0),
            child: Text("Total: ${cutoTotal.toString()}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          )
        ],
      )),

      floatingActionButton: FloatingActionButton(
        tooltip: 'Adicionar Vantagem',
        child: const Icon(Icons.add),
        onPressed: () async => {
          objVantagems = {},
          objVantagems = await abrirPopup<Map>(
            context,
            PopUpAddVantagem(repertorioVantagens: vantagensDisponiveis, obj: {})
          ) ?? {},
          if(objVantagems.isNotEmpty){ _addNewAdvantage(objVantagems) },
          setState((){
            cutoTotal = personagem.vantagens.cutoTotal();
          })
        },
      ),
    );
  }
}