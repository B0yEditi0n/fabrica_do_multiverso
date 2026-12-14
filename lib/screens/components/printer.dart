// Geração do PDF da ficha no modelo CAIO.
//
// Copia o layout da ficha "CAIO" do React
//   React-Mutants-Masterminds-Character-Sheet/src/features/transfer/export/
//   PDF/CaioSheet (CaioSheet.tsx + CaioSheet.css, que reaproveitam a
//   PSDefaultSheet com sheetVariant="caio"):
//
//   - cabeçalho com o nome grande, a marca embaixo e o NP à direita;
//   - Habilidades (4 colunas) e Defesas (5 colunas) em blocos, com a
//     imagem do personagem à direita;
//   - barras de seção com o título em maiúsculas e o custo em PP;
//   - Perícias em tabela de duas colunas (Nome, Total, Grad., Hab., Outros);
//   - Vantagens em um parágrafo; Poderes e Equipamentos em linhas
//     compactas com o custo em destaque (PSSPowerRenderCompact);
//   - Ofensiva compacta, Pontuação e Complicações.
//
// As cores vêm do TemaFicha (as mesmas seis cores do tema do React),
// escolhido pelo usuário antes de gerar o PDF. A letra é Helvetica.
import 'package:fabrica_do_multiverso/script/ficha.dart';
import 'package:fabrica_do_multiverso/script/ofensiva/lib_ofensiva.dart';
import 'package:fabrica_do_multiverso/script/pericias/lib_pericias.dart';
import 'package:fabrica_do_multiverso/script/vantagens/lib_vantagens.dart';
import 'package:fabrica_do_multiverso/script/habilidades/lib_habilidades.dart';
import 'package:fabrica_do_multiverso/script/defesas/lib_defesas.dart';
import 'package:fabrica_do_multiverso/script/poderes/lib_custos.dart';
import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';

// Criação de PDFs
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:universal_html/html.dart' as html;

import 'dart:math' as math;
import 'dart:typed_data';

// Importação da Lógica de processamento dos Widgets
import 'package:fabrica_do_multiverso/script/printer/poderes.dart';

class Printer {
  //
  // Medidas do modelo (CaioSheet.css)
  //
  static const double margem = 10 * PdfPageFormat.mm;
  static final double contentWidth = PdfPageFormat.a4.width - (margem * 2);
  static const double tamanhoTexto = 10.5;
  static const double tamanhoTitulo = 17; // barras de seção
  static const double tamanhoNome = 25; // nome do personagem
  static const double tamanhoValor = 12; // números de Habilidades/Defesas
  static const double espacoSecao = 2.3 * PdfPageFormat.mm;
  static const String marca = 'Fábrica do Multiverso';

  // Tema da geração atual (definido em montar)
  static TemaFicha tema = TemaFicha.padrao;

  static pw.TextStyle get negrito =>
      pw.TextStyle(fontWeight: pw.FontWeight.bold);
  static pw.TextStyle get destaque =>
      pw.TextStyle(fontWeight: pw.FontWeight.bold, color: tema.pdfTextoCabecalho);

  //
  // Textos da ficha (funções puras, cobertas por teste)
  //

  static String comSinal(int valor) => valor >= 0 ? '+$valor' : '$valor';

  /// "ATAQUE À DISTÂNCIA" -> "Ataque à Distância"
  static String nomeProprio(String texto) {
    const List<String> minusculas = [
      'de', 'do', 'da', 'dos', 'das', 'a', 'à', 'em', 'no', 'na', 'com', 'e'
    ];
    String palavra(String p, bool primeira) {
      if (p.isEmpty) return p;
      String baixa = p.toLowerCase();
      if (!primeira && minusculas.contains(baixa)) return baixa;
      return baixa[0].toUpperCase() + baixa.substring(1);
    }

    List<String> palavras = texto.trim().split(' ');
    List<String> saida = [];
    for (int i = 0; i < palavras.length; i++) {
      // Mantém a maiúscula depois do hífen: "Corpo-a-Corpo", "Esconder-se"
      List<String> partes = palavras[i].split('-');
      saida.add([
        for (int j = 0; j < partes.length; j++)
          palavra(partes[j], i == 0 && j == 0)
      ].join('-'));
    }
    return saida.join(' ');
  }

