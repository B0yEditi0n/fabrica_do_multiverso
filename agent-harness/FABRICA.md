# FABRICA.md — análise e SOP do harness

## O software

Fábrica do Multiverso é um app Flutter (web, Android, desktop) que monta fichas de
Mutantes & Malfeitores 3e. Não tem API nem linha de comando; o estado é um único objeto
`Ficha` (`lib/script/ficha.dart`) serializado por `returnObjJson()`.

### Formato de dados

`.zip` com `ficha.json` + `imagem.jpg` (botão Salvar do app), ou o `ficha.json` sozinho.

```
pesonagem {nome, np}       # sic: "pesonagem" é a chave real
habilidades[]  {id: FOR..PRE, valor, bonus[], ausente}
defesas[]      {id: D001..D005, valor, bonus[], idHabi, idOpDefesa}
pericias[]     {id: P001.., valor, idHab, treinado, bonus[], classe}
vantagens[]    {id: V001.., graduado, graduacao, txtDec, addByPower, idOrigem, ...}
poderes[]      efeitos {e_id, class, graduacao, modificadores[], custo, idCriacao, opt[]?}
               ou PacotesEfeitos {efeitos[]}
complicacoes[] {titulo, desc}
progressao[]   {id, titulo, data, descricao, ativo, pp, np}
ofensiva       {desarmado, arremesso}
```

### Regras (motor)

- Custos: `Ficha.resumoPontos()` (habilidade 2/grad, defesa 1, perícia ½, vantagem 1, poderes por `CustoPoderes`).
- Orçamento: 15 PP × NP inicial + PP da progressão; NP atual = NP inicial + NP da progressão.
- Validação: `ValidaNpPersonagem.validacaoGeral()` (perícias ≤ NP+10, pares de defesas ≤ 2×NP,
  acerto+dano ≤ 2×NP, dependências de modificadores, orçamento, tetos de vantagens).

## Arquitetura do harness

| Camada | O que faz |
|---|---|
| `core/project.py` | lê/grava `.zip`/`.json` no formato do app |
| `core/session.py` | ficha aberta, desfazer/refazer (snapshots), status |
| `core/edicao.py` | atribuições diretas (sem custo envolvido) |
| `core/catalogo.py` | leitura de `assets/*.json` |
| `utils/fabrica_backend.py` | roda `dart/motor_cli_test.dart` com `flutter test` no projeto |
| `dart/motor_cli_test.dart` | ponte: `nova`, `normalizar`, `analisar`, `poder-novo`, `poder-graduacao`, `vantagem-nova`, `pdf`, `importar-poder-supremo` |

O runner é copiado para `<projeto>/.dart_tool/cli_anything_fabrica/` (ignorado pelo git) e recebe
o pedido por arquivo JSON (`FABRICA_CLI_REQ`), devolvendo a resposta em outro arquivo.
Assim nada é acrescentado à pasta `test/` do app e o `flutter test` normal não muda.

## SOP para agentes

1. `catalogo efeitos|modificadores|vantagens|opcoes` para descobrir ids.
2. `-f ficha.zip ficha nova` → edições → `ficha analisar --json` para ver pontos/erros.
3. `ficha validar --estrito` como verificação final; `exportar pdf` para o documento.
