#!/usr/bin/env bash
# Cria um herói NP 10, valida e gera o PDF. Uso: ./criar_heroi.sh [arquivo.zip]
set -euo pipefail
F="${1:-aurora.zip}"
C="cli-anything-fabrica -f $F"

$C ficha nova -n "Aurora" --np 10
$C habilidade definir Força 4
$C habilidade definir Luta 6
$C habilidade definir Agilidade 4
$C habilidade definir Vigor 6
$C defesa definir Esquiva 6
$C defesa definir Aparar 4
$C defesa definir Vontade 6
$C pericia definir Percepção 8
$C pericia definir Acrobacias 6
$C vantagem adicionar "Ataque Corpo-a-Corpo" -g 2
$C poder adicionar Dano -n "Rajada Solar" -g 10
$C poder adicionar Imunidade -n "Corpo Solar" -o OP01 -o OP02
$C complicacao adicionar "Motivação" "Proteger quem não pode se defender"
$C ficha analisar
$C ficha validar --estrito
$C exportar pdf "${F%.zip}.pdf"
