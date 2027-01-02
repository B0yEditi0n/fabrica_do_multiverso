// Tema branco: escolhido em Configurações, aplicado na hora e guardado.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fabrica_do_multiverso/main.dart';
import 'package:fabrica_do_multiverso/script/armazenamento.dart';
import 'package:fabrica_do_multiverso/script/configuracao.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory pasta;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Configuracao.tema.value = ThemeMode.dark;
    pasta = await Directory.systemTemp.createTemp('fabrica_config_');
    Armazenamento.pastaTeste = pasta;
    personagem = Ficha();
    await personagem.init();
  });

  tearDown(() async {
    Armazenamento.pastaTeste = null;
    await pasta.delete(recursive: true);
  });

  testWidgets('o menu Configurações troca o tema e guarda a escolha',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FabricaHerois());
    await tester.pump();
    ThemeData tema() => Theme.of(tester.element(find.byType(ScreenInicial)));
    expect(tema().brightness, Brightness.dark);

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Branco'));
    await tester.pumpAndSettle();
    expect(tema().brightness, Brightness.light);
    expect(tema().scaffoldBackgroundColor, Colors.white);

    Configuracao.tema.value = ThemeMode.dark;
    await Configuracao.carregar();
    expect(Configuracao.tema.value, ThemeMode.light);

    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(tema().brightness, Brightness.dark);
  });
}
