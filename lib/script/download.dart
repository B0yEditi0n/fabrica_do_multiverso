import 'dart:convert'; // Conversões de Tipo
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:archive/archive.dart'; // Zip

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:file_picker/file_picker.dart';
import 'package:universal_html/html.dart' as html;

import 'package:fabrica_do_multiverso/script/arquivo_externo.dart';
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/formato_mnd.dart';
import 'package:fabrica_do_multiverso/script/importacao/importa_poder_supremo.dart';

class Download{
  Uint8List img = Uint8List(0);
  static genericDownload(fileImg) async{
    // Ficha no formato .mnd (ver formato_mnd.dart)
    final Uint8List dados = FormatoMnd.montar(personagem.returnObjJson(), fileImg);
    final String nome = FormatoMnd.nomeArquivo(personagem.nomePersonagem, personagem.npAtual);

    try {
      if(kIsWeb){
        //
        // Salvar em Platafromas na Web
        //
        final blob = html.Blob([dados], FormatoMnd.mime);
        final String url = html.Url.createObjectUrlFromBlob(blob);
        html.AnchorElement(href: url)
        ..setAttribute('download', nome)
        ..click();

        // Libera a URL
        html.Url.revokeObjectUrl(url);
      }else if(Platform.isAndroid){
        await ArquivoExterno.salvarAndroid(nome, dados);
      }else{
        //
        // Salvar em Platafromas Normais
        //
        final String? respostaPath = await FilePicker.platform.saveFile(
          type: FileType.custom,
          allowedExtensions: [FormatoMnd.extensao],
          dialogTitle: "Salvar Arquivo de Herói",
          fileName: nome,
          initialDirectory: "",
          lockParentWindow: false, 
        );
        if (respostaPath == null) return; // cancelado

        await File(FormatoMnd.comExtensao(respostaPath)).writeAsBytes(dados);
      }
    } catch (e) {
      // Type Error.
      print(e.toString());
    }
  }

  // Preenchidos quando o arquivo é um portfólio do Poder Supremo
  bool importadoPoderSupremo = false;
  List<String> avisos = [];
  String erro = '';

  Future<Map> _interpretaJson(Map json,
      Future<int?> Function(List<String> nomes)? escolherPersonagem) async {
    /*
      Ficha da Fábrica: devolve como está.
      Portfólio do Poder Supremo: converte o personagem escolhido.
    */
    if (!PoderSupremo.reconhece(json)) {
      if (json["pesonagem"] is Map) return json;
      erro = 'O arquivo não contém uma ficha da Fábrica do Multiverso.';
      return {};
    }

    String? recusa = PoderSupremo.motivoRecusa(json);
    if (recusa != null) {
      erro = recusa;
      return {};
    }

    int indice = 0;
    List<String> nomes = PoderSupremo.nomesPersonagens(json);
    if (nomes.length > 1 && escolherPersonagem != null) {
      int? escolhido = await escolherPersonagem(nomes);
      if (escolhido == null) return {}; // cancelado
      indice = escolhido;
    }

    ResultadoImportacao resultado = await PoderSupremo.converter(json, indice);
    importadoPoderSupremo = true;
    avisos = resultado.avisos;
    if (img.isEmpty) img = resultado.imagem;
    return resultado.ficha;
  }

  Future<dynamic> uploadFicha(
      {Future<int?> Function(List<String> nomes)? escolherPersonagem}) async{
    // Upload de Ficha: .mnd, ZIP antigo da Fábrica ou JSON (Fábrica ou Poder Supremo)
    const List<String> extension = ["mnd", "MND", "zip", "ZIP", "json", "JSON"];

    try {
      //
      // Cria o Pop UP dialogo
      //
      final FilePickerResult? resposta = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowMultiple: false,
        allowedExtensions: extension,
        dialogTitle: "Arquivo de Herói",
        initialDirectory: "",
        lockParentWindow: false, 
      );
      if (resposta == null || resposta.files.isEmpty) return {}; // cancelado

      //
      // Navegadores não tem acesso a path porem carregam os bytes consigo
      // já Plataformas leem a path e precisam coletar o byte de outra forma
      //
      final List<int> bytes = kIsWeb
          ? resposta.files.first.bytes!
          : await File(resposta.files.first.path!).readAsBytes();
      return await lerBytes(bytes, escolherPersonagem: escolherPersonagem);
    } catch (e) {
      erro = 'Não foi possível ler o arquivo.';
      print(e.toString());
      return {};
    }
  }

  Future<Map> lerBytes(List<int> bytes,
      {Future<int?> Function(List<String> nomes)? escolherPersonagem}) async {
    /*
      Interpreta o conteúdo de uma ficha. O tipo é definido pelo conteúdo, e
      não pelo nome: no Android o nome do arquivo pode não estar disponível.
      Return: Map da ficha, ou vazio (com o motivo em "erro", salvo cancelamento)
    */
    try {
      Map jsonFicha = {};
      if (!FormatoMnd.ehZip(bytes)) {
        // Arquivo JSON solto (portfólio do Poder Supremo ou ficha da Fábrica)
        final dynamic decodificado = jsonDecode(utf8.decode(bytes));
        if (decodificado is Map) jsonFicha = decodificado;
      } else {
        for (final entry in ZipDecoder().decodeBytes(bytes)) {
          if (!entry.isFile) continue;
          if (entry.name.endsWith('.jpg')) {
            img = entry.content;
          } else if (entry.name.endsWith('.json')) {
            final dynamic decodificado = jsonDecode(utf8.decode(entry.content));
            if (decodificado is Map) jsonFicha = decodificado;
          }
        }
      }
      return await _interpretaJson(jsonFicha, escolherPersonagem);
    } on FormatException {
      erro = 'O arquivo não é uma ficha válida ou está corrompido.';
    } catch (e) {
      erro = 'Não foi possível ler o arquivo.';
      print(e.toString());
    }
    return {};
  }

}
