// Opções do efeito Movimento (E027): cada uma precisa de ID próprio, pois o
// popup e a remoção procuram a opção pelo ID.

import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cada opção de Movimento é adicionada, soma e é removida', () async {
    personagem = Ficha();
    await personagem.init();
    EfeitoCompra e = EfeitoCompra();
    await e.instanciarMetodo("Movimento", "E027");

    List opcoes = List.of(e.returnListOpt());
    expect(opcoes, isNotEmpty);
    expect(opcoes.map((o) => o["ID"]).toSet().length, opcoes.length);

    for (Map o in opcoes) {
      // Mesma busca do popup: pelo ID
      e.addOpt(opcoes.firstWhere((x) => x["ID"] == o["ID"]));
      Map obj = e.retornaObj();
      expect((obj["opt"] as List).single["desc"], o["desc"]);
      expect(obj["graduacao"], o["valor"]);
      e.rmOpt(o["ID"]);
      expect(e.retornaObj()["opt"], isEmpty);
    }
  });
}
