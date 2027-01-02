import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/*
  Formato .mnd (Mutants and Multiverse Document)

  É um ZIP com:
    mimetype    - "application/x-mnd", primeiro item e sem compressão
                  (permite reconhecer o arquivo pelo conteúdo, como no .odt)
    ficha.json  - a ficha (Ficha.returnObjJson)
    imagem.jpg  - a imagem do personagem (vazia se não houver)

  As fichas .zip antigas têm o mesmo conteúdo, sem o "mimetype".
*/
class FormatoMnd {
  static const String extensao = 'mnd';
  static const String mime = 'application/x-mnd';

  static Uint8List montar(Map ficha, List<int> imagem) {
    // Não remover os escapes de aspas: sem eles um texto com " corrompe o JSON
    final List<int> fichaBytes = utf8.encode(json.encode(ficha));
    final List<int> mimeBytes = utf8.encode(mime);

    final Archive arquivo = Archive()
      ..addFile(ArchiveFile.noCompress('mimetype', mimeBytes.length, mimeBytes))
      ..addFile(ArchiveFile('ficha.json', fichaBytes.length, fichaBytes))
      ..addFile(ArchiveFile('imagem.jpg', imagem.length, imagem));
    return Uint8List.fromList(ZipEncoder().encode(arquivo)!);
  }

  /// "Aurora NP 10.mnd", sem os caracteres proibidos em nomes de arquivo.
  static String nomeArquivo(String personagem, int np) {
    final String nome =
        personagem.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();
    return '${nome.isEmpty ? 'ficha' : nome} NP $np.$extensao';
  }

  /// Acrescenta .mnd se o caminho escolhido não terminar com ele.
  static String comExtensao(String caminho) =>
      caminho.toLowerCase().endsWith('.$extensao')
          ? caminho
          : '$caminho.$extensao';

  /// Assinatura de ZIP ("PK"): separa .mnd/.zip de um JSON solto.
  static bool ehZip(List<int> bytes) =>
      bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4B;
}
