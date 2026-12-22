// Perícia Aumentada (PB04) tem custo-base fracionário no catálogo (0.5):
// 1 ponto a cada 2 graduações. Antes o custo quebrava com
// "type 'double' is not a subtype of type 'int'".

import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_custos.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_efeitos.dart';

Future<EfeitoBonus> _periciaAumentada(Map<String, int> alvos) async {
  EfeitoBonus e = EfeitoBonus();
  await e.instanciarMetodo("Treino", "PB04");
  for (var a in alvos.entries) {
    e.addBonus({"id": a.key, "nome": a.key, "valor": a.value});
  }
  e.returnBonusList();
  return e;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    personagem = Ficha();
    await personagem.init();
  });

  test('custo-base fracionário vira a escala "1 a cada N"', () {
    expect(Efeito.custoBaseInteiro(0.5), 0);
    expect(Efeito.custoBaseInteiro(1 / 3), -1);
    expect(Efeito.custoBaseInteiro(2), 2);
    expect(Efeito.custoBaseInteiro(0), 0);
  });

  test('Perícia Aumentada custa 1 ponto a cada 2 graduações', () async {
    expect((await _periciaAumentada({"P001": 1})).custearAlteracoes(), 1);
    expect((await _periciaAumentada({"P001": 4})).custearAlteracoes(), 2);
    expect((await _periciaAumentada({"P001": 3, "P002": 2})).custearAlteracoes(), 3);
  });

  test('bônus da Perícia Aumentada chega à perícia e o custo entra no total',
      () async {
    EfeitoBonus e = await _periciaAumentada({"P001": 6});
    Map obj = e.retornaObj();
    personagem.poderes.poderesLista.add(obj);

    expect(obj["graduacao"], 6);
    expect(obj["custo"], 3);
    expect(CustoPoderes.totalPoderes(personagem.poderes.poderesLista), 3);
    Map acrobacias =
        personagem.pericias.ListaPercias.firstWhere((p) => p["id"] == "P001");
    expect((acrobacias["bonus"] as List).map((b) => b["valor"]), [6]);
  });
}
