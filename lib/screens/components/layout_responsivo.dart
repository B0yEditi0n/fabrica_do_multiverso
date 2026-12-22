//# Layout responsivo (celular x computador)
//
// Abaixo de [larguraDesktop] o app usa o layout de celular de sempre: os
// helpers daqui devolvem o widget sem mudança nenhuma. A partir dela, o
// conteúdo ganha largura máxima, colunas e o menu lateral fica fixo.

import 'package:material_ui/material_ui.dart';

/// Largura (px lógicos) a partir da qual vale o layout de computador.
const double larguraDesktop = 900;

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
/// No celular devolve [child] intacto.
class LarguraMaxima extends StatelessWidget {
  final double maxima;
  final Widget child;

  const LarguraMaxima({super.key, this.maxima = 1100, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!ehDesktop(context)) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxima),
        child: child,
      ),
    );
  }
}

/// Total da seção num selo na barra superior (layout de computador).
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

/// Botão flutuante de adicionar. No celular é o botão redondo de sempre;
/// no computador mostra também o texto.
Widget botaoAdicionar(
  BuildContext context, {
  required String tooltip,
  required String rotulo,
  required VoidCallback onPressed,
}) {
  if (!ehDesktop(context)) {
    return FloatingActionButton(
      tooltip: tooltip,
      onPressed: onPressed,
      child: const Icon(Icons.add),
    );
  }
  return FloatingActionButton.extended(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: const Icon(Icons.add),
    label: Text(rotulo,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
  );
}

/// Grade de cartões do layout de computador: colunas de até [larguraItem]
/// e altura fixa [alturaItem], com espaço no fim para o botão flutuante.
SliverGridDelegate gradeDesktop({
  required double larguraItem,
  required double alturaItem,
}) {
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: larguraItem,
    mainAxisExtent: alturaItem,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
  );
}

/// Espaçamento interno das listas e grades no computador.
const EdgeInsets paddingDesktop = EdgeInsets.fromLTRB(24, 20, 24, 96);
