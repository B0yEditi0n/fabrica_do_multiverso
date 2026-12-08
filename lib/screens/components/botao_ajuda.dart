//# Botão de ajuda "?"
//
// Abre no navegador o link com a regra de uma opção da ficha.
// Os links ficam em assets/links_ajuda.json, separados por módulo
// (habilidades, defesas, pericias, vantagens, efeitos, pacotes) e por ID.
// Sem URL preenchida para o ID, o botão não aparece.

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class LinksAjuda {
  static const String caminho = 'assets/links_ajuda.json';
  static Future<Map<String, dynamic>>? _carregando;

  // Lê o JSON uma única vez e guarda em memória
  static Future<Map<String, dynamic>> carregar() {
    return _carregando ??= rootBundle.loadString(caminho).then((texto) {
      final dados = jsonDecode(texto);
      return dados is Map<String, dynamic> ? dados : <String, dynamic>{};
    }).catchError((_) => <String, dynamic>{});
  }

  // URL do ID no módulo, ou null se não houver
  static String? url(Map<String, dynamic> dados, String modulo, String? id) {
    if (id == null) return null;
    final grupo = dados[modulo];
    if (grupo is! Map) return null;
    final item = grupo[id];
    final valor = item is Map ? item['url'] : item;
    if (valor is! String || valor.trim().isEmpty) return null;
    return valor.trim();
  }
}

class BotaoAjuda extends StatelessWidget {
  final String modulo;
  final String? id;
  final double tamanho;

  const BotaoAjuda({
    super.key,
    required this.modulo,
    required this.id,
    this.tamanho = 20,
  });

  // Pacotes (P###) e efeitos (E###) dividem o mesmo seletor de poderes
  static String moduloPoder(String? id) =>
      (id != null && id.startsWith('P')) ? 'pacotes' : 'efeitos';

  Future<void> _abrir(BuildContext context, String link) async {
    final uri = Uri.tryParse(link);
    bool abriu = false;
    if (uri != null) {
      try {
        abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        abriu = false;
      }
    }
    if (!abriu && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('Não foi possível abrir: $link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: LinksAjuda.carregar(),
      builder: (context, snapshot) {
        final link = snapshot.hasData
            ? LinksAjuda.url(snapshot.data!, modulo, id)
            : null;
        if (link == null) return const SizedBox.shrink();
        return IconButton(
          icon: const Icon(Icons.help_outline),
          iconSize: tamanho,
          tooltip: 'Como funciona esta regra',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(
            width: tamanho + 12,
            height: tamanho + 12,
          ),
          onPressed: () => _abrir(context, link),
        );
      },
    );
  }
}