  /// "NP 11"
  static String linhaNp() => 'NP ${personagem.npAtual}';

  /// "162 / 165 pontos (NP 11)"
  static String linhaDisponivel() {
    Map<String, int> r = personagem.resumoPontos();
    return '${r["total"]} / ${r["disponivel"]} pontos disponíveis '
        '(NP ${personagem.npAtual})';
  }

  /// "Habilidades 62 + Defesas 27 + Perícias 28 + Vantagens 9 + Poderes 36"
  static String linhaTotais() {
    Map<String, int> r = personagem.resumoPontos();
    return 'Habilidades ${r["habilidades"]} + Defesas ${r["defesas"]} + '
        'Perícias ${r["pericias"]} + Vantagens ${r["vantagens"]} + '
        'Poderes ${r["poderes"]}';
  }

  /// "Ataque Preciso (Camuflagem, a Distância) [2]"
  /// O asterisco marca graduação que inclui bônus de poder.
  static String textoVantagem(Map mapVantagem) {
    Vantagem v = Vantagem().init(mapVantagem);
    String texto = nomeProprio(v.nome);
    if (v.txtDec.trim().isNotEmpty) {
      texto += ' (${v.txtDec.trim()})';
    }
    if (v.graduado) {
      texto += ' [${v.grad() != v.returnTotalGrad() ? '*' : ''}${v.returnTotalGrad()}]';
    }
    return texto;
  }

  /// Vantagens em ordem alfabética, num parágrafo só
  static String textoVantagens() {
    final List<Map> ordenadas =
        List<Map>.from(personagem.vantagens.listaVantagens)
          ..sort((a, b) => "${a["nome"]}".compareTo("${b["nome"]}"));
    return ordenadas.map(textoVantagem).join(', ');
  }

  /// "3" ou "3/5" (valor comprado / total com bônus); "-" se ausente
  static String textoHabilidade(Map mapHabi) {
    if (mapHabi["ausente"] == true) return '-';
    Habilidade h = Habilidade().reInit(mapHabi);
    int total = h.valorTotal();
    return total == h.valor ? '${h.valor}' : '${h.valor}/$total';
  }

  /// "+8", "+6/+8" (sem e com bônus de poder) ou "Imune"
  static String textoDefesa(String id) {
    Map mapa = personagem.defesas.returnId(id);
    Defesa d = id == 'D004' ? Resistencia().init(mapa) : Defesa().init(mapa);
    if (d.imune) return 'Imune';
    int total = d.bonusTotal();
    int semBonus = d.bonusTotal(false);
    return semBonus == total
        ? comSinal(total)
        : '${comSinal(semBonus)}/${comSinal(total)}';
  }

  /// Linha da tabela de perícias: [Nome, Total, Grad., Hab., Outros].
  /// Perícias com escopo (Combate, Especialidade) mostram só "· escopo":
  /// o nome vai no cabeçalho do grupo (linhasPericias).
  static List<String> linhaPericia(Map mapPericia) {
    Pericia p = Pericia();
    p.init(mapPericia);
    String idHab = "${mapPericia["idHab"]}";
    int outros = 0;
    for (Map b in p.bonus) {
      outros += (b["valor"] as num).toInt();
    }
    String escopo = "${mapPericia["escopo"] ?? ''}".trim();
    return [
      escopo.isNotEmpty ? '· $escopo' : p.nome,
      comSinal(p.bonusTotal()),
      '${p.onlyGrad()}',
      '$idHab ${Habilidade().reInit(personagem.habilidades.getItem(idHab)).valorTotal()}',
      '$outros',
    ];
  }

