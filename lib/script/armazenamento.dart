import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fabrica_do_multiverso/script/ficha.dart';

/*
  Persistência local da ficha.

  O aplicativo gerencia UMA ficha por vez:
    - No celular/desktop (!kIsWeb): grava em dois arquivos na pasta do
      aplicativo:
        ficha.json  - o mesmo JSON exportado em "Baixar Ficha"
        ficha.jpg   - a imagem do personagem (se houver)
    - No navegador (kIsWeb): grava no localStorage via SharedPreferences
      (JSON da ficha e imagem em Base64).

  Para trocar de personagem usa-se "Baixar Ficha" e "Upload".
*/
class Armazenamento {
  static const String _chaveFicha = 'fabrica_multiverso_ficha';
  static const String _chaveImagem = 'fabrica_multiverso_imagem';

  /// Pasta alternativa, usada pelos testes em disco.
  static Directory? get pastaTeste => _pastaTeste;
  static Directory? _pastaTeste;
  static set pastaTeste(Directory? pasta) {
    _pastaTeste = pasta;
    // Uma gravação interrompida pelo fim de um teste não pode travar o próximo
    _fila = Future.value();
  }

  /// Gravações em andamento: uma por vez e na ordem em que foram pedidas,
  /// pois todas usam os mesmos arquivos.
  static Future<void> _fila = Future.value();

  static Future<T> _enfileirar<T>(Future<T> Function() operacao) {
    final Future<T> resultado = _fila.then((_) => operacao());
    // A falha chega a quem pediu a gravação, mas não interrompe a fila
    _fila = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }

  /// Permite exercitar o fluxo de SharedPreferences/localStorage nos testes.
  @visibleForTesting
  static bool? usarPreferenciasTeste;

  static bool get _usarPreferencias => usarPreferenciasTeste ?? kIsWeb;

  static bool get disponivel => true;

  static Future<Directory> _pasta() async {
    Directory pasta = pastaTeste ??
        Directory(
            '${(await getApplicationDocumentsDirectory()).path}/fabrica_do_multiverso');
    if (!await pasta.exists()) {
      await pasta.create(recursive: true);
    }
    return pasta;
  }

  /// Ficha sem nome e sem nenhum ponto gasto não precisa ser guardada.
  static bool _emBranco(Ficha ficha) {
    return ficha.nomePersonagem.trim().isEmpty &&
        ficha.complicacoes.isEmpty &&
        ficha.progressao.registros.isEmpty &&
        ficha.poderes.poderesLista.isEmpty &&
        ficha.resumoPontos()["total"] == 0;
  }

  static Future<bool> salvar(Ficha ficha, [Uint8List? imagem]) async {
    /*
      Grava a ficha por cima da anterior.
      Ficha em branco não é gravada (nem apaga a guardada: para isso, limpar()).
      Return: true se gravou.
    */
    if (!disponivel || _emBranco(ficha)) return false;

    String jsonTexto = json.encode(ficha.returnObjJson());
    return _enfileirar(() => _usarPreferencias
        ? _salvarPreferencias(jsonTexto, imagem)
        : _salvarArquivo(jsonTexto, imagem));
  }

  static Future<bool> _salvarPreferencias(
      String jsonTexto, Uint8List? imagem) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_chaveFicha, jsonTexto)) return false;

    if (imagem != null && imagem.isNotEmpty) {
      try {
        await prefs.setString(_chaveImagem, base64Encode(imagem));
      } catch (_) {
        // Imagem grande pode estourar a cota (~5 MB) do localStorage no navegador:
        // remove imagem antiga para não ficar dessincronizada e preserva o JSON.
        await prefs.remove(_chaveImagem);
      }
    } else {
      await prefs.remove(_chaveImagem);
    }
    return true;
  }

  static Future<bool> _salvarArquivo(
      String jsonTexto, Uint8List? imagem) async {
    Directory pasta = await _pasta();
    File destino = File('${pasta.path}/ficha.json');
    // Escreve em arquivo temporário e renomeia para evitar corrupção em falhas.
    File temporario = File('${destino.path}.tmp');
    await temporario.writeAsString(jsonTexto, flush: true);
    await temporario.rename(destino.path);

    File arquivoImagem = File('${pasta.path}/ficha.jpg');
    if (imagem != null && imagem.isNotEmpty) {
      await arquivoImagem.writeAsBytes(imagem, flush: true);
    } else if (await arquivoImagem.exists()) {
      await arquivoImagem.delete();
    }
    return true;
  }

  static Future<Map?> carregar() async {
    /*
      Lê a ficha guardada.
      Return: { ficha: Map do JSON, imagem: Uint8List }
              ou null se não houver ficha (ou se estiver ilegível).
    */
    if (!disponivel) return null;
    if (_usarPreferencias) return _carregarPreferencias();
    return _carregarArquivo();
  }

  static Future<Map?> _carregarPreferencias() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? jsonTexto = prefs.getString(_chaveFicha);
    if (jsonTexto == null) return null;

    Map? ficha = _decodificarFicha(jsonTexto);
    if (ficha == null) return null;

    Uint8List imagem = Uint8List(0);
    String? imagemBase64 = prefs.getString(_chaveImagem);
    if (imagemBase64 != null && imagemBase64.isNotEmpty) {
      try {
        imagem = base64Decode(imagemBase64);
      } catch (_) {
        imagem = Uint8List(0);
      }
    }
    return {"ficha": ficha, "imagem": imagem};
  }

  static Future<Map?> _carregarArquivo() async {
    Directory pasta = await _pasta();
    File arquivo = File('${pasta.path}/ficha.json');
    if (!await arquivo.exists()) return null;

    Map? ficha = _decodificarFicha(await arquivo.readAsString());
    if (ficha == null) return null;

    File arquivoImagem = File('${pasta.path}/ficha.jpg');
    Uint8List imagem = await arquivoImagem.exists()
        ? await arquivoImagem.readAsBytes()
        : Uint8List(0);

    return {"ficha": ficha, "imagem": imagem};
  }

  static Map? _decodificarFicha(String jsonTexto) {
    try {
      dynamic decoded = jsonDecode(jsonTexto);
      return decoded is Map ? decoded : null;
    } catch (_) {
      // Registro ilegível: não é apagado, mas o aplicativo abre em branco
      return null;
    }
  }

  static Future<void> limpar() async {
    /* Apaga a ficha guardada (usado ao começar uma ficha nova). */
    if (!disponivel) return;
    return _enfileirar(_limpar);
  }

  static Future<void> _limpar() async {
    if (_usarPreferencias) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_chaveFicha);
      await prefs.remove(_chaveImagem);
      return;
    }

    Directory pasta = await _pasta();
    for (String nome in ['ficha.json', 'ficha.jpg']) {
      File arquivo = File('${pasta.path}/$nome');
      if (await arquivo.exists()) {
        await arquivo.delete();
      }
    }
  }
}
