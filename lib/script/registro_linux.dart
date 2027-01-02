import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb, kReleaseMode;

/*
  Linux: associa os arquivos .mnd ao aplicativo.

  O aplicativo é distribuído como uma pasta, sem instalador. Por isso ele
  mesmo copia para ~/.local/share o tipo de arquivo, os ícones e o atalho
  (modelos em linux/integracao, levados para data/integracao no build).
  Só grava o que mudou, por exemplo se a pasta do programa for movida.
*/
class RegistroLinux {
  static const String _atalho =
      'applications/com.example.fabrica_do_multiverso.desktop';

  // Destino em ~/.local/share -> modelo em data/integracao
  static const Map<String, String> _arquivos = {
    'mime/packages/fabrica-do-multiverso-mnd.xml': 'mnd.xml',
    'icons/hicolor/256x256/mimetypes/application-x-mnd.png':
        'application-x-mnd.png',
    'icons/hicolor/scalable/mimetypes/application-x-mnd.svg':
        'application-x-mnd.svg',
    'icons/hicolor/256x256/apps/fabrica_do_multiverso.png':
        'fabrica_do_multiverso.png',
    _atalho: 'fabrica_do_multiverso.desktop',
  };

  static Future<void> registrar() async {
    if (kIsWeb || !kReleaseMode || !Platform.isLinux) return;
    try {
      final Map<String, String> amb = Platform.environment;
      final String dados = (amb['XDG_DATA_HOME'] ?? '').isNotEmpty
          ? amb['XDG_DATA_HOME']!
          : '${amb['HOME']}/.local/share';
      final String executavel = Platform.resolvedExecutable;
      final Directory modelos =
          Directory('${File(executavel).parent.path}/data/integracao');
      if (!await modelos.exists()) return;

      final bool atalhoNovo = !await File('$dados/$_atalho').exists();
      if (!await copiar(modelos, Directory(dados), executavel)) return;

      await _rodar('update-mime-database', ['$dados/mime']);
      await _rodar('update-desktop-database', ['$dados/applications']);
      // Só na primeira vez: depois vale a escolha do usuário
      if (atalhoNovo) {
        await _rodar('xdg-mime',
            ['default', _atalho.split('/').last, 'application/x-mnd']);
      }
    } catch (e) {
      // A associação é um extra: sem ela o aplicativo funciona normalmente
      debugPrint('Falha ao associar os arquivos .mnd: $e');
    }
  }

  /// Copia os modelos para [dados]. Return: true se algum arquivo mudou.
  static Future<bool> copiar(
      Directory modelos, Directory dados, String executavel) async {
    bool mudou = false;
    for (final MapEntry<String, String> item in _arquivos.entries) {
      List<int> conteudo =
          await File('${modelos.path}/${item.value}').readAsBytes();
      if (item.key == _atalho) {
        conteudo = utf8.encode(utf8
            .decode(conteudo)
            .replaceAll('@EXECUTAVEL@', escaparExec(executavel)));
      }
      final File destino = File('${dados.path}/${item.key}');
      if (await destino.exists() &&
          _iguais(await destino.readAsBytes(), conteudo)) {
        continue;
      }
      await destino.parent.create(recursive: true);
      await destino.writeAsBytes(conteudo, flush: true);
      mudou = true;
    }
    return mudou;
  }

  /// Caminho entre aspas, com os escapes do campo Exec (Desktop Entry Spec):
  /// primeiro os das aspas, depois os de texto (a barra é dobrada) e o %.
  static String escaparExec(String caminho) {
    final String aspas = caminho.replaceAllMapped(
        RegExp(r'["`$\\]'), (m) => '\\${m[0]}');
    return '"${aspas.replaceAll(r'\', r'\\').replaceAll('%', '%%')}"';
  }

  static bool _iguais(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static Future<void> _rodar(String programa, List<String> args) async {
    try {
      await Process.run(programa, args);
    } on ProcessException catch (e) {
      debugPrint('$programa indisponível: ${e.message}');
    }
  }
}