  /// Todas as perícias, como no CAIO. As que têm escopo ficam agrupadas
  /// sob uma linha de título (lista de um só item) na posição alfabética.
  static List<List<String>> linhasPericias() {
    String chave(String s) => s
        .toLowerCase()
        .replaceAll(RegExp('[áàâã]'), 'a')
        .replaceAll(RegExp('[éê]'), 'e')
        .replaceAll('í', 'i')
        .replaceAll(RegExp('[óôõ]'), 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');

    // Entradas: (nome para ordenar, linhas)
    List<MapEntry<String, List<List<String>>>> blocos = [];
    Map<String, List<List<String>>> grupos = {};
    for (Map p in personagem.pericias.ListaPercias) {
      String escopo = "${p["escopo"] ?? ''}".trim();
      if (escopo.isEmpty) {
        blocos.add(MapEntry("${p["nome"]}", [linhaPericia(p)]));
      } else {
        grupos.putIfAbsent("${p["nome"]}", () => []).add(linhaPericia(p));
      }
    }
    grupos.forEach((nome, linhas) {
      linhas.sort((a, b) => chave(a[0]).compareTo(chave(b[0])));
      blocos.add(MapEntry(nome, [
        [nome],
        ...linhas
      ]));
    });
    blocos.sort((a, b) => chave(a.key).compareTo(chave(b.key)));
    return [for (var b in blocos) ...b.value];
  }

  /// Ataques listados na Ofensiva (lista única, no motor).
  static List ataquesOfensiva() => Ofensiva.ataques();

  static String _acerto(Map linha) =>
      linha["acerto"] == null ? 'Automático' : comSinal(linha["acerto"]);

  static String _critico(Map linha) {
    int ameaca = (linha["ameaca"] as num?)?.toInt() ?? 20;
    return ameaca >= 20 ? '20' : '$ameaca-20';
  }

  /// Primeira linha do ataque no PDF: "Acerto +12 | Dano 8"
  static String textoAtaque(Map linha) =>
      'Acerto ${_acerto(linha)} | ${linha["efeito"]}';

  /// Segunda linha do ataque: "CD 23 Resistência | Crítico: 18-20"
  static String textoDetalheAtaque(Map linha) {
    String cd = "${linha["cdTexto"] ?? ''}".trim();
    return [
      if (cd.isNotEmpty) 'CD $cd',
      'Crítico: ${_critico(linha)}',
    ].join(' | ');
  }

  //
  // Widgets base
  //

  // Painel de conteúdo (.body-block)
  static pw.Widget painel(pw.Widget filho,
          {pw.EdgeInsets padding =
              const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4)}) =>
      pw.Container(
        width: contentWidth,
        padding: padding,
        // color: tema.pdfCorpoPri,
        child: filho,
      );

