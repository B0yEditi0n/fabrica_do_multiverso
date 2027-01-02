"""Arquivos de ficha: o mesmo formato que o aplicativo lê e grava.

- .zip: `ficha.json` + `imagem.jpg` (formato do botão Salvar do app)
- .json: só a ficha (o app também importa esse formato)
"""

from __future__ import annotations

import io
import json
import zipfile
from pathlib import Path

CHAVES_OBRIGATORIAS = ("pesonagem", "habilidades", "defesas", "poderes",
                       "pericias", "vantagens", "complicacoes")


class FichaError(ValueError):
    """Arquivo ou conteúdo de ficha inválido."""


def validar_estrutura(ficha: dict) -> None:
    if not isinstance(ficha, dict):
        raise FichaError("A ficha deve ser um objeto JSON")
    faltando = [c for c in CHAVES_OBRIGATORIAS if c not in ficha]
    if faltando:
        raise FichaError(f"Ficha sem as chaves: {', '.join(faltando)}")


def carregar(caminho: str | Path) -> tuple[dict, bytes]:
    """Lê uma ficha (.zip ou .json). Devolve (ficha, imagem)."""
    p = Path(caminho)
    if not p.is_file():
        raise FichaError(f"Arquivo não encontrado: {p}")
    if zipfile.is_zipfile(p):
        with zipfile.ZipFile(p) as z:
            nomes = z.namelist()
            if "ficha.json" not in nomes:
                raise FichaError(f"{p} não contém ficha.json")
            ficha = json.loads(z.read("ficha.json").decode("utf-8"))
            imagem = z.read("imagem.jpg") if "imagem.jpg" in nomes else b""
    else:
        try:
            ficha = json.loads(p.read_text(encoding="utf-8-sig"))
        except json.JSONDecodeError as e:
            raise FichaError(f"{p} não é JSON válido: {e}") from e
        imagem = b""
    if isinstance(ficha, dict) and "characters" in ficha and "pesonagem" not in ficha:
        raise FichaError(
            "Este arquivo é um portfólio do Poder Supremo: use `importar poder-supremo`."
        )
    validar_estrutura(ficha)
    return ficha, imagem


def salvar(caminho: str | Path, ficha: dict, imagem: bytes = b"") -> Path:
    """Grava a ficha. Extensão .json grava só o JSON; qualquer outra, o ZIP do app."""
    validar_estrutura(ficha)
    p = Path(caminho)
    p.parent.mkdir(parents=True, exist_ok=True)
    dados = json.dumps(ficha, ensure_ascii=False).encode("utf-8")
    if p.suffix.lower() == ".json":
        tmp = p.with_suffix(p.suffix + ".tmp")
        tmp.write_bytes(dados)
        tmp.replace(p)
        return p
    if p.suffix.lower() != ".zip":
        p = p.with_name(p.name + ".zip")
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("ficha.json", dados)
        z.writestr("imagem.jpg", imagem or b"")
    tmp = p.with_suffix(".zip.tmp")
    tmp.write_bytes(buf.getvalue())
    tmp.replace(p)
    return p


def resumo(ficha: dict) -> dict:
    """Informações rápidas, sem passar pelo motor."""
    poderes = ficha.get("poderes", [])

    def conta(lista):
        n = 0
        for p in lista:
            n += conta(p.get("efeitos", [])) if p.get("class") == "PacotesEfeitos" else 1
        return n

    prog = ficha.get("progressao") or []
    return {
        "nome": ficha["pesonagem"].get("nome", ""),
        "np": ficha["pesonagem"].get("np", 0),
        "np_progressao": sum(r.get("np", 0) for r in prog if r.get("ativo", True)),
        "pp_progressao": sum(r.get("pp", 0) for r in prog if r.get("ativo", True)),
        "habilidades": {h["id"]: h.get("valor", 0) for h in ficha["habilidades"]},
        "poderes": len(poderes),
        "efeitos": conta(poderes),
        "vantagens": len(ficha.get("vantagens", [])),
        "pericias_treinadas": sum(1 for p in ficha["pericias"] if p.get("valor", 0) > 0),
        "complicacoes": len(ficha.get("complicacoes", [])),
        "sessoes": len(prog),
    }
