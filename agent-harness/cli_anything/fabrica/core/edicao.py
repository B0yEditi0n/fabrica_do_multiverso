"""Edições diretas na ficha (campos simples, sem regra de custo envolvida).

Tudo que envolve custo de poder ou catálogo de vantagens passa pelo motor
(ver utils/fabrica_backend.py); aqui ficam só atribuições de valores que o
próprio aplicativo grava como estão.
"""

from __future__ import annotations

import time
import unicodedata
from datetime import date

HABILIDADES = {
    "FOR": "Força", "VIG": "Vigor", "AGI": "Agilidade", "DES": "Destreza",
    "LUT": "Luta", "INT": "Intelecto", "PRO": "Prontidão", "PRE": "Presença",
}
DEFESAS = {"D001": "Esquiva", "D002": "Aparar", "D003": "Fortitude",
           "D004": "Resistência", "D005": "Vontade"}


class EdicaoError(ValueError):
    pass


def _norm(txt) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", str(txt))
                   if unicodedata.category(c) != "Mn").lower().strip()


def _acha(lista: list[dict], chave: str, ref: str, rotulo: str) -> dict:
    """Localiza por id exato ou nome (sem acento, sem caixa, ou prefixo único)."""
    for item in lista:
        if str(item.get(chave, "")).upper() == ref.upper():
            return item
    alvo = _norm(ref)
    exatos = [i for i in lista if _norm(i.get("nome", "")) == alvo]
    if len(exatos) == 1:
        return exatos[0]
    prefixo = [i for i in lista if _norm(i.get("nome", "")).startswith(alvo)]
    if len(prefixo) == 1:
        return prefixo[0]
    if len(exatos) > 1 or len(prefixo) > 1:
        nomes = ", ".join(f"{i.get(chave)} ({i.get('nome')})" for i in (exatos or prefixo))
        raise EdicaoError(f"{rotulo} '{ref}' é ambígua: {nomes}")
    raise EdicaoError(f"{rotulo} '{ref}' não encontrada")


def _inteiro(valor, nome: str, minimo: int | None = None, maximo: int | None = None) -> int:
    try:
        v = int(valor)
    except (TypeError, ValueError) as e:
        raise EdicaoError(f"{nome} deve ser um número inteiro") from e
    if minimo is not None and v < minimo:
        raise EdicaoError(f"{nome} deve ser ≥ {minimo}")
    if maximo is not None and v > maximo:
        raise EdicaoError(f"{nome} deve ser ≤ {maximo}")
    return v


# ── personagem ────────────────────────────────────────────────────
def definir_nome(ficha: dict, nome: str) -> dict:
    ficha["pesonagem"]["nome"] = str(nome)
    return {"nome": ficha["pesonagem"]["nome"]}


def definir_np(ficha: dict, np: int) -> dict:
    ficha["pesonagem"]["np"] = _inteiro(np, "NP", 0, 99)
    return {"np": ficha["pesonagem"]["np"]}


# ── habilidades / defesas / perícias ──────────────────────────────
def definir_habilidade(ficha: dict, ref: str, valor: int) -> dict:
    h = _acha(ficha["habilidades"], "id", ref, "Habilidade")
    h["valor"] = _inteiro(valor, "Graduação", -5, 99)
    h["ausente"] = False
    return {"id": h["id"], "nome": h["nome"], "valor": h["valor"]}


def definir_ausente(ficha: dict, ref: str, ausente: bool = True) -> dict:
    h = _acha(ficha["habilidades"], "id", ref, "Habilidade")
    h["ausente"] = bool(ausente)
    if ausente:
        h["valor"] = 0
    return {"id": h["id"], "nome": h["nome"], "ausente": h["ausente"]}


def definir_defesa(ficha: dict, ref: str, valor: int) -> dict:
    d = _acha(ficha["defesas"], "id", ref, "Defesa")
    if d["id"] == "D004":
        raise EdicaoError("Resistência não é comprada diretamente: vem do Vigor, "
                          "de vantagens (Rolamento Defensivo) e de poderes (Proteção)")
    d["valor"] = _inteiro(valor, "Graduação", 0, 99)
    return {"id": d["id"], "nome": d["nome"], "valor": d["valor"]}


def definir_pericia(ficha: dict, ref: str, valor: int) -> dict:
    p = _acha(ficha["pericias"], "id", ref, "Perícia")
    p["valor"] = _inteiro(valor, "Graduação", 0, 99)
    return {"id": p["id"], "nome": p["nome"], "valor": p["valor"]}


# ── vantagens ─────────────────────────────────────────────────────
def remover_vantagem(ficha: dict, ref: str) -> dict:
    v = _acha(ficha["vantagens"], "id", ref, "Vantagem")
    if v.get("addByPower"):
        raise EdicaoError(f"{v['nome']} foi concedida por um poder; remova o poder")
    ficha["vantagens"].remove(v)
    return {"removida": v["id"], "nome": v["nome"]}


def graduar_vantagem(ficha: dict, ref: str, graduacao: int) -> dict:
    v = _acha(ficha["vantagens"], "id", ref, "Vantagem")
    if not v.get("graduado"):
        raise EdicaoError(f"{v['nome']} não é graduada")
    v["graduacao"] = _inteiro(graduacao, "Graduação", 1, 99)
    return {"id": v["id"], "nome": v["nome"], "graduacao": v["graduacao"]}


# ── poderes (operações que não mudam custo) ───────────────────────
def iterar_poderes(lista: list[dict], caminho: str = ""):
    for i, p in enumerate(lista):
        idx = f"{caminho}{i}"
        yield idx, p
        if p.get("class") == "PacotesEfeitos":
            yield from iterar_poderes(p.get("efeitos", []), f"{idx}.")


