// Tema de cores da ficha em PDF (modelo CAIO).
//
// Mesmas seis cores do SheetTheme do React
// (React-Mutants-Masterminds-Character-Sheet/src/Components/Context/
//  SheetThemeProvider.tsx), com o mesmo papel em cada parte da ficha:
//   - cabecalhoPri: barra das seções e borda dos poderes
//   - cabecalhoSec: rótulos de Habilidades, Defesas e da tabela de Perícias
//   - textoCabecalho: texto das barras e destaques (nomes, custos)
//   - corpoPri: painéis de conteúdo
//   - corpoSec: fundo da página e linhas alternadas
//   - textoCorpo: texto comum
import 'package:pdf/pdf.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TemaFicha {
  final int cabecalhoPri;
  final int cabecalhoSec;
  final int textoCabecalho;
  final int corpoPri;
  final int corpoSec;
  final int textoCorpo;

  const TemaFicha({
    required this.cabecalhoPri,
    required this.cabecalhoSec,
    required this.textoCabecalho,
    required this.corpoPri,
    required this.corpoSec,
    required this.textoCorpo,
  });

  // Cores da ficha antiga da Fábrica: preto com azul
  static const TemaFicha padrao = TemaFicha(
    cabecalhoPri: 0xff2a6099,
    cabecalhoSec: 0xff1d4570,
    textoCabecalho: 0xffffffff,
    corpoPri: 0xff1a1a1a,
    corpoSec: 0xff000000,
    textoCorpo: 0xffffffff,
  );

  // Fundo claro, para economizar tinta
  // (o texto do cabeçalho fica sobre a barra e sobre o fundo branco,
  // então a barra também é clara)
  static const TemaFicha claro = TemaFicha(
    cabecalhoPri: 0xffa9c6e8,
    cabecalhoSec: 0xffd6e4f2,
    textoCabecalho: 0xff0d2b4d,
    corpoPri: 0xffffffff,
    corpoSec: 0xfff2f2f2,
    textoCorpo: 0xff1a1a1a,
  );

  static const Map<String, TemaFicha> presets = {
    'Padrão': padrao,
    // 'Fábrica': fabrica,
    'Claro': claro,
  };

  // Nomes dos campos, na ordem em que aparecem na tela de escolha
  static const List<String> campos = [
    'cabecalhoPri',
    'cabecalhoSec',
    'textoCabecalho',
    'corpoPri',
    'corpoSec',
    'textoCorpo',
  ];

  static const Map<String, String> rotulos = {
    'cabecalhoPri': 'Cabeçalho principal',
    'cabecalhoSec': 'Cabeçalho secundário',
    'textoCabecalho': 'Texto do cabeçalho',
    'corpoPri': 'Fundo dos painéis',
    'corpoSec': 'Fundo da página',
    'textoCorpo': 'Texto do corpo',
  };

  Map<String, int> toMap() => {
        'cabecalhoPri': cabecalhoPri,
        'cabecalhoSec': cabecalhoSec,
        'textoCabecalho': textoCabecalho,
        'corpoPri': corpoPri,
        'corpoSec': corpoSec,
        'textoCorpo': textoCorpo,
      };

  /// Campos ausentes ficam com a cor do tema padrão
  static TemaFicha fromMap(Map<String, int> m) => TemaFicha(
        cabecalhoPri: m['cabecalhoPri'] ?? padrao.cabecalhoPri,
        cabecalhoSec: m['cabecalhoSec'] ?? padrao.cabecalhoSec,
        textoCabecalho: m['textoCabecalho'] ?? padrao.textoCabecalho,
        corpoPri: m['corpoPri'] ?? padrao.corpoPri,
        corpoSec: m['corpoSec'] ?? padrao.corpoSec,
        textoCorpo: m['textoCorpo'] ?? padrao.textoCorpo,
      );

  TemaFicha comCor(String campo, int cor) => fromMap({...toMap(), campo: cor});

  //
  // Hexadecimal: "#2B1414" <-> 0xff2b1414
  //
  static String paraHex(int cor) =>
      '#${(cor & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// Aceita "#RRGGBB" ou "RRGGBB"; devolve null se for inválido
  static int? deHex(String texto) {
    String limpo = texto.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(limpo)) return null;
    return 0xff000000 | int.parse(limpo, radix: 16);
  }

  //
  // Cores prontas para o pacote pdf
  //
  PdfColor get pdfCabecalhoPri => PdfColor.fromInt(cabecalhoPri);
  PdfColor get pdfCabecalhoSec => PdfColor.fromInt(cabecalhoSec);
  PdfColor get pdfTextoCabecalho => PdfColor.fromInt(textoCabecalho);
  PdfColor get pdfCorpoPri => PdfColor.fromInt(corpoPri);
  PdfColor get pdfCorpoSec => PdfColor.fromInt(corpoSec);
  PdfColor get pdfTextoCorpo => PdfColor.fromInt(textoCorpo);

  // Linhas divisórias: texto do corpo a 42% (color-mix do CSS do CAIO)
  PdfColor get pdfDivisoria => _comOpacidade(textoCorpo, 0.42);
  // Detalhes e textos secundários: texto do corpo a 75%
  PdfColor get pdfTextoSuave => _comOpacidade(textoCorpo, 0.75);

  // O pdf não mistura transparência em texto de forma confiável:
  // mistura a cor com o fundo da página
  PdfColor _comOpacidade(int cor, double opacidade) {
    PdfColor frente = PdfColor.fromInt(cor);
    PdfColor fundo = PdfColor.fromInt(corpoPri);
    double mix(double a, double b) => a * opacidade + b * (1 - opacidade);
    return PdfColor(
      mix(frente.red, fundo.red),
      mix(frente.green, fundo.green),
      mix(frente.blue, fundo.blue),
    );
  }

  //
  // Preferência salva no aparelho
  //
  static const String _chave = 'temaFichaPdf';

  static Future<TemaFicha> carregar() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String>? salvo = prefs.getStringList(_chave);
    if (salvo == null || salvo.length != campos.length) return padrao;
    Map<String, int> mapa = {};
    for (int i = 0; i < campos.length; i++) {
      int? cor = deHex(salvo[i]);
      if (cor != null) mapa[campos[i]] = cor;
    }
    return fromMap(mapa);
  }

  Future<void> salvar() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    Map<String, int> mapa = toMap();
    await prefs.setStringList(
        _chave, [for (String c in campos) paraHex(mapa[c]!)]);
  }

  @override
  bool operator ==(Object other) =>
      other is TemaFicha &&
      campos.every((c) => toMap()[c] == other.toMap()[c]);

  @override
  int get hashCode => Object.hashAll(campos.map((c) => toMap()[c]));
}
