/*
  Progressão do personagem (diário de sessões).

  Ao fim de cada sessão o mestre concede experiência (XP). No M&M a
  experiência é paga em Pontos de Poder (PP): 1 XP = 1 PP. Uma sessão também
  pode aumentar o Nível de Poder (NP).

  Cada registro:
    id        - identificador único (milissegundos da criação)
    titulo    - nome da sessão
    data      - data do jogo, "aaaa-mm-dd"
    descricao - o que aconteceu / por que ganhou (até 500 caracteres)
    ativo     - só registros ativos somam na ficha
    pp        - Pontos de Poder (XP) ganhos na sessão (0 a 100)
    np        - Níveis de Poder ganhos na sessão (0 a 100)

  Referência: Diário de Progressão do React-Mutants-Masterminds-Character-Sheet
  (Journal: title, date, description, active, powerPoints, powerLevel).
*/
class ManipulaProgressao {
  static const int limiteValor = 100;
  static const int limiteDescricao = 500;

  List<Map> registros = [];

  static String dataHoje([DateTime? agora]) {
    DateTime d = agora ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static int _limita(dynamic valor) {
    int v = valor is num ? valor.toInt() : int.tryParse('$valor') ?? 0;
    if (v < 0) return 0;
    if (v > limiteValor) return limiteValor;
    return v;
  }

  /// Normaliza um registro vindo da tela ou de um arquivo.
  static Map normaliza(Map r) {
    String descricao = (r["descricao"] ?? "").toString();
    if (descricao.length > limiteDescricao) {
      descricao = descricao.substring(0, limiteDescricao);
    }
    return {
      "id": r["id"] is int ? r["id"] : DateTime.now().microsecondsSinceEpoch,
      "titulo": (r["titulo"] ?? "").toString(),
      "data": (r["data"] ?? "").toString(),
      "descricao": descricao,
      "ativo": r["ativo"] ?? true,
      "pp": _limita(r["pp"]),
      "np": _limita(r["np"]),
    };
  }

  /// Registro novo, ativo, datado de hoje e sem ganhos.
  Map novo() {
    int id = DateTime.now().microsecondsSinceEpoch;
    // Dois registros criados no mesmo instante não podem ter o mesmo id
    while (registros.any((r) => r["id"] == id)) {
      id++;
    }
    return {
      "id": id,
      "titulo": "",
      "data": dataHoje(),
      "descricao": "",
      "ativo": true,
      "pp": 0,
      "np": 0,
    };
  }

  Map adicionar([Map? registro]) {
    Map r = normaliza(registro ?? novo());
    registros.add(r);
    return r;
  }

  /// Substitui o registro com o mesmo id. Return: false se não existir.
  bool atualizar(Map registro) {
    int i = registros.indexWhere((r) => r["id"] == registro["id"]);
    if (i < 0) return false;
    registros[i] = normaliza(registro);
    return true;
  }

  void remover(int id) => registros.removeWhere((r) => r["id"] == id);

  void limpar() => registros.clear();

  Iterable<Map> get _ativos => registros.where((r) => r["ativo"] == true);

  /// XP (Pontos de Poder) somados das sessões ativas.
  int ppGanhos() => _ativos.fold(0, (t, r) => t + (r["pp"] as int));

  /// Níveis de Poder somados das sessões ativas.
  int npGanhos() => _ativos.fold(0, (t, r) => t + (r["np"] as int));

  void reInit(dynamic lista) {
    registros = [];
    if (lista is! List) return;
    for (var r in lista) {
      if (r is! Map) continue;
      Map n = normaliza(r);
      // Arquivo sem id (ou com id repetido): gera um que não colida
      while (registros.any((e) => e["id"] == n["id"])) {
        n["id"] = (n["id"] as int) + 1;
      }
      registros.add(n);
    }
  }
}
