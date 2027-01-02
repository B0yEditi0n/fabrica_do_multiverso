"""Testes E2E: rodam o motor real do app (Flutter) e o comando instalado.

Exigem o Flutter SDK e o projeto fabrica_do_multiverso. Sem eles os testes
FALHAM (não são pulados), como pede a metodologia CLI-Anything.
"""

import json
import os
import subprocess
import sys
import zipfile
from pathlib import Path

import pytest

from cli_anything.fabrica.core import project
from cli_anything.fabrica.utils import fabrica_backend as motor

PROJETO = motor.localizar_projeto()
FIXTURES = PROJETO / "test" / "fixtures"


def _resolve_cli(name):
    import shutil
    force = os.environ.get("CLI_ANYTHING_FORCE_INSTALLED", "").strip() == "1"
    path = shutil.which(name)
    if path:
        print(f"[_resolve_cli] Using installed command: {path}")
        return [path]
    if force:
        raise RuntimeError(f"{name} not found in PATH. Install with: pip install -e .")
    module = name.replace("cli-anything-", "cli_anything.") + "." + name.split("-")[-1] + "_cli"
    print(f"[_resolve_cli] Falling back to: {sys.executable} -m {module}")
    return [sys.executable, "-m", module]


CLI = _resolve_cli("cli-anything-fabrica")
ENV = {**os.environ, "FABRICA_PROJETO": str(PROJETO)}


def rodar(*args, ok=True):
    p = subprocess.run([*CLI, "--json", *args], capture_output=True, text=True, env=ENV, timeout=900)
    if ok:
        assert p.returncode == 0, p.stdout + p.stderr
    return p


def dados(*args):
    return json.loads(rodar(*args).stdout)


# ── motor direto ──────────────────────────────────────────────────
class TestMotor:
    def test_nova_ficha_tem_formato_do_app(self):
        f = motor.executar("nova", nome="Motor", np=8)["ficha"]
        project.validar_estrutura(f)
        assert f["pesonagem"] == {"nome": "Motor", "np": 8}
        assert len(f["habilidades"]) == 8 and len(f["defesas"]) == 5
        assert len(f["pericias"]) >= 13

    def test_analise_em_branco(self):
        f = motor.executar("nova", np=10)["ficha"]
        a = motor.executar("analisar", ficha=f)["analise"]
        assert a["pontos"]["total"] == 0
        assert a["pontos"]["disponivel"] == 150
        assert a["erros"] == []

    def test_operacao_invalida_falha(self):
        with pytest.raises(motor.BackendError, match="desconhecida"):
            motor.executar("xyz")