  // Selo de custo da seção: "62 PP"
  static pw.Widget seloCusto(int pontos) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
        color: tema.pdfTextoCabecalho,
        child: pw.RichText(
          text: pw.TextSpan(
            style: pw.TextStyle(
                color: tema.pdfCabecalhoPri, fontWeight: pw.FontWeight.bold),
            children: [
              pw.TextSpan(
                  text: '$pontos', style: const pw.TextStyle(fontSize: 12)),
              const pw.TextSpan(
                  text: ' PP', style: pw.TextStyle(fontSize: 6.5)),
            ],
          ),
        ),
      );

  // Barra de seção: borda de destaque em cima, título em maiúsculas e,
  // quando houver, o custo em PP à direita
  static pw.Widget sectionHeader(String txt, [int? pontos]) => pw.Container(
        width: contentWidth,
        margin: const pw.EdgeInsets.only(top: espacoSecao),
        padding: const pw.EdgeInsets.symmetric(
            horizontal: 1.8 * PdfPageFormat.mm, vertical: 1 * PdfPageFormat.mm),
        decoration: pw.BoxDecoration(
          color: tema.pdfCabecalhoPri,
          border: pw.Border(
            top: pw.BorderSide(color: tema.pdfTextoCabecalho, width: 2),
            bottom: pw.BorderSide(color: tema.pdfDivisoria, width: 1),
          ),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Expanded(
              child: pw.Text(
                txt.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: tamanhoTitulo,
                  fontWeight: pw.FontWeight.bold,
                  color: tema.pdfTextoCabecalho,
                ),
              ),
            ),
            // if (pontos != null) seloCusto(pontos),
          ],
        ),
      );

  // Célula de Habilidade/Defesa: rótulo em cima, valor embaixo
  static pw.Widget celulaValor(String rotulo, String valor) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            color: tema.pdfCabecalhoSec,
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Text(rotulo,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: tema.pdfTextoCabecalho,
                  fontSize: 9.5,
                )),
          ),
          pw.Container(
            color: tema.pdfCorpoPri,
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Text(valor,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: tamanhoValor)),
          ),
        ],
      );

  // Grade de células (.ps-abilities-block / .ps-defenses-block)
  static pw.Widget grade(List<List<String>> celulas, int colunas) {
    List<pw.TableRow> linhas = [];
    for (int i = 0; i < celulas.length; i += colunas) {
      linhas.add(pw.TableRow(children: [
        for (List<String> c in celulas.sublist(i, math.min(i + colunas, celulas.length)))
          celulaValor(c[0], c[1]),
      ]));
    }
    return pw.Table(
      border: pw.TableBorder.all(color: tema.pdfDivisoria, width: 1),
      defaultColumnWidth: const pw.FlexColumnWidth(),
      children: linhas,
    );
  }

  //
  // Seções
  //

  static pw.Widget infoHeader() => pw.Container(
        padding: const pw.EdgeInsets.only(
            top: 2 * PdfPageFormat.mm, bottom: 3 * PdfPageFormat.mm),
        decoration: pw.BoxDecoration(
          border: pw.Border(
              bottom: pw.BorderSide(color: tema.pdfDivisoria, width: 1)),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    personagem.nomePersonagem.isNotEmpty
                        ? personagem.nomePersonagem
                        : 'Personagem Sem Nome',
                    style: pw.TextStyle(
                        fontSize: tamanhoNome, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(marca, style: const pw.TextStyle(fontSize: 11)),
                ],
              ),
            ),
            pw.SizedBox(width: 5 * PdfPageFormat.mm),
            pw.Text(linhaNp(), style: const pw.TextStyle(fontSize: 13)),
          ],
        ),
      );

  static pw.Widget habilidades() {
    Map<String, int> r = personagem.resumoPontos();
    const List<String> ordem = ['FOR', 'VIG', 'AGI', 'DES', 'LUT', 'INT', 'PRO', 'PRE'];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Habilidades', r["habilidades"]),
        grade([
          for (String id in ordem)
            [id, textoHabilidade(personagem.habilidades.getItem(id))]
        ], 4),
      ],
    );
  }

  static pw.Widget defesas() {
    Map<String, int> r = personagem.resumoPontos();
    const Map<String, String> ordem = {
      'D001': 'Esquiva',
      'D002': 'Aparar',
      'D003': 'Fortitude',
      'D004': 'Resistência',
      'D005': 'Vontade',
    };
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Defesas', r["defesas"]),
        grade([
          for (MapEntry<String, String> d in ordem.entries)
            [d.value, textoDefesa(d.key)]
        ], 5),
      ],
    );
  }

  // Nome, Habilidades e Defesas à esquerda; imagem à direita
  static pw.Widget cabecalhoRetrato(Uint8List fileImg) {
    pw.Widget tracos = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [habilidades(), defesas()],
    );
    if (fileImg.isEmpty) return tracos;

    double larguraImagem = math.max(54 * PdfPageFormat.mm, contentWidth * 0.34);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: tracos),
        pw.SizedBox(width: 3.5 * PdfPageFormat.mm),
        pw.Container(
          width: larguraImagem,
          margin: const pw.EdgeInsets.only(top: espacoSecao),
          constraints: const pw.BoxConstraints(maxHeight: 88 * PdfPageFormat.mm),
          color: tema.pdfCorpoPri,
          child: pw.Image(pw.MemoryImage(fileImg), fit: pw.BoxFit.contain, height: 55 * PdfPageFormat.mm),
        ),
      ],
    );
  }

  static pw.Widget _tabelaPericias(List<List<String>> linhas) {
    // const List<int> flex = [5, 2, 2, 2, 2];
    // pw.Widget celula(String txt, int i, pw.TextStyle? estilo) => pw.Expanded(
    //       flex: flex[i],
    //       child: pw.Text(txt,
    //           textAlign: i == 0 ? pw.TextAlign.left : pw.TextAlign.center,
    //           style: estilo),
    //     );

    pw.Widget linha(List<String> valores, PdfColor fundo,
        {bool cabecalho = false}) =>
        pw.Container(
          color: fundo,
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 1.5),
          child: 
            pw.Row( children: [
              pw.Text("- ${valores[0]}", style: negrito),
              pw.Text(" (${valores[2]})"),
              pw.Text(valores[1]),
            ]
            // valores.length == 1
            // Título de grupo ocupa a linha toda
            // ? pw.Text(valores[0], style: negrito)
            // : pw.Row(children: [
            //   for (int i = 0; i < valores.length; i++)
            //     celula(
            //       valores[i],
            //       i,
            //       cabecalho
            //         ? destaque
            //         // Coluna Total na cor de destaque
            //         : (i == 1 ? destaque : null),
            //     ),
            // ]),
            )
          );
    return pw.Wrap(
        // crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        // spacing: 15,
        runSpacing: 5,
        children: [
          pw.SizedBox(height: 5),
        // linha(['Nome', 'Total', 'Grad.', 'Hab.', 'Outros'],
        //     tema.pdfCabecalhoSec,
        //     cabecalho: true),
          for (int i = 0; i < linhas.length; i++)
            pw.Row( children: [
              pw.Text("- ${linhas[i][0]}"),
              pw.Text(" [${linhas[i][2]}] "),
              pw.Text(linhas[i][1], style: negrito),
            ]),
            // pw.SizedBox(height: 20),            
          // linha(linhas[i], i.isEven ? tema.pdfCorpoPri : tema.pdfCorpoSec),
      ],
    );
  }

  static pw.Widget pericias() {
    Map<String, int> r = personagem.resumoPontos();
    List<List<String>> linhas = linhasPericias();
    int metade = (linhas.length / 2).ceil();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Perícias', r["pericias"]),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: _tabelaPericias(linhas.sublist(0, metade))),
            pw.SizedBox(width: 3 * PdfPageFormat.mm),
            pw.Expanded(child: _tabelaPericias(linhas.sublist(metade))),
          ],
        ),
      ],
    );
  }

  static pw.Widget vantagens() {
    Map<String, int> r = personagem.resumoPontos();
    String texto = textoVantagens();
    if (texto.isEmpty) return pw.SizedBox();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Vantagens', r["vantagens"]),
        painel(pw.Text(texto)),
      ],
    );
  }

  static Future<pw.Widget> poderes() async {
    // Equipamentos saem em seção própria, como no modelo
    List lista = personagem.poderes.poderesLista
        .where((p) => !CustoPoderes.eEquipamento(p))
        .toList();
    if (lista.isEmpty) return pw.SizedBox();

    Map<String, int> r = personagem.resumoPontos();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Poderes', r["poderes"]),
        pw.SizedBox(height: 7),
        ...await WidPdgPoderes.classificador(lista, tema),
      ],
    );
  }

  static Future<pw.Widget> equipamentos() async {
    List lista = personagem.poderes.poderesLista
        .where((p) => CustoPoderes.eEquipamento(p))
        .toList();
    if (lista.isEmpty) return pw.SizedBox();

    Map<String, int> r = personagem.resumoPontos();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Equipamentos', r["equipamentoUsado"]),
        ...await WidPdgPoderes.classificador(lista, tema),
        pw.Text(
          'Pontos de equipamento: ${r["equipamentoUsado"]} / ${r["equipamentoDisponivel"]}',
          style: pw.TextStyle(color: tema.pdfTextoSuave),
        ),
      ],
    );
  }

  //
  // Ofensiva compacta (PSSAttackRender com compact):
  //   Garras: Acerto +12 | Dano 8
  //   CD 23 Resistência | Crítico: 18-20
  // As linhas vêm do motor (Ofensiva.linhas); aqui só se desenha.
  //
  static pw.Widget ofensiva() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      mainAxisSize: pw.MainAxisSize.max,
      children: [
        sectionHeader('Ofensiva'),
        painel(
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.RichText(
                text: pw.TextSpan(children: [
                  pw.TextSpan(text: 'Bônus de Iniciativa: ', style: negrito),
                  pw.TextSpan(text: comSinal(personagem.iniciativa())),
                ]),
              ),
            ],
          ),
        ),

        for (Map linha in Ofensiva.linhas()) _blocoAtaque(linha),
      ],
    );
  }

  static pw.Widget _blocoAtaque(Map linha) {
    String cd = "${linha["cdTexto"] ?? ''}".trim();
    return pw.Container(
      alignment: pw.Alignment.centerLeft,
      margin: const pw.EdgeInsets.only(top: 2),
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: pw.BoxDecoration(
        color: tema.pdfCorpoSec,
        border: pw.Border(
          left: pw.BorderSide(color: tema.pdfCabecalhoPri, width: 2),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.RichText(
            text: pw.TextSpan(children: [
              pw.TextSpan(text: '${linha["nome"]}: ', style: destaque),
              pw.TextSpan(text: 'Acerto ', style: negrito),
              pw.TextSpan(text: _acerto(linha)),
              const pw.TextSpan(text: ' | '),
              pw.TextSpan(text: "${linha["efeito"]}", style: negrito),
              (linha["modificadores"] != null) ? pw.TextSpan(text: " ${linha["modificadores"]}") : const pw.TextSpan(text: ''),
              // Caso Tenha Reação Especifica
              pw.TextSpan(text: linha["reacao"])
            ]),
          ),
          pw.RichText(
            text: pw.TextSpan(
              style: pw.TextStyle(color: tema.pdfTextoSuave),
              children: [
                if (cd.isNotEmpty) pw.TextSpan(text: 'CD: ', style: negrito),
                if (cd.isNotEmpty) pw.TextSpan(text: '$cd | '),
                pw.TextSpan(text: 'Crítico: ', style: negrito),
                pw.TextSpan(text: _critico(linha)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget pontuacao() {
    Map<String, int> r = personagem.resumoPontos();
    List erros = ValidaNpPersonagem().validacaoGeral();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Pontuação'),
        painel(
          pw.Column(
            children: [
              // pw.Text('${r["total"]} pontos',
              //     style: destaque.copyWith(fontSize: 18)),
              // pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text(linhaTotais(), /*textAlign: pw.TextAlign.center*/),
                  pw.Text(' = ${r["total"]} Pontos', style: negrito /*textAlign: pw.TextAlign.center*/),
                ]),              
              // pw.Text(linhaDisponivel(),
              //     textAlign: pw.TextAlign.center,
              //     style: pw.TextStyle(color: tema.pdfTextoSuave)),
              if (erros.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text('Validação da ficha', style: negrito),
                for (Map e in erros)
                  pw.Text('· ${e["msg"]}', textAlign: pw.TextAlign.center),
              ],
            ],
          ),
          padding: const pw.EdgeInsets.all(6),
        ),
      ],
    );
  }

  static pw.Widget complicacoes() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        sectionHeader('Complicações'),
        painel(
          personagem.complicacoes.isEmpty
              ? pw.Text('Sem complicações')
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    for (Map c in personagem.complicacoes)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 2),
                        child: pw.RichText(
                          text: pw.TextSpan(children: [
                            pw.TextSpan(text: "${c["titulo"]}", style: destaque),
                            pw.TextSpan(text: ": ${c["desc"] ?? ''}"),
                          ]),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  // Seções em Column entram filho a filho, para poder quebrar de página.
  // A barra de título vai junto com o primeiro item, para não ficar
  // sozinha no pé da página.
  static List<pw.Widget> _linhas(pw.Widget secao) {
    if (secao is! pw.Column) return [secao];
    List<pw.Widget> filhos = secao.children;
    if (filhos.length < 2) return filhos;
    return [
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: filhos.sublist(0, 2),
      ),
      ...filhos.sublist(2),
    ];
  }

  //
  // Montagem final do PDF
  //
  static Future<pw.Document> montar(Uint8List fileImg,
      {TemaFicha tema = TemaFicha.padrao}) async {
    Printer.tema = tema;
    pw.Document doc = pw.Document();

    // Pré-processa os widgets assíncronos antes de montar o documento
    pw.Widget pdfPoderes = await poderes();
    pw.Widget pdfEquipamentos = await equipamentos();

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4.portrait,
          margin: const pw.EdgeInsets.all(margem),
          theme: pw.ThemeData.base().copyWith(
            defaultTextStyle: pw.TextStyle(
              fontSize: tamanhoTexto,
              color: tema.pdfTextoCorpo,
              lineSpacing: 1.5,
            ),
          ),
          // Fundo da página em todas as folhas
          buildBackground: (pw.Context context) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Container(color: tema.pdfCorpoSec),
          ),
        ),
        header: (pw.Context context) {
          // Repete o nome do personagem discretamente a partir da 2ª página
          if (context.pageNumber == 1) return pw.SizedBox();
          return pw.Container(
            alignment: pw.Alignment.centerLeft,
            margin: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Text(
              '${personagem.nomePersonagem} · ${linhaNp()}',
              style: pw.TextStyle(fontSize: 9, color: tema.pdfTextoSuave),
            ),
          );
        },
        footer: (pw.Context context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 6),
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: tema.pdfTextoSuave),
          ),
        ),
        build: (pw.Context context) => [
          infoHeader(),
          cabecalhoRetrato(fileImg),
          // Mesma ordem do modelo CAIO
          for (pw.Widget secao in [
            ofensiva(),
            pericias(),
            vantagens(),
            pdfPoderes,
            pdfEquipamentos,
            complicacoes(),
            pontuacao(),
          ])
            ..._linhas(secao),
        ],
      ),
    );

    return doc;
  }

  @visibleForTesting
  static bool? modoWebTeste;

  @visibleForTesting
  static Future<bool> Function(Uint8List bytes, String filename)?
      compartilharPdfTeste;

  @visibleForTesting
  static Future<bool> Function(String name, Uint8List bytes)? imprimirPdfTeste;

  static bool get _ehWeb => modoWebTeste ?? kIsWeb;

  /// Navegadores móveis não suportam impressão inline em iframe oculto
  /// (usado por Printing.layoutPdf na Web); neles o PDF deve ser baixado.
  static bool get usarDownloadDiretoNaWeb =>
      _ehWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Nome de arquivo seguro para download/compartilhamento do PDF.
  static String nomeArquivoPdf() {
    String bruto = personagem.nomePersonagem.trim();
    String limpo = bruto
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (limpo.isEmpty) limpo = 'ficha';
    return '${limpo}_NP_${personagem.npAtual}.pdf';
  }

  static Future<Uint8List> gerarBytes(Uint8List fileImg,
      {TemaFicha tema = TemaFicha.padrao}) async {
    pw.Document doc = await montar(fileImg, tema: tema);
    return doc.save();
  }

  static void _baixarPdfWeb(Uint8List bytes, String nome) {
    final blob = html.Blob([bytes], 'application/pdf');
    final String url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', nome)
      ..style.display = 'none';
    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    Future.delayed(
      const Duration(seconds: 2),
      () => html.Url.revokeObjectUrl(url),
    );
  }

  static Future<void> entregarPDF(Uint8List bytes) async {
    final String nome = nomeArquivoPdf();
    if (usarDownloadDiretoNaWeb) {
      final bool compartilhado = compartilharPdfTeste != null
          ? await compartilharPdfTeste!(bytes, nome)
          : await Printing.sharePdf(bytes: bytes, filename: nome);
      if (!compartilhado) {
        _baixarPdfWeb(bytes, nome);
      }
      return;
    }
    if (imprimirPdfTeste != null) {
      await imprimirPdfTeste!(nome, bytes);
      return;
    }
    await Printing.layoutPdf(
      name: nome,
      onLayout: (format) async => bytes,
    );
  }

  static Future<void> generatePDF(Uint8List fileImg,
      {TemaFicha tema = TemaFicha.padrao}) async {
    final Uint8List bytes = await gerarBytes(fileImg, tema: tema);
    await entregarPDF(bytes);
  }
}
