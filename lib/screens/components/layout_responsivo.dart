//# Layout responsivo (celular x computador)
//
// As telas são as mesmas nos dois: cartões que mudam de número de colunas
// conforme a largura. A partir de [larguraDesktop] o conteúdo ganha largura
// máxima e o menu lateral fica fixo; abaixo dela o menu é uma gaveta.

import 'package:material_ui/material_ui.dart';

/// Largura (px lógicos) a partir da qual vale o layout de computador.
const double larguraDesktop = 900;

/// Abaixo desta largura os cartões ocupam a tela toda (celular em pé).
const double larguraCelular = 600;

bool ehCelular(BuildContext context) =>
    MediaQuery.sizeOf(context).width < larguraCelular;

bool ehDesktop(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= larguraDesktop;

/// Marca que a tela está aberta dentro do painel do layout de computador,
/// ao lado do menu fixo: ali ela não tem botão de voltar.
class PainelDesktop extends InheritedWidget {
  const PainelDesktop({super.key, required super.child});

  static bool ativo(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PainelDesktop>() != null;

  @override
  bool updateShouldNotify(PainelDesktop oldWidget) => false;
}

/// Botão de voltar das seções. Dentro do painel do computador a navegação é
/// pelo menu lateral, então não há botão (devolve null).
Widget? botaoVoltar(BuildContext context) {
  if (PainelDesktop.ativo(context)) return null;
  return IconButton(
    icon: const Icon(Icons.arrow_back),
    onPressed: () => Navigator.of(context).pop(),
  );
}

/// Centraliza o conteúdo e limita a largura no computador.
/// No celular ocupa a largura toda, fora da área de gestos do sistema.
class LarguraMaxima extends StatelessWidget {
  final double maxima;
  final Widget child;

  const LarguraMaxima({super.key, this.maxima = 1100, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!ehDesktop(context)) return SafeArea(top: false, child: child);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxima),
        child: child,
      ),
    );
  }
}

/// Total da seção num selo na barra superior.
class TotalBarra extends StatelessWidget {
  final String texto;
  final bool alerta;

  const TotalBarra(this.texto, {super.key, this.alerta = false});

  @override
  Widget build(BuildContext context) {
    final ColorScheme cores = Theme.of(context).colorScheme;
    final Color cor = alerta ? cores.error : cores.primary;
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cor.withValues(alpha: 0.5)),
          ),
          child: Text(
            texto,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: cor),
          ),
        ),
      ),
    );
  }
}

/// Botão flutuante de adicionar, com ícone e texto.
Widget botaoAdicionar({
  required String tooltip,
  required String rotulo,
  required VoidCallback onPressed,
}) {
  return FloatingActionButton.extended(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: const Icon(Icons.add),
    label: Text(rotulo,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
  );
}

/// Grade de cartões com altura fixa [alturaItem]. No celular tem
/// [colunasCelular] colunas; em telas maiores, colunas de até [larguraItem].
SliverGridDelegate gradeCartoes(
  BuildContext context, {
  required double larguraItem,
  required double alturaItem,
  int colunasCelular = 1,
}) {
  if (ehCelular(context)) {
    // Celulares muito estreitos não comportam dois cartões lado a lado
    final bool estreito = MediaQuery.sizeOf(context).width < 350;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: estreito ? 1 : colunasCelular,
      mainAxisExtent: alturaItem,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
    );
  }
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: larguraItem,
    mainAxisExtent: alturaItem,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
  );
}

/// Espaçamento interno das listas e grades, com espaço no fim para o botão
/// flutuante não cobrir o último item.
EdgeInsets paddingLista(BuildContext context) => ehCelular(context)
    ? const EdgeInsets.fromLTRB(12, 12, 12, 96)
    : const EdgeInsets.fromLTRB(24, 20, 24, 96);
