// Testes do armazenamento local: o aplicativo guarda uma única ficha.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fabrica_do_multiverso/script/armazenamento.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory pasta;

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('fabrica_teste_');
    Armazenamento.pastaTeste = pasta;
    personagem = Ficha();
    await personagem.init();
  });

  tearDown(() async {
    Armazenamento.pastaTeste = null;
    await pasta.delete(recursive: true);
  });

  List<File> arquivos() => pasta.listSync(recursive: true).whereType<File>().toList();

  test('ficha em branco não é gravada', () async {
    expect(await Armazenamento.salvar(personagem), false);
    expect(await Armazenamento.carregar(), isNull);
  });

  test('salvar e carregar devolvem a mesma ficha', () async {
    personagem.nomePersonagem = 'Capitão "Teste"';
    personagem.np = 8;
    personagem.habilidades.getItem("FOR")["valor"] = 4;
    Uint8List imagem = Uint8List.fromList([1, 2, 3]);

    expect(await Armazenamento.salvar(personagem, imagem), true);

    Map dados = (await Armazenamento.carregar())!;
    Ficha outra = Ficha();
    await outra.reInit(dados["ficha"]);
    expect(outra.nomePersonagem, 'Capitão "Teste"');
    expect(outra.np, 8);
    expect(outra.habilidades.getItem("FOR")["valor"], 4);
    expect(dados["imagem"], imagem);
  });

  test('só existe uma ficha: salvar outra substitui a anterior', () async {
    personagem.nomePersonagem = 'A';
    await Armazenamento.salvar(personagem, Uint8List.fromList([1]));

    Ficha outra = Ficha();
    await outra.init();
    outra.nomePersonagem = 'B';
    await Armazenamento.salvar(outra);

    Map dados = (await Armazenamento.carregar())!;
    expect(dados["ficha"]["pesonagem"]["nome"], 'B');
    // A imagem da ficha anterior não sobra para a nova
    expect(dados["imagem"], isEmpty);
    expect(arquivos().length, 1);
  });

  test('ficha em branco não apaga a ficha guardada', () async {
    personagem.nomePersonagem = 'Guardada';
    await Armazenamento.salvar(personagem);

    Ficha branca = Ficha();
    await branca.init();
    expect(await Armazenamento.salvar(branca), false);
    expect((await Armazenamento.carregar())!["ficha"]["pesonagem"]["nome"],
        'Guardada');
  });

  test('limpar remove ficha e imagem', () async {
    personagem.nomePersonagem = 'Apagar';
    await Armazenamento.salvar(personagem, Uint8List.fromList([9]));
    await Armazenamento.limpar();

    expect(await Armazenamento.carregar(), isNull);
    expect(arquivos(), isEmpty);
  });

  test('gravações simultâneas não falham e a última prevalece', () async {
    final List<Future<bool>> gravacoes = [];
    for (int i = 1; i <= 20; i++) {
      personagem.nomePersonagem = 'Versão $i';
      gravacoes.add(Armazenamento.salvar(personagem));
    }
    expect(await Future.wait(gravacoes), everyElement(true));
    expect((await Armazenamento.carregar())!["ficha"]["pesonagem"]["nome"],
        'Versão 20');
  });

  test('uma gravação que falha não impede as seguintes', () async {
    personagem.nomePersonagem = 'Depois da falha';
    // Uma pasta no lugar do temporário faz a gravação falhar
    final Directory obstaculo = Directory('${pasta.path}/ficha.json.tmp');
    await obstaculo.create();
    await expectLater(Armazenamento.salvar(personagem),
        throwsA(isA<FileSystemException>()));
    await obstaculo.delete();
    expect(await Armazenamento.salvar(personagem), true);
  });

  test('arquivo corrompido abre em branco, sem derrubar o aplicativo',
      () async {
    await File('${pasta.path}/ficha.json').writeAsString('{nao e json');
    expect(await Armazenamento.carregar(), isNull);
  });

  group('SharedPreferences / localStorage (Web)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Armazenamento.usarPreferenciasTeste = true;
    });

    tearDown(() {
      Armazenamento.usarPreferenciasTeste = null;
    });

    test('ficha em branco não é gravada', () async {
      expect(await Armazenamento.salvar(personagem), false);
      expect(await Armazenamento.carregar(), isNull);
    });

    test('salvar e carregar devolvem a mesma ficha e imagem', () async {
      personagem.nomePersonagem = 'Heroína Web';
      personagem.np = 12;
      personagem.habilidades.getItem("AGI")["valor"] = 6;
      Uint8List imagem = Uint8List.fromList([10, 20, 30]);

      expect(await Armazenamento.salvar(personagem, imagem), true);

      Map dados = (await Armazenamento.carregar())!;
      Ficha outra = Ficha();
      await outra.reInit(dados["ficha"]);
      expect(outra.nomePersonagem, 'Heroína Web');
      expect(outra.np, 12);
      expect(outra.habilidades.getItem("AGI")["valor"], 6);
      expect(dados["imagem"], imagem);
    });

    test('salvar outra ficha substitui a anterior e remove imagem antiga',
        () async {
      personagem.nomePersonagem = 'A';
      await Armazenamento.salvar(personagem, Uint8List.fromList([1, 2]));

      Ficha outra = Ficha();
      await outra.init();
      outra.nomePersonagem = 'B';
      await Armazenamento.salvar(outra);

      Map dados = (await Armazenamento.carregar())!;
      expect(dados["ficha"]["pesonagem"]["nome"], 'B');
      expect(dados["imagem"], isEmpty);
    });

    test('ficha em branco não apaga a ficha guardada', () async {
      personagem.nomePersonagem = 'Guardada Web';
      await Armazenamento.salvar(personagem);

      Ficha branca = Ficha();
      await branca.init();
      expect(await Armazenamento.salvar(branca), false);
      expect((await Armazenamento.carregar())!["ficha"]["pesonagem"]["nome"],
          'Guardada Web');
    });

    test('limpar remove ficha e imagem', () async {
      personagem.nomePersonagem = 'Apagar Web';
      await Armazenamento.salvar(personagem, Uint8List.fromList([9]));
      await Armazenamento.limpar();

      expect(await Armazenamento.carregar(), isNull);
    });

    test('JSON corrompido abre em branco e imagem corrompida retorna vazia',
        () async {
      SharedPreferences.setMockInitialValues({
        'fabrica_multiverso_ficha': '{nao e json',
      });
      expect(await Armazenamento.carregar(), isNull);

      personagem.nomePersonagem = 'Com Imagem Ruim';
      await Armazenamento.salvar(personagem);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fabrica_multiverso_imagem', '@@@invalido@@@');

      Map dados = (await Armazenamento.carregar())!;
      expect(dados["ficha"]["pesonagem"]["nome"], 'Com Imagem Ruim');
      expect(dados["imagem"], isEmpty);
    });
  });
}
