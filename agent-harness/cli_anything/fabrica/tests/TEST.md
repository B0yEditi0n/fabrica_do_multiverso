# TEST.md — cli-anything-fabrica

## Plano

| Arquivo | Testes | Escopo |
|---|---|---|
| `test_core.py` | 41 | unidades com dados sintéticos, sem Flutter |
| `test_full_e2e.py` | 14 | motor real do app (flutter test) + comando instalado via subprocess |

### Unidades (`test_core.py`)

- **project**: ida e volta `.zip`/`.json`, imagem no zip, nome com aspas, estrutura inválida,
  portfólio do Poder Supremo recusado com instrução, resumo contando efeitos dentro de pacotes.
- **edicao**: busca por id/nome/prefixo sem acento, ambiguidade, valores inválidos, habilidade ausente,
  Resistência não comprável, vantagens (graduar, remover, concedidas por poder protegidas),
  poderes (índices em pacotes, remoção limpando bônus e vantagens concedidas, renomear),
  complicações, progressão (ids únicos, limites, descrição truncada em 500), ofensiva.
- **sessão**: desfazer/refazer, refazer limpo após nova edição, 50 desfazeres seguidos,
  substituição da ficha pelo motor com desfazer, salvar/reabrir.
- **catálogo/backend**: busca em catálogos sintéticos, localização do projeto, instalação do runner,
  erro claro sem Flutter.

### E2E (`test_full_e2e.py`)

- Motor: ficha nova no formato do app, análise de ficha em branco (0/150 PP), operação inválida.
- **Herói completo**: nova → habilidades/defesa/perícia → poder Dano 10 com Área → vantagem →
  análise (custos por módulo conferidos) → vantagem acima do limite de ataque gera erro →
  `validar --estrito` sai com 2 → regraduação recalcula custo → PDF (`%PDF-`) → zip conferido.
- Perícia acima de NP+10, orçamento estourado, progressão somando NP/PP e desativação.
- Importação do Poder Supremo (fixture do app) e análise do resultado.
- `normalizar` preserva dados; remover/listar poderes; complicações.
- Erros claros com código 1; REPL com desfazer e salvar; catálogo real; efeitos com opções
  (Imunidade soma opções na graduação; Transformar define o custo-base).

Rodar:

```bash
CLI_ANYTHING_FORCE_INSTALLED=1 python -m pytest cli_anything/fabrica/tests/ -v -s
```

## Resultado

```
cli_anything/fabrica/tests/test_core.py::TestProject::test_zip_roundtrip PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_json_roundtrip PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_sem_extensao_vira_zip PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_aspas_no_nome PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_estrutura_invalida PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_portfolio_poder_supremo_recusado PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_arquivo_inexistente PASSED
cli_anything/fabrica/tests/test_core.py::TestProject::test_resumo_conta_pacotes PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_habilidade_por_id_nome_e_prefixo PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_habilidade_ambigua PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_habilidade_valor_invalido PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_ausente_zera PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_resistencia_nao_comprada PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_pericia_sem_acento PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_np PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_vantagens PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_vantagem_de_poder_nao_removida PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_listar_poderes_indices PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_achar_poder PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_remover_pacote_limpa_bonus PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_renomear_descrever PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_complicacoes PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_progressao PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_progressao_descricao_truncada PASSED
cli_anything/fabrica/tests/test_core.py::TestEdicao::test_ofensiva PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_sem_ficha PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_undo_redo PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_nova_edicao_limpa_refazer PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_undo_pesado PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_resultado_com_ficha_substitui PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_salvar_e_reabrir PASSED
cli_anything/fabrica/tests/test_core.py::TestSessao::test_salvar_sem_destino PASSED
cli_anything/fabrica/tests/test_core.py::TestCatalogo::test_efeitos_busca PASSED
cli_anything/fabrica/tests/test_core.py::TestCatalogo::test_modificadores_proprios_primeiro PASSED
cli_anything/fabrica/tests/test_core.py::TestCatalogo::test_vantagens_sem_acento PASSED
cli_anything/fabrica/tests/test_core.py::TestCatalogo::test_catalogo_desconhecido PASSED
cli_anything/fabrica/tests/test_core.py::TestBackend::test_localiza_projeto_explicito PASSED
cli_anything/fabrica/tests/test_core.py::TestBackend::test_localiza_por_variavel PASSED
cli_anything/fabrica/tests/test_core.py::TestBackend::test_runner_existe PASSED
cli_anything/fabrica/tests/test_core.py::TestBackend::test_instala_runner PASSED
cli_anything/fabrica/tests/test_core.py::TestBackend::test_flutter_ausente PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestMotor::test_nova_ficha_tem_formato_do_app PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestMotor::test_analise_em_branco PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestMotor::test_operacao_invalida_falha PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_heroi_completo PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_validacao_pericia_acima_do_limite PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_pontos_acima_do_orcamento PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_progressao_aumenta_np_e_pp PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_importar_poder_supremo PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_normalizar_preserva PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_remover_e_listar PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_erros_claros PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_repl_desfazer PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_catalogo_real PASSED
cli_anything/fabrica/tests/test_full_e2e.py::TestFluxos::test_efeito_com_opcoes PASSED
======================== 55 passed in 182.84s (0:03:02) ========================
```

**55 testes, 100% aprovados, ~3 min** (cada chamada ao motor ≈5 s; a primeira compila o app).

## Lacunas de cobertura

- Montagem de pacotes/arranjos e alvos de efeitos de bônus não são feitas pela CLI (só leitura/remoção).
- `poder graduacao` em efeitos dentro de pacotes não é suportado.
- O PDF é verificado por assinatura e tamanho, não pelo conteúdo visual.
