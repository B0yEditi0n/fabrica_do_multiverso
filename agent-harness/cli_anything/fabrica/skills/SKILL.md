---
name: "cli-anything-fabrica"
description: "Cria, edita, valida e exporta (PDF) fichas de Mutantes & Malfeitores 3e do app Fábrica do Multiverso pela linha de comando, usando o motor de regras do próprio app."
---

# cli-anything-fabrica

CLI do app Fábrica do Multiverso (Flutter). Arquivos de ficha: `.zip` (ficha.json + imagem.jpg) ou `.json`.

## Pré-requisitos

- `pip install -e fabrica_do_multiverso/agent-harness` (Python ≥ 3.10)
- Flutter SDK no PATH; projeto `fabrica_do_multiverso` na pasta atual/acima, `--projeto` ou `FABRICA_PROJETO`.
- Comandos marcados com * chamam o motor (≈5 s cada; a primeira ≈40 s).

## Regras de uso para agentes

- Sempre use `--json`. Sucesso: objeto/lista JSON, código 0. Erro: `{"erro": "..."}`, código 1.
- `-f ARQ` abre a ficha e salva cada alteração nela (não precisa de `ficha salvar`).
- Descubra ids pelo `catalogo` antes de adicionar poderes/vantagens.
- Termine com `ficha validar --estrito` (código 2 = ficha fora das regras; leia `erros[].msg`).

## Comandos

```
ficha nova [-n NOME] [--np N] [-o ARQ]*      ficha abrir|salvar [ARQ]|fechar|info|mostrar
ficha analisar*   (pontos por módulo, totais, iniciativa, npAtual, erros)
ficha validar [--estrito]*    ficha normalizar*    ficha imagem IMG
personagem nome NOME | np N
habilidade listar | definir HAB N | ausente HAB [--nao]     (FOR VIG AGI DES LUT INT PRO PRE)
defesa listar | definir DEF N          (Esquiva, Aparar, Fortitude, Vontade; Resistência é derivada)
pericia listar [--treinadas] | definir PERICIA N
vantagem listar | adicionar VANT [-g N] [-t TEXTO]* | remover VANT | graduar VANT N
poder listar | mostrar REF | remover REF | renomear REF NOME | descrever REF TEXTO
poder adicionar EFEITO [-n NOME] [-g N] [-m MOD[:GRAD]]... [-o OPCAO[:TEXTO]]... [-d DESC]*
poder graduacao REF N*                 (REF = índice "0"/"1.2", nome ou idCriacao)
complicacao listar | adicionar TITULO [DESC] | remover I
progressao listar | adicionar TITULO [--pp N] [--np N] [--data AAAA-MM-DD] | remover I | ativar I [--nao]
ofensiva [--desarmado/--sem-desarmado] [--arremesso/--sem-arremesso]
catalogo efeitos [BUSCA] | opcoes EFEITO | modificadores [BUSCA] [-e EFEITO] | vantagens [BUSCA] | pericias
exportar pdf ARQ [--tema Padrão|Claro]* | json ARQ | zip ARQ
importar poder-supremo ARQ [-i INDICE] [-o ARQ]*
sessao status | desfazer | refazer | historico            (REPL: desfazer, refazer, status)
```

## Exemplo

```bash
F=aurora.zip
cli-anything-fabrica --json -f $F ficha nova -n Aurora --np 10
cli-anything-fabrica --json -f $F habilidade definir Luta 6
cli-anything-fabrica --json catalogo efeitos dano            # → E013
cli-anything-fabrica --json -f $F poder adicionar E013 -n "Rajada" -g 10
cli-anything-fabrica --json -f $F vantagem adicionar V013 -g 2
cli-anything-fabrica --json -f $F ficha analisar
cli-anything-fabrica --json -f $F ficha validar --estrito
cli-anything-fabrica --json -f $F exportar pdf aurora.pdf
```

## Regras do jogo úteis

- Orçamento = 15 × NP + PP da progressão. Habilidade 2 PP/grad, defesa 1, perícia ½, vantagem 1.
- Ataque: acerto + dano ≤ 2×NP; Perto usa Luta + Ataque Corpo-a-Corpo (V013), À Distância usa Destreza + Ataque à Distância (V011).
- Perícia total ≤ NP + 10; Esquiva/Aparar + Resistência ≤ 2×NP; Fortitude + Vontade ≤ 2×NP.
- Não suportado na CLI: montar pacotes/arranjos e configurar alvos de efeitos de bônus (faça no app).
