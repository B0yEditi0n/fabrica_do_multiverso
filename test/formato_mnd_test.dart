// Formato .mnd: gravação, leitura, abertura pelo sistema e associação no Linux.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fabrica_do_multiverso/main.dart';
import 'package:fabrica_do_multiverso/script/armazenamento.dart';
import 'package:fabrica_do_multiverso/script/arquivo_externo.dart';
import 'package:fabrica_do_multiverso/script/download.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/formato_mnd.dart';
import 'package:fabrica_do_multiverso/script/registro_linux.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory pasta;

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('fabrica_mnd_');
    Armazenamento.pastaTeste = Directory('${pasta.path}/guardada');
    // Um catálogo lido no relógio simulado de um teste nunca termina no outro
    rootBundle.clear();
    personagem = Ficha();
    await personagem.init();
    rootBundle.clear();
  });

  tearDown(() async {
    Armazenamento.pastaTeste = null;
    await pasta.delete(recursive: true);
  });

  Map fichaDe(String nome) {
    personagem.nomePersonagem = nome;
    return jsonDecode(jsonEncode(personagem.returnObjJson()));
  }

  test('.mnd guarda ficha e imagem, e se identifica pelo conteúdo', () async {
    final Uint8List mnd = FormatoMnd.montar(fichaDe('Ação "X"'), [1, 2, 3]);

    // Posição fixa: é o que o sistema usa para reconhecer o tipo
    expect(ascii.decode(mnd.sublist(30, 30 + 25)), 'mimetypeapplication/x-mnd');

    final Download leitura = Download();
    final Map lida = await leitura.lerBytes(mnd);
    expect(leitura.erro, '');
    expect(lida["pesonagem"]["nome"], 'Ação "X"');
    expect(leitura.img, [1, 2, 3]);
  });

  test('fichas antigas .zip e .json continuam abrindo', () async {
    final List<int> texto = utf8.encode(jsonEncode(fichaDe('Antiga')));
    final List<int> zip = ZipEncoder()
        .encode(Archive()..addFile(ArchiveFile('ficha.json', texto.length, texto)))!;

    expect((await Download().lerBytes(zip))["pesonagem"]["nome"], 'Antiga');
    expect((await Download().lerBytes(texto))["pesonagem"]["nome"], 'Antiga');
  });

  test('arquivo que não é ficha devolve vazio e explica o erro', () async {
    for (final List<int> bytes in [
      <int>[],
      [0xFF, 0xFE, 0x00, 0x10],
      [0x50, 0x4B, 3, 4, 0, 0],
      utf8.encode('{"outra": "coisa"}'),
      utf8.encode('[1, 2]'),
    ]) {
      final Download leitura = Download();
      expect(await leitura.lerBytes(bytes), isEmpty);
      expect(leitura.erro, isNotEmpty);
    }
  });

  test('nome do arquivo e extensão', () {
    expect(FormatoMnd.nomeArquivo('Aurora: a/b', 10), 'Aurora_ a_b NP 10.mnd');
    expect(FormatoMnd.nomeArquivo('  ', 8), 'ficha NP 8.mnd');
    expect(FormatoMnd.comExtensao('/x/heroi'), '/x/heroi.mnd');
    expect(FormatoMnd.comExtensao('/x/heroi.MND'), '/x/heroi.MND');
  });

  test('arquivo recebido por argumento é entregue uma única vez', () async {
    final File arquivo = File('${pasta.path}/meu herói.mnd');
    await arquivo.writeAsBytes([7, 8]);

    for (final String arg in [arquivo.path, arquivo.uri.toString()]) {
      ArquivoExterno.lerArgumentos(['--opcao', arg]);
      expect(await ArquivoExterno.pegar(), [7, 8]);
      expect(await ArquivoExterno.pegar(), isNull);
    }
  });

  group('abrir pelo sistema', () {
    Future<void> assentar(WidgetTester tester) async {
      for (int i = 0; i < 40; i++) {
        await tester.runAsync(
            () => Future.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();
    }

    Future<void> abrir(WidgetTester tester, {required String atual}) async {
      await tester.runAsync(() async {
        final File arquivo = File('${pasta.path}/nova.mnd');
        await arquivo.writeAsBytes(FormatoMnd.montar(fichaDe('Nova'), []));
        ArquivoExterno.lerArgumentos([arquivo.path]);
        personagem.nomePersonagem = atual;
      });
      await tester.pumpWidget(FabricaHerois());
      await assentar(tester);
    }

    testWidgets('sem ficha em andamento abre direto', (tester) async {
      await abrir(tester, atual: '');
      expect(find.text('Abrir ficha'), findsNothing);
      expect(personagem.nomePersonagem, 'Nova');
    });

    testWidgets('pergunta antes de substituir a ficha atual', (tester) async {
      await abrir(tester, atual: 'Atual');
      expect(personagem.nomePersonagem, 'Atual');
      await tester.tap(find.text('Substituir'));
      await assentar(tester);
      expect(personagem.nomePersonagem, 'Nova');
    });

    testWidgets('cancelar mantém a ficha atual', (tester) async {
      await abrir(tester, atual: 'Atual');
      await tester.tap(find.text('Cancelar'));
      await assentar(tester);
      expect(personagem.nomePersonagem, 'Atual');
    });
  });

  test('Linux: copia os modelos uma vez e aponta para o executável', () async {
    final Directory modelos = Directory('linux/integracao');
    final Directory dados = Directory('${pasta.path}/share');

    expect(await RegistroLinux.copiar(modelos, dados, '/opt/a b/app'), true);
    expect(await RegistroLinux.copiar(modelos, dados, '/opt/a b/app'), false);
    // Pasta do programa movida: o atalho é refeito
    expect(await RegistroLinux.copiar(modelos, dados, '/outro/app'), true);

    final String atalho = await File(
            '${dados.path}/applications/com.example.fabrica_do_multiverso.desktop')
        .readAsString();
    expect(atalho, contains('Exec="/outro/app" %f'));
    expect(RegistroLinux.escaparExec(r'/a$b/100%'), r'"/a\\$b/100%%"');
  });
}
