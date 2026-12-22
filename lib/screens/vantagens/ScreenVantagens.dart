import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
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

  void _remover(int index) {
    // Vantagens concedidas por poder só saem junto com o poder
    if (addVantagens[index]["addByPower"] != true) {
      setState(() {
        addVantagens.removeAt(index);
        cutoTotal = personagem.vantagens.cutoTotal();
        // Devolve a vantagem removida à lista de disponíveis
        updateAvaliableAdvantage();
      });
    }
  }

  Future<void> _editar(int index) async {
    // Ao selecionar uma vantagem já adicionada
    if (addVantagens[index]["desc"] || addVantagens[index]["graduado"]) {
      objVantagems = {};
      objVantagems = await abrirPopup<Map>(
            context,
            // Edita uma cópia: cancelar não altera a vantagem da ficha
            PopUpAddVantagem(repertorioVantagens: vantagensDisponiveis, obj: Map.from(addVantagens[index]))
          ) ?? {};

      if (objVantagems.isNotEmpty) {
        addVantagens[index] = objVantagems;
        setState(() {
          cutoTotal = personagem.vantagens.cutoTotal();
        });
      }
    }
  }

  Future<void> _adicionar() async {
    objVantagems = {};
    objVantagems = await abrirPopup<Map>(
          context,
          PopUpAddVantagem(repertorioVantagens: vantagensDisponiveis, obj: {})
        ) ?? {};
    if (objVantagems.isNotEmpty) {
      _addNewAdvantage(objVantagems);
    }
    setState(() {
      cutoTotal = personagem.vantagens.cutoTotal();
    });
  }

  Widget _cartao(int index) {
    final ColorScheme cores = Theme.of(context).colorScheme;
    final Map v = addVantagens[index];
    final Vantagem atual = Vantagem();
    atual.init(v);
    final int grad = atual.returnTotalGrad();
    final bool editavel = v["desc"] == true || v["graduado"] == true;
    final bool porPoder = v["addByPower"] == true;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: editavel ? () => _editar(index) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      grad == 1 ? v["nome"] : "${v["nome"]} [$grad]",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    if (v["txtDec"].isNotEmpty || porPoder)
                      Text(
                        [
                          if (v["txtDec"].isNotEmpty) v["txtDec"],
                          if (porPoder) 'concedida por poder',
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: cores.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              BotaoAjuda(modulo: 'vantagens', id: v["id"]),
              IconButton(
                tooltip: porPoder ? 'Sai junto com o poder' : 'Remover vantagem',
                icon: const Icon(Icons.delete),
                onPressed: porPoder ? null : () => _remover(index),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vantagens'),
        leading: botaoVoltar(context),
        actions: [TotalBarra('Total: $cutoTotal')],
      ),
      body: LarguraMaxima(
        maxima: 1200,
        child: addVantagens.isEmpty
            ? const Center(child: Text('Nenhuma vantagem adicionada.'))
            : GridView.builder(
                padding: paddingLista(context),
                gridDelegate: gradeCartoes(context, larguraItem: 420, alturaItem: 96),
                itemCount: addVantagens.length,
                itemBuilder: (context, index) => _cartao(index),
              ),
      ),
      floatingActionButton: botaoAdicionar(
        tooltip: 'Adicionar Vantagem',
        rotulo: 'Adicionar vantagem',
        onPressed: _adicionar,
      ),
    );
  }
}
