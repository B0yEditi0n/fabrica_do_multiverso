"""Leitura dos catálogos do aplicativo (pasta assets/ do projeto)."""

from __future__ import annotations

import json
import unicodedata
from pathlib import Path

ARQUIVOS = {
    "efeitos": "assets/poderes/efeitos.json",
    "modificadores": "assets/poderes/modificadores.json",
    "pacotes": "assets/poderes/pacotes.json",
    "vantagens": "assets/vantagens.json",
    "pericias": "assets/pericias.json",
    "habilidades": "assets/habilidades.json",
    "defesas": "assets/defesas.json",
}

ACAO = {0: "Nenhuma", 1: "Padrão", 2: "Movimento", 3: "Livre", 4: "Reação"}
ALCANCE = {0: "Pessoal", 1: "Perto", 2: "À Distância", 3: "Percepção", 4: "Graduação"}
DURACAO = {0: "Permanente", 1: "Instantâneo", 2: "Concentração", 3: "Sustentado", 4: "Contínuo"}


def _sem_acento(txt: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", str(txt))
                   if unicodedata.category(c) != "Mn").lower()


def carregar(projeto: Path, nome: str):
    if nome not in ARQUIVOS:
        raise KeyError(f"Catálogo desconhecido: {nome}. Opções: {', '.join(ARQUIVOS)}")
    return json.loads((projeto / ARQUIVOS[nome]).read_text(encoding="utf-8"))


def efeitos(projeto: Path, busca: str = "") -> list[dict]:
    lista = []
    for e in carregar(projeto, "efeitos"):
        if busca and _sem_acento(busca) not in _sem_acento(e["efeito"]) \
                and busca.upper() != e["e_id"]:
            continue
        lista.append({
            "id": e["e_id"], "efeito": e["efeito"], "custo_base": e.get("custo_base", "opções"),
            "acao": ACAO.get(e["acao"], e["acao"]),
            "alcance": ALCANCE.get(e["alcance"], e["alcance"]),
            "duracao": DURACAO.get(e["duracao"], e["duracao"]),
            "classe": e.get("class", "Efeito"),
            "modificadores_proprios": [m["m_id"] for m in e.get("modificadores", [])],
            "opcoes": len(e.get("opt", [])),
        })
    return lista


def opcoes(projeto: Path, efeito: str) -> list[dict]:
    """Opções de efeitos de escolha (Imunidade, Sentidos, Ambiente…)."""
    for e in carregar(projeto, "efeitos"):
        if e["e_id"] == efeito.upper() or _sem_acento(e["efeito"]) == _sem_acento(efeito):
            return [{"id": o["ID"], "desc": o["desc"], "valor": o["valor"],
                     "exige_texto": bool(o.get("espec"))} for o in e.get("opt", [])]
    raise KeyError(f"Efeito '{efeito}' não encontrado")


def modificadores(projeto: Path, busca: str = "", efeito: str | None = None) -> list[dict]:
    lista = []
    for grupo, mods in carregar(projeto, "modificadores").items():
        for m in mods:
            lista.append({**m, "grupo": grupo})
    if efeito:
        for e in carregar(projeto, "efeitos"):
            if e["e_id"] == efeito.upper():
                lista = [{**m, "grupo": "proprios"} for m in e.get("modificadores", [])] + lista
    if busca:
        b = _sem_acento(busca)
        lista = [m for m in lista if b in _sem_acento(m["nome"]) or busca.upper() == m["m_id"]]
    return lista


def vantagens(projeto: Path, busca: str = "") -> list[dict]:
    lista = carregar(projeto, "vantagens")
    if busca:
        b = _sem_acento(busca)
        lista = [v for v in lista if b in _sem_acento(v["nome"]) or busca.upper() == v["id"]]
    return lista


def pericias(projeto: Path) -> list[dict]:
    return carregar(projeto, "pericias")
