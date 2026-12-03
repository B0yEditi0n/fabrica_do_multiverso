import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fabrica_do_multiverso/screens/components/botao_ajuda.dart';

void main() {
  final dados = <String, dynamic>{
    'habilidades': {
      'FOR': {'nome': 'Força', 'url': 'https://exemplo.com/forca'},
      'VIG': {'nome': 'Vigor', 'url': ''},
      'AGI': {'nome': 'Agilidade', 'url': '   '},
    },
  };

  test('URL preenchida é retornada', () {
    expect(LinksAjuda.url(dados, 'habilidades', 'FOR'), 'https://exemplo.com/forca');
  });

  test('URL vazia, ID ou módulo inexistente não mostram o botão', () {
    expect(LinksAjuda.url(dados, 'habilidades', 'VIG'), isNull);
    expect(LinksAjuda.url(dados, 'habilidades', 'AGI'), isNull);
    expect(LinksAjuda.url(dados, 'habilidades', 'XXX'), isNull);
    expect(LinksAjuda.url(dados, 'habilidades', null), isNull);
    expect(LinksAjuda.url(dados, 'efeitos', 'E001'), isNull);
  });

  test('pacotes (P###) e efeitos (E###) vão para módulos diferentes', () {
    expect(BotaoAjuda.moduloPoder('P003'), 'pacotes');
    expect(BotaoAjuda.moduloPoder('E001'), 'efeitos');
  });

  test('links_ajuda.json cobre todos os IDs dos catálogos', () {
    Map<String, dynamic> ler(String p) => {'_': jsonDecode(File(p).readAsStringSync())};
    final links = jsonDecode(File('assets/links_ajuda.json').readAsStringSync());
    void cobre(String asset, String modulo, String chave) {
      for (final item in ler(asset)['_'] as List) {
        expect((links[modulo] as Map).containsKey(item[chave]), isTrue,
            reason: '$modulo sem ${item[chave]}');
      }
    }
    cobre('assets/habilidades.json', 'habilidades', 'id');
    cobre('assets/defesas.json', 'defesas', 'id');
    cobre('assets/pericias.json', 'pericias', 'id');
    cobre('assets/vantagens.json', 'vantagens', 'id');
    cobre('assets/poderes/efeitos.json', 'efeitos', 'e_id');
    cobre('assets/poderes/pacotes.json', 'pacotes', 'e_id');
  });
}
