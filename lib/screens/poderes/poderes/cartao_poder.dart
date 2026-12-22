//# Cartão de poder do layout de computador
// Usado na lista de poderes e dentro dos pacotes.

import 'package:material_ui/material_ui.dart';

class CartaoPoder extends StatelessWidget {
  final String titulo;
  final String subtitulo;

  /// Nomes dos efeitos de um pacote (vazio para um poder comum).
  final List<String> efeitos;
  final VoidCallback onTap;
  final VoidCallback onCopiar;
  final VoidCallback onRemover;

  const CartaoPoder({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.efeitos = const [],
    required this.onTap,
    required this.onCopiar,
    required this.onRemover,
  });

  /// Nome de cada efeito de um pacote, como na lista do celular.
  static List<String> nomesEfeitos(List efeitos) => [
        for (final Map e in efeitos)
          "${e["nome"]}".isEmpty
              ? "${e["efeito"]}"
              : "${e["nome"]}: ${e["efeito"]}",
      ];

  @override
  Widget build(BuildContext context) {
    final ColorScheme cores = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(subtitulo,
                            style: TextStyle(color: cores.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copiar poder',
                    icon: const Icon(Icons.content_copy),
                    onPressed: onCopiar,
                  ),
                  IconButton(
                    tooltip: 'Remover poder',
                    icon: const Icon(Icons.delete),
                    onPressed: onRemover,
                  ),
                ],
              ),
              if (efeitos.isNotEmpty) ...[
                const Divider(height: 20, endIndent: 12),
                for (final String efeito in efeitos)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 2, 12, 2),
                    child: Text(efeito),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Cartões de altura livre em duas colunas (uma se o espaço for estreito),
/// na ordem da ficha: da esquerda para a direita, linha a linha.
class GradePoderes extends StatelessWidget {
  final List<Widget> cartoes;

  const GradePoderes({super.key, required this.cartoes});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final int colunas = limites.maxWidth >= 720 ? 2 : 1;
        return Column(
          children: [
            for (int i = 0; i < cartoes.length; i += colunas)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int c = 0; c < colunas; c++) ...[
                        if (c > 0) const SizedBox(width: 12),
                        Expanded(
                          child: i + c < cartoes.length
                              ? cartoes[i + c]
                              : const SizedBox(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