def achar_poder(ficha: dict, ref: str) -> tuple[list, dict]:
    """Por idCriacao, índice ('0', '1.2') ou nome. Devolve (lista_mãe, poder)."""
    def mae(idx: str) -> list:
        lista = ficha["poderes"]
        for parte in idx.split(".")[:-1]:
            lista = lista[int(parte)]["efeitos"]
        return lista

    candidatos = list(iterar_poderes(ficha["poderes"]))
    for idx, p in candidatos:
        if ref == idx or ref == p.get("idCriacao"):
            return mae(idx), p
    alvo = _norm(ref)
    achados = [(idx, p) for idx, p in candidatos if _norm(p.get("nome", "")) == alvo]
    if len(achados) == 1:
        return mae(achados[0][0]), achados[0][1]
    if len(achados) > 1:
        raise EdicaoError(f"Poder '{ref}' é ambíguo: use o índice ({', '.join(i for i, _ in achados)})")
    raise EdicaoError(f"Poder '{ref}' não encontrado")


def listar_poderes(ficha: dict) -> list[dict]:
    saida = []
    for idx, p in iterar_poderes(ficha["poderes"]):
        saida.append({
            "indice": idx,
            "nome": p.get("nome", ""),
            "efeito": p.get("efeito", ""),
            "graduacao": p.get("graduacao"),
            "custo": p.get("custo"),
            "classe": p.get("class"),
            "idCriacao": p.get("idCriacao"),
            "modificadores": [f"{m.get('nome')}({m.get('grad', 1)})"
                              for m in p.get("modificadores", []) or []],
        })
    return saida


def remover_poder(ficha: dict, ref: str) -> dict:
    lista, p = achar_poder(ficha, ref)
    ids = {q.get("idCriacao") for _, q in iterar_poderes([p])}
    lista.remove(p)
    # Bônus que o poder aplicava em habilidades, defesas, perícias e vantagens
    for chave in ("habilidades", "defesas", "pericias"):
        for item in ficha.get(chave, []):
            if isinstance(item.get("bonus"), list):
                item["bonus"] = [b for b in item["bonus"]
                                 if b.get("idOrigem") not in ids and b.get("idCriacao") not in ids]
    ficha["vantagens"] = [v for v in ficha.get("vantagens", [])
                          if not (v.get("addByPower") and v.get("idOrigem") in ids)]
    return {"removido": p.get("nome") or p.get("efeito"), "idCriacao": p.get("idCriacao")}


def renomear_poder(ficha: dict, ref: str, nome: str) -> dict:
    _, p = achar_poder(ficha, ref)
    p["nome"] = str(nome)
    return {"idCriacao": p.get("idCriacao"), "nome": p["nome"]}


def descrever_poder(ficha: dict, ref: str, texto: str) -> dict:
    _, p = achar_poder(ficha, ref)
    p["descricao"] = str(texto)
    return {"idCriacao": p.get("idCriacao"), "descricao": p["descricao"]}


# ── complicações ──────────────────────────────────────────────────
def adicionar_complicacao(ficha: dict, titulo: str, desc: str = "") -> dict:
    c = {"titulo": str(titulo), "desc": str(desc)}
    ficha.setdefault("complicacoes", []).append(c)
    return {"indice": len(ficha["complicacoes"]) - 1, **c}


def remover_complicacao(ficha: dict, indice: int) -> dict:
    lista = ficha.get("complicacoes", [])
    i = _inteiro(indice, "Índice", 0, max(len(lista) - 1, 0))
    if not lista:
        raise EdicaoError("Não há complicações")
    return {"removida": lista.pop(i)}


# ── progressão (diário de sessões) ────────────────────────────────
def adicionar_sessao(ficha: dict, titulo: str, pp: int = 0, np: int = 0,
                     data: str | None = None, descricao: str = "",
                     ativo: bool = True) -> dict:
    registros = ficha.setdefault("progressao", []) or []
    ficha["progressao"] = registros
    rid = int(time.time() * 1_000_000)
    while any(r.get("id") == rid for r in registros):
        rid += 1
    r = {
        "id": rid,
        "titulo": str(titulo),
        "data": data or date.today().isoformat(),
        "descricao": str(descricao)[:500],
        "ativo": bool(ativo),
        "pp": _inteiro(pp, "PP", 0, 100),
        "np": _inteiro(np, "NP", 0, 100),
    }
    registros.append(r)
    return r


def _acha_sessao(ficha: dict, ref) -> dict:
    registros = ficha.get("progressao") or []
    for r in registros:
        if str(r.get("id")) == str(ref):
            return r
    try:
        return registros[int(ref)]
    except (ValueError, IndexError) as e:
        raise EdicaoError(f"Sessão '{ref}' não encontrada") from e


def remover_sessao(ficha: dict, ref) -> dict:
    r = _acha_sessao(ficha, ref)
    ficha["progressao"].remove(r)
    return {"removida": r}


def ativar_sessao(ficha: dict, ref, ativo: bool) -> dict:
    r = _acha_sessao(ficha, ref)
    r["ativo"] = bool(ativo)
    return r


# ── ofensiva ──────────────────────────────────────────────────────
def definir_ofensiva(ficha: dict, desarmado: bool | None = None,
                     arremesso: bool | None = None) -> dict:
    o = ficha.setdefault("ofensiva", {"desarmado": True, "arremesso": True})
    if desarmado is not None:
        o["desarmado"] = bool(desarmado)
    if arremesso is not None:
        o["arremesso"] = bool(arremesso)
    return dict(o)