# ── CLI instalada, fluxos reais ───────────────────────────────────
class TestFluxos:
    def test_heroi_completo(self, tmp_path):
        """Cria um herói, distribui pontos, adiciona poder e vantagem,
        valida, regradua o poder e exporta PDF."""
        arq = str(tmp_path / "heroi.zip")
        rodar("-f", arq, "ficha", "nova", "-n", "Aurora", "--np", "10")
        rodar("-f", arq, "habilidade", "definir", "FOR", "4")
        rodar("-f", arq, "habilidade", "definir", "Luta", "6")
        rodar("-f", arq, "defesa", "definir", "Esquiva", "6")
        rodar("-f", arq, "pericia", "definir", "Percepção", "8")
        p = dados("-f", arq, "poder", "adicionar", "Dano", "-n", "Rajada Solar", "-g", "10", "-m", "E049")
        assert p["custo"] == 20
        v = dados("-f", arq, "vantagem", "adicionar", "V013", "-g", "2")
        assert v["graduacao"] == 2

        a = dados("-f", arq, "ficha", "analisar")
        assert a["pontos"]["habilidades"] == 20
        assert a["pontos"]["defesas"] == 6
        assert a["pontos"]["pericias"] == 4
        assert a["pontos"]["poderes"] == 20
        assert a["pontos"]["vantagens"] == 2
        esquiva = next(d for d in a["defesas"] if d["id"] == "D001")
        assert esquiva["total"] == 6  # AGI 0 + 6

        # Dano é Perto: Luta 6 + Ataque Corpo-a-Corpo 2 = +8; dano 10 → 18 ≤ 20
        assert not [e for e in a["erros"] if e["tipo"] == "E"]
        rodar("-f", arq, "vantagem", "graduar", "V013", "8")
        erros = dados("-f", arq, "ficha", "validar")["erros"]
        assert any("Rajada Solar" in e["msg"] for e in erros)
        assert rodar("-f", arq, "ficha", "validar", "--estrito", ok=False).returncode == 2

        r = dados("-f", arq, "poder", "graduacao", "Rajada Solar", "4")
        assert r["custo"] == 8

        pdf = tmp_path / "heroi.pdf"
        out = dados("-f", arq, "exportar", "pdf", str(pdf))
        assert pdf.read_bytes()[:5] == b"%PDF-" and out["bytes"] > 1000
        print(f"\n  PDF: {pdf} ({out['bytes']} bytes)")

        with zipfile.ZipFile(arq) as z:
            f = json.loads(z.read("ficha.json"))
        assert f["pesonagem"]["nome"] == "Aurora"
        assert f["poderes"][0]["graduacao"] == 4

    def test_validacao_pericia_acima_do_limite(self, tmp_path):
        arq = str(tmp_path / "p.json")
        rodar("ficha", "nova", "--np", "5", "-o", arq)
        rodar("-f", arq, "pericia", "definir", "P001", "20")
        erros = dados("-f", arq, "ficha", "validar")["erros"]
        assert [e["id"] for e in erros if e["tipo"] == "P"] == [["P001"]]

    def test_pontos_acima_do_orcamento(self, tmp_path):
        arq = str(tmp_path / "o.zip")
        rodar("ficha", "nova", "--np", "1", "-o", arq)
        for h in ("FOR", "VIG", "AGI", "DES"):
            rodar("-f", arq, "habilidade", "definir", h, "5")
        erros = dados("-f", arq, "ficha", "validar")["erros"]
        assert any(e["tipo"] == "T" for e in erros)

    def test_progressao_aumenta_np_e_pp(self, tmp_path):
        arq = str(tmp_path / "prog.zip")
        rodar("ficha", "nova", "--np", "10", "-o", arq)
        rodar("-f", arq, "progressao", "adicionar", "Sessão 1", "--pp", "6", "--np", "1")
        a = dados("-f", arq, "ficha", "analisar")
        assert a["npAtual"] == 11 and a["pontos"]["disponivel"] == 156
        rodar("-f", arq, "progressao", "ativar", "0", "--nao")
        assert dados("-f", arq, "ficha", "analisar")["npAtual"] == 10

    def test_importar_poder_supremo(self, tmp_path):
        arq = tmp_path / "sentinela.zip"
        r = dados("importar", "poder-supremo", str(FIXTURES / "poder_supremo_sentinela.json"), "-o", str(arq))
        assert r["importada"] and r["poderes"] > 0
        a = dados("-f", str(arq), "ficha", "analisar")
        assert a["pontos"]["total"] > 0
        f, _ = project.carregar(arq)
        project.validar_estrutura(f)

    def test_normalizar_preserva(self, tmp_path):
        arq = tmp_path / "n.json"
        rodar("ficha", "nova", "-n", "N", "-o", str(arq))
        rodar("-f", str(arq), "habilidade", "definir", "LUT", "7")
        antes = json.loads(arq.read_text())
        rodar("-f", str(arq), "ficha", "normalizar")
        depois = json.loads(arq.read_text())
        assert depois["habilidades"] == antes["habilidades"]
        assert depois["pesonagem"] == antes["pesonagem"]

    def test_remover_e_listar(self, tmp_path):
        arq = str(tmp_path / "r.zip")
        rodar("ficha", "nova", "-o", arq)
        rodar("-f", arq, "poder", "adicionar", "E013", "-n", "A", "-g", "2")
        rodar("-f", arq, "poder", "adicionar", "E013", "-n", "B", "-g", "3")
        rodar("-f", arq, "poder", "remover", "A")
        ps = dados("-f", arq, "poder", "listar")
        assert [p["nome"] for p in ps] == ["B"]
        rodar("-f", arq, "complicacao", "adicionar", "Motivação", "Proteger a cidade")
        assert dados("-f", arq, "complicacao", "listar")[0]["titulo"] == "Motivação"

    def test_erros_claros(self, tmp_path):
        arq = str(tmp_path / "e.zip")
        rodar("ficha", "nova", "-o", arq)
        p = rodar("-f", arq, "habilidade", "definir", "XYZ", "1", ok=False)
        assert p.returncode == 1 and "não encontrada" in json.loads(p.stdout)["erro"]
        p = rodar("-f", arq, "poder", "adicionar", "efeito-que-nao-existe", ok=False)
        assert p.returncode == 1

    def test_repl_desfazer(self, tmp_path):
        arq = tmp_path / "repl.zip"
        rodar("ficha", "nova", "-o", str(arq))
        script = (f"ficha abrir {arq}\nhabilidade definir FOR 9\npersonagem np 12\n"
                  "desfazer\nficha salvar\nsair\n")
        p = subprocess.run(CLI, input=script, capture_output=True, text=True, env=ENV, timeout=120)
        assert p.returncode == 0, p.stderr
        f, _ = project.carregar(arq)
        assert f["pesonagem"]["np"] == 10
        assert next(h for h in f["habilidades"] if h["id"] == "FOR")["valor"] == 9

    def test_catalogo_real(self):
        es = dados("catalogo", "efeitos")
        assert len(es) == len(json.loads((PROJETO / "assets/poderes/efeitos.json").read_text()))
        assert dados("catalogo", "vantagens", "ataque poderoso")[0]["id"] == "V021"

    def test_efeito_com_opcoes(self, tmp_path):
        """Imunidade: a graduação é a soma das opções; Transformar: as opções
        definem o custo-base."""
        arq = str(tmp_path / "opt.zip")
        rodar("ficha", "nova", "-o", arq)
        imun = dados("-f", arq, "poder", "adicionar", "Imunidade", "-o", "OP01", "-o", "OP02")
        assert (imun["graduacao"], imun["custo"]) == (3, 3)
        tr = dados("-f", arq, "poder", "adicionar", "Transformar", "-g", "3", "-o", "OP01:Pedra em ouro")
        assert tr["custo"] == 6
        p = rodar("-f", arq, "poder", "adicionar", "Imunidade", "-o", "NAOEXISTE", ok=False)
        assert "não existe" in json.loads(p.stdout)["erro"]
