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

/// Número de colunas no computador conforme a largura disponível
/// (1 no celular).
int colunasDesktop(double largura, {double larguraColuna = 340, int maximo = 3}) {
  if (largura < larguraDesktop * 0.6) return 1;
  return (largura / larguraColuna).floor().clamp(1, maximo);
}
