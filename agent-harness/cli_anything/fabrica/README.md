# cli-anything-fabrica

CLI do **Fábrica do Multiverso** (fichas de Mutantes & Malfeitores 3ª edição), no padrão
[CLI-Anything](https://github.com/HKUDS/CLI-Anything). Com ela você (ou um agente de IA)
cria, edita, valida e exporta fichas pelo terminal, nos mesmos arquivos `.zip`/`.json` do app.

Os cálculos não são reimplementados: custo de poderes, limites de NP, validação, PDF e
importação do Poder Supremo rodam no **motor Dart do próprio app** (`lib/script`), via
`flutter test`. Edições simples (atribuir graduações, nome, complicações) são feitas direto no JSON.

## Requisitos

- Python ≥ 3.10
- **Flutter SDK** no `PATH` (ou `FABRICA_FLUTTER=/caminho/flutter`). Os comandos que usam o motor
  falham com uma mensagem clara sem ele.
- O projeto `fabrica_do_multiverso` (detectado pela pasta atual, por `--projeto` ou `FABRICA_PROJETO`).
  Como o harness fica em `fabrica_do_multiverso/agent-harness/`, ele acha o projeto sozinho.

## Instalação (no `.venv` do workspace)

```bash
cd fabrica_do_multiverso/agent-harness
../../.venv/bin/pip install -e '.[test]'
source ../../.venv/bin/activate
cli-anything-fabrica --help
```

A primeira chamada ao motor compila o app para testes (~40 s); as seguintes levam ~5 s.

## Uso

Modo direto: `-f ARQUIVO` abre a ficha e salva cada alteração nela.

```bash
cli-anything-fabrica -f aurora.zip ficha nova -n "Aurora" --np 10
cli-anything-fabrica -f aurora.zip habilidade definir Luta 6
cli-anything-fabrica -f aurora.zip defesa definir Esquiva 6
cli-anything-fabrica -f aurora.zip pericia definir Percepção 8
cli-anything-fabrica -f aurora.zip poder adicionar Dano -n "Rajada Solar" -g 10 -m E049
cli-anything-fabrica -f aurora.zip poder adicionar Imunidade -o OP01 -o OP02
cli-anything-fabrica -f aurora.zip vantagem adicionar "Ataque Corpo-a-Corpo" -g 2
cli-anything-fabrica -f aurora.zip ficha analisar
cli-anything-fabrica -f aurora.zip ficha validar --estrito   # código 2 se houver problemas
cli-anything-fabrica -f aurora.zip exportar pdf aurora.pdf --tema Claro
cli-anything-fabrica importar poder-supremo portfolio.json -i 0 -o convertido.zip
```

`--json` em qualquer comando dá saída JSON (erros: `{"erro": "..."}` e código 1).

Modo interativo (REPL, com desfazer/refazer): `cli-anything-fabrica` ou `cli-anything-fabrica -f aurora.zip`.

```
◆ fabrica ❯ ficha abrir aurora.zip
◆ fabrica [Aurora] ❯ habilidade definir FOR 9
◆ fabrica [Aurora*] ❯ desfazer
◆ fabrica [Aurora*] ❯ ficha salvar
◆ fabrica [Aurora] ❯ sair
```

### Grupos de comandos

| Grupo | Comandos |
|---|---|
| `ficha` | `nova`, `abrir`, `salvar`, `fechar`, `info`, `mostrar`, `analisar`*, `validar`*, `normalizar`*, `imagem` |
| `personagem` | `nome`, `np` |
| `habilidade` | `listar`, `definir`, `ausente` |
| `defesa` | `listar`, `definir` |
| `pericia` | `listar`, `definir` |
| `vantagem` | `listar`, `adicionar`*, `remover`, `graduar` |
| `poder` | `listar`, `mostrar`, `adicionar`*, `graduacao`*, `remover`, `renomear`, `descrever` |
| `complicacao` | `listar`, `adicionar`, `remover` |
| `progressao` | `listar`, `adicionar`, `remover`, `ativar [--nao]` |
| `ofensiva` | `--desarmado/--sem-desarmado`, `--arremesso/--sem-arremesso` |
| `catalogo` | `efeitos`, `opcoes`, `modificadores`, `vantagens`, `pericias` |
| `exportar` | `pdf`*, `json`, `zip` |
| `importar` | `poder-supremo`* |
| `sessao` | `status`, `desfazer`, `refazer`, `historico` |

\* usa o motor do app (Flutter).

Poderes são referenciados por índice (`0`, `1.2` dentro de pacotes), nome ou `idCriacao`.
Habilidades, perícias, defesas e vantagens aceitam id (`FOR`, `P008`, `D001`, `V021`) ou nome
(sem acento e sem caixa).

### Limitações

- Pacotes de efeitos (arranjos, equipamentos) e alvos de efeitos de bônus (Característica Aumentada,
  Crescimento) ainda são montados no app; a CLI lê, valida, lista e remove esses poderes.
- `poder graduacao` só altera efeitos no nível raiz.

## Testes

```bash
cd fabrica_do_multiverso/agent-harness
CLI_ANYTHING_FORCE_INSTALLED=1 python -m pytest cli_anything/fabrica/tests/ -v -s
```

Veja `tests/TEST.md`.
