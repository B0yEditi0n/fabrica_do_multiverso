import 'package:pdf/widgets.dart' as pw;

import 'package:fabrica_do_multiverso/script/poderes/lib_custos.dart';
import 'package:fabrica_do_multiverso/script/printer/tema_ficha.dart';

//
// Importação das Classes de abstração
//
import 'package:fabrica_do_multiverso/script/printer/powerGenertic.dart';

/*
  Seção "Poderes" do PDF no modelo CAIO
  (React: CaioSheet/Components/PSSPowerRenderCompact.tsx):
  cada poder é uma linha só, com o custo em destaque no fim.

    Nome: Efeito 13, modificadores - 30 pontos
    Controle de Energia, Removível - 31 pontos
       Raio: Dano 10, Área (Explosão) - 30 pontos
       EA: Nome: Efeito 7, modificadores - 29 pontos

  Cada linha é um widget próprio, para a MultiPage poder quebrar a página
  entre os efeitos de um pacote grande. Os custos de pacote vêm de
  CustoPoderes (lib_custos.dart).
*/
class WidPdgPoderes {
  // Recuo de cada nível de pacote
  static const double recuo = 10;

  static Future<pw.Widget> customPower(PowerGeneric objPower, Map power,
          [String prefixo = '', TemaFicha tema = TemaFicha.padrao]) async =>
      await objPower.render(power, prefixo, tema);

  /// Rótulo dos efeitos de um pacote a partir do segundo
  static String prefixoDoTipo(String? tipo) {
    switch (tipo) {
      case "E":
        return 'EA: ';
      case "D":
        return 'EAD: ';
      case "L":
        return 'Ligado: ';
      default:
        return '';
    }
  }

  /// "Removível", "Facilmente Removível" ou ""
  static String removivelPacote(Map pacote) {
    switch (pacote["removivel"] ?? 0) {
      case 1:
        return 'Removível';
      case 2:
        return 'Facilmente Removível';
      default:
        return '';
    }
  }

  /// "31 pontos" ou "14 pontos de equipamento"
  static String custoPacote(Map pacote) {
    if (CustoPoderes.eEquipamento(pacote)) {
      return PowerGeneric.textoPontos(
          CustoPoderes.custoBruto(pacote), ' de equipamento');
    }
    return PowerGeneric.textoPontos(CustoPoderes.custoItem(pacote));
  }

  static String nomePacote(Map pacote) => "${pacote["nome"] ?? ''}".isEmpty
      ? "${pacote["efeito"] ?? 'Pacote'}"
      : "${pacote["nome"]}";

  // Item da lista: borda lateral na cor do cabeçalho e fundo do painel
  static pw.Widget item(pw.Widget conteudo, TemaFicha tema, int nivel) =>
      pw.Container(
        // Com alinhamento o item ocupa a largura toda, como no CAIO
        alignment: pw.Alignment.centerLeft,
        margin: pw.EdgeInsets.only(left: recuo * nivel, bottom: 2),
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
        decoration: pw.BoxDecoration(
          color: tema.pdfCorpoPri,
          border: pw.Border(
            left: pw.BorderSide(color: tema.pdfCabecalhoPri, width: 2),
          ),
        ),
        child: conteudo,
      );

  // Linha de resumo do pacote: "Nome, Removível - 31 pontos"
  static pw.Widget resumoPacote(Map pacote, TemaFicha tema, String prefixo) {
    String removivel = removivelPacote(pacote);
    return pw.RichText(
      text: pw.TextSpan(
        style: pw.TextStyle(color: tema.pdfTextoCabecalho),
        children: [
          if (prefixo.isNotEmpty)
            pw.TextSpan(
                text: prefixo,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.TextSpan(
              text: nomePacote(pacote),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          if (removivel.isNotEmpty) pw.TextSpan(text: ', $removivel'),
          const pw.TextSpan(text: ' - '),
          pw.TextSpan(
            text: custoPacote(pacote),
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: tema.pdfTextoCabecalho,
              background: pw.BoxDecoration(color: tema.pdfCabecalhoPri),
            ),
          ),
        ],
      ),
    );
  }

  static Future<List<pw.Widget>> packege(Map packged, TemaFicha tema,
      [int nivel = 0, String prefixoPacote = '']) async {
    List efeitos = packged["efeitos"] ?? [];
    String prefixo = prefixoDoTipo(packged["tipo"]);

    List<pw.Widget> linhas = [
      item(resumoPacote(packged, tema, prefixoPacote), tema, nivel),
    ];
    for (int i = 0; i < efeitos.length; i++) {
      Map efeito = efeitos[i];
      String prefixoEfeito = i > 0 ? prefixo : '';
      if (CustoPoderes.ePacote(efeito)) {
        linhas.addAll(await packege(efeito, tema, nivel + 1, prefixoEfeito));
      } else {
        linhas.add(item(
          await customPower(PowerGeneric(), efeito, prefixoEfeito, tema),
          tema,
          nivel + 1,
        ));
      }
    }
    return linhas;
  }

  static Future<List<pw.Widget>> classificador(List poder, [TemaFicha tema = TemaFicha.padrao]) async {
    List<pw.Widget> wigetPoderes = [];

    for (Map pd in poder) {
      if (CustoPoderes.ePacote(pd)) {
        wigetPoderes.addAll(await packege(pd, tema));
      } else {
        wigetPoderes
            .add(item(await customPower(PowerGeneric(), pd, '', tema), tema, 0));
      }
    }

    return wigetPoderes;
  }
}
