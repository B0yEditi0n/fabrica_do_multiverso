import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/screens/components/botao_ajuda.dart';
import 'package:flutter/services.dart';

// Biblioteca de Habilidades
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/habilidades/lib_habilidades.dart';

class ScreenHabilidades extends StatefulWidget {
  const ScreenHabilidades({super.key});
  @override
  _ScreenHabilidadesState createState() => _ScreenHabilidadesState();
}

class _ScreenHabilidadesState extends State<ScreenHabilidades> {
  List<Map> listHabilidade = [];
  Habilidade currentHabi = Habilidade();
  int custoTotal = 0;

  List<int> bonusTotal = [];
  List<TextEditingController> listInputs = [];

  //* Constante de estilo
  TextStyle headHabilidade = const TextStyle(fontFamily: "Impact", height: 45);
  @override
  void initState() {
    super.initState();
    _initProg();
    _initialStete();
  }

  _initProg() {
    List classHabilidades = personagem.habilidades.listHab;
    for (Map mapHabilidades in classHabilidades) {
      listHabilidade.add(mapHabilidades);
    }
  }

  _initialStete() {
    setState(() {
      // define custo total
      custoTotal = personagem.habilidades.calculaTotal();

      // Instancia campos de input
      for (Map l in listHabilidade) {
        Habilidade objHabili = Habilidade();
        objHabili.initObject(l);
        if(l["ausente"] != true){ // Caso seja ausente o valor
          listInputs.add(TextEditingController(text: l["valor"].toString()));
        }else{
          listInputs.add(TextEditingController(text: '-'));
        }
        bonusTotal.add(objHabili.valorTotal());
      }
    });
    return 1;
  }

  @override
  void dispose() {
    //! adição do Chat GPT ao código
    // Certifica-se de descartar todos os controladores ao finalizar
    for (var controller in listInputs) {
      controller.dispose();
    }
    super.dispose();
  }

  // Campo de valor da habilidade (mesmo no celular e no computador)
  Widget _campo(int index) {
    return TextField(
      controller: listInputs[index],
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: false),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
      ],
      onChanged: ((value) => {
        currentHabi = personagem.habilidades.getIndex(index),
        if (
          int.tryParse(value) != null &&
          int.parse(value) >= -5
          ){
          currentHabi.valor = int.parse(value),
          currentHabi.ausente = false,
        }else if (
          ( value == '-' ) || 
          (int.tryParse(value) != null && int.parse(value) < -5)
          ){
          currentHabi.valor = -5,
          currentHabi.ausente = true,
        },

        personagem.habilidades.listHab[index] = currentHabi.objHabilidade(),

        setState(() {
          bonusTotal[index] = currentHabi.valorTotal();
          custoTotal = personagem.habilidades.calculaTotal();                          
        }),

      }),
    );
  }

  Widget _cartaoDesktop(int index) {
    bool ausente = personagem.habilidades.listHab[index]["ausente"] == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    listHabilidade[index]["nome"],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                BotaoAjuda(modulo: 'habilidades', id: listHabilidade[index]["id"]),
              ],
            ),
            SizedBox(width: 120, child: _campo(index)),
            const SizedBox(height: 8),
            Text(
              ausente ? "Ausente" : "Valor total ${bonusTotal[index]}",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _layoutDesktop() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habilidades'),
        leading: botaoVoltar(context),
        actions: [TotalBarra('Total: $custoTotal')],
      ),
      body: LarguraMaxima(
        maxima: 1100,
        child: GridView.builder(
          padding: paddingDesktop,
          gridDelegate: gradeDesktop(larguraItem: 260, alturaItem: 170),
          itemCount: listHabilidade.length,
          itemBuilder: (context, index) => _cartaoDesktop(index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ehDesktop(context)) return _layoutDesktop();

    // Obtém a largura da tela
    double screenWidth = MediaQuery.of(context).size.width; // print(screenWidth); // deixar guardado para futuros debug
    // Define o número de colunas com base na largura da tela
    int crossAxisCount = 2;

    // 2 colunas para telas maiores, 1 para menores
    crossAxisCount = screenWidth > 1000 ? 2 : 1;
    

    return Scaffold(
        appBar: AppBar(
          //backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('Habilidades'),
          leading: botaoVoltar(context),
        ),
        body: SafeArea(child: Column(
          children: [
          // Grid de habilidades
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 16.0),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount, // Define o número de colunas
                mainAxisSpacing: 2.8,
                crossAxisSpacing: 16,
                // Altura fixa: em celulares estreitos a proporção cortava o conteúdo
                mainAxisExtent: 110,
              ),
              itemCount: listHabilidade.length,
              itemBuilder: (context, index) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          listHabilidade[index]["nome"],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        BotaoAjuda(modulo: 'habilidades', id: listHabilidade[index]["id"]),
                      ],
                    ),
                    _campo(index),

                    // Bonus total da habilidade
                    personagem.habilidades.listHab[index]["ausente"]
                    ? const Text("-")
                    : Text("Valor total ${bonusTotal[index]}")
                  ],
                );
              },
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(15.0),
            child: SizedBox(
              child: Text('Total: ${custoTotal.toString()}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))
            ),
          )
        ]
      ))
    );
  }
}
