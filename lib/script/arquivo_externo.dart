import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/*
  Ficha aberta pelo sistema (duplo clique ou "Abrir com"):
    - Windows/Linux: o caminho chega como argumento do programa.
    - Android: o MainActivity lê o conteúdo e entrega os bytes pelo canal.
*/
class ArquivoExterno {
  static const MethodChannel canal =
      MethodChannel('fabrica_do_multiverso/arquivo');

  static String? _caminho;

  static bool get _android => !kIsWeb && Platform.isAndroid;

  static void lerArgumentos(List<String> args) {
    for (final String arg in args) {
      if (arg.isEmpty || arg.startsWith('-')) continue;
      _caminho =
          arg.startsWith('file://') ? Uri.parse(arg).toFilePath() : arg;
      return;
    }
  }

  /// Bytes do arquivo que o sistema pediu para abrir, uma única vez.
  /// Null se não houver. Lança exceção se o arquivo não puder ser lido.
  static Future<Uint8List?> pegar() async {
    if (_android) return canal.invokeMethod<Uint8List>('pegar');

    final String? caminho = _caminho;
    _caminho = null;
    return caminho == null ? null : File(caminho).readAsBytes();
  }

  /// Android: avisa quando outro arquivo é aberto com o aplicativo em uso.
  static void aoChegar(void Function()? aviso) {
    if (!_android) return;
    canal.setMethodCallHandler(aviso == null
        ? null
        : (chamada) async {
            if (chamada.method == 'chegou') aviso();
          });
  }

  /// Android: grava pelo seletor do sistema. O file_picker identifica o
  /// conteúdo como ZIP e o Android acrescentaria ".zip" ao nome.
  static Future<void> salvarAndroid(String nome, Uint8List bytes) =>
      canal.invokeMethod<void>('salvar', {'nome': nome, 'bytes': bytes});
}
