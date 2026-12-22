import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fabrica_do_multiverso/screens/components/layout_responsivo.dart';
import 'package:fabrica_do_multiverso/screens/components/botao_ajuda.dart';
import 'package:flutter/services.dart';

// Biblioteca de Defesas
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/defesas/lib_defesas.dart';

class ScreenDefesas extends StatefulWidget {
  const ScreenDefesas({super.key});
  @override
  _ScreenDefesasState createState() => _ScreenDefesasState();
}

class _ScreenDefesasState extends State<ScreenDefesas> {
  List<Map> listDefesa = [];
  Defesa defesa = Defesa();
  int custoTotal = 0;

  List<TextEditingController> listInputs = [];

  //* Constante de estilo
  TextStyle headDefesas = const TextStyle(fontFamily: "Impact", height: 45);

  @override
  void initState() {
    super.initState();
    _initProg();
    _initialStete();
  }

  _initProg() {
    List classDefesas = personagem.defesas.listaDefesas;
    for (Map mapDefesas in classDefesas) {
      listDefesa.add(mapDefesas);
    }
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
  
  _updateValues(){
    custoTotal = personagem.defesas.calculaTotal();
  }
  _initialStete() {
    setState(() {
      // define custo total
      custoTotal = personagem.defesas.calculaTotal();

      // Instancia campos de input
      for (Map d in listDefesa) {
        if(!d["imune"]){ // Caso seja imune
          listInputs.add(TextEditingController(text: d["valor"].toString()));
        }else{
          listInputs.add(TextEditingController(text: "imune"));
        }
      }
    });
    return 1;
  }

  void _alterarValor(int index, String value) {
    if (int.tryParse(value) != null) {
      personagem.defesas.listaDefesas[index]["valor"] = int.parse(value);
    }
    setState(() {
      custoTotal = personagem.defesas.calculaTotal();
    });
  }

  Widget _cartaoDesktop(int index) {
    Defesa defesa = Defesa();
    // Coloca uma exessão para Resistência
    if (listDefesa[index]["id"] == "D004") defesa = Resistencia();
    defesa.init(listDefesa[index]);
    final bool resistencia = listDefesa[index]["id"] == "D004";
    final ColorScheme cores = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    listDefesa[index]["nome"],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                BotaoAjuda(modulo: 'defesas', id: listDefesa[index]["id"]),
              ],
            ),
            const SizedBox(height: 8),
            // Resistência não tem campo: não pode ser comprada
            resistencia
                ? SizedBox(
                    height: 48,
                    child: Center(
                      child: Text('Não é comprada diretamente',
                          style: TextStyle(color: cores.onSurfaceVariant)),
                    ),
                  )
                : SizedBox(
                    width: 120,
                    child: TextField(
                      controller: listInputs[index],
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      enabled: !listDefesa[index]["imune"],
                      textAlign: TextAlign.center,
                      onChanged: (value) => _alterarValor(index, value),
                    ),
                  ),
            const SizedBox(height: 8),
            Text(
              "Total ${defesa.bonusTotal()}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _layoutDesktop() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Defesas'),
        leading: botaoVoltar(context),
        actions: [TotalBarra('Total: $custoTotal')],
      ),
      body: LarguraMaxima(
        maxima: 1100,
        child: GridView.builder(
          padding: paddingDesktop,
          gridDelegate: gradeDesktop(larguraItem: 300, alturaItem: 180),
          itemCount: listDefesa.length,
          itemBuilder: (context, index) => _cartaoDesktop(index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ehDesktop(context)) return _layoutDesktop();

    return Scaffold(
        appBar: AppBar(
          //backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('Defesas'),
          leading: botaoVoltar(context),
        ),
        body: SafeArea(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
          // Grid de Defesas
          Expanded(
            child: ListView.builder(
              itemCount: listDefesa.length,
              itemBuilder: (context, index) {
                Defesa defesa = Defesa();
                // Coloca uma exessão para Resistência
                listDefesa[index]["id"] == "D004" ? defesa = Resistencia() : null;
                defesa.init(listDefesa[index]);
                
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(listDefesa[index]["nome"]),
                          BotaoAjuda(modulo: 'defesas', id: listDefesa[index]["id"]),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        spacing: 10,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Evita que resistência tenha um input
                          listDefesa[index]["id"] != "D004"
                          ? SizedBox(
                            width: 90, // campo largo o bastante para tocar
                            child: 
                              TextField(
                              controller: listInputs[index],
                              keyboardType: TextInputType.number,
                              inputFormatters: <TextInputFormatter>[
                                  FilteringTextInputFormatter.digitsOnly
                              ],
                              enabled: !listDefesa[index]["imune"],
                              textAlign: TextAlign.center,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (value) => _alterarValor(index, value),
                            ),
                          ) : const SizedBox(),

                          /*listDefesa[index]["id"] != "D004"
                            ? const SizedBox(width: 10)
                            : const SizedBox(),*/

                          Text("Total: ${defesa.bonusTotal()}"),
                        ],
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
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
