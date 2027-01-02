"""cli-anything-fabrica — CLI do Fábrica do Multiverso (fichas de M&M 3e).

Uso direto (edita o arquivo no lugar):
    cli-anything-fabrica -f heroi.zip habilidade definir FOR 4
    cli-anything-fabrica --json -f heroi.zip ficha analisar

Sem subcomando abre o REPL interativo.
"""

from __future__ import annotations

import json
import shlex
import sys
from pathlib import Path

import click

from cli_anything.fabrica import __version__
from cli_anything.fabrica.core import catalogo as cat
from cli_anything.fabrica.core import edicao, project
from cli_anything.fabrica.core.session import Sessao, SessaoError
from cli_anything.fabrica.utils import fabrica_backend as motor

_sessao = Sessao()
_estado = {"json": False, "projeto": None, "repl": False, "auto_salvar": False}

ERROS = (SessaoError, edicao.EdicaoError, project.FichaError, motor.BackendError,
         KeyError, FileNotFoundError)


# ── saída ─────────────────────────────────────────────────────────
def _saida(dados, humano=None) -> None:
    if _estado["json"]:
        click.echo(json.dumps(dados, ensure_ascii=False, indent=2, default=str))
    elif humano is not None:
        humano(dados)
    else:
        _imprime(dados)


def _imprime(dados, recuo: int = 0) -> None:
    pad = "  " * recuo
    if isinstance(dados, dict):
        for k, v in dados.items():
            if isinstance(v, (dict, list)) and v:
                click.echo(f"{pad}{k}:")
                _imprime(v, recuo + 1)
            else:
                click.echo(f"{pad}{k}: {v}")
    elif isinstance(dados, list):
        for item in dados:
            if isinstance(item, dict):
                click.echo(f"{pad}- " + ", ".join(f"{k}={v}" for k, v in item.items()))
            else:
                click.echo(f"{pad}- {item}")
    else:
        click.echo(f"{pad}{dados}")


def _tabela(cabecalho: list[str], linhas: list[list]) -> None:
    larguras = [max(len(str(c)), *(len(str(l[i])) for l in linhas)) if linhas else len(str(c))
                for i, c in enumerate(cabecalho)]
    click.echo("  ".join(str(c).ljust(w) for c, w in zip(cabecalho, larguras)))
    click.echo("  ".join("─" * w for w in larguras))
    for l in linhas:
        click.echo("  ".join(str(v).ljust(w) for v, w in zip(l, larguras)))


def _falha(msg: str) -> None:
    if _estado["json"]:
        click.echo(json.dumps({"erro": msg}, ensure_ascii=False))
    else:
        click.secho(f"Erro: {msg}", fg="red", err=True)
    if not _estado["repl"]:
        sys.exit(1)


def _comando(f):
    """Transforma exceções conhecidas em mensagem de erro clara."""
    import functools

    @functools.wraps(f)
    def envolto(*a, **kw):
        try:
            return f(*a, **kw)
        except ERROS as e:
            _falha(str(e).strip("'\""))
    return envolto


def _editar(descricao: str, funcao, *args, **kwargs):
    resultado = _sessao.aplicar(descricao, funcao, *args, **kwargs)
    if _estado["auto_salvar"]:
        _sessao.salvar()
    return resultado


def _projeto() -> Path:
    return motor.localizar_projeto(_estado["projeto"])


def _motor(op: str, **params) -> dict:
    if not _estado["json"]:
        click.secho(f"⏳ motor do app: {op}…", fg="bright_black", err=True)
    return motor.executar(op, projeto=_estado["projeto"], **params)


# ── grupo principal ───────────────────────────────────────────────
@click.group(invoke_without_command=True)
@click.option("--json", "usar_json", is_flag=True, help="Saída em JSON (para agentes).")
@click.option("-f", "--ficha", "arquivo", type=click.Path(dir_okay=False),
              help="Ficha (.zip ou .json) a abrir; edições são salvas nela.")
@click.option("--projeto", type=click.Path(file_okay=False),
              help="Pasta do projeto fabrica_do_multiverso (padrão: detecta).")
@click.version_option(__version__, prog_name="cli-anything-fabrica")
@click.pass_context
def cli(ctx, usar_json, arquivo, projeto):
    """Fábrica do Multiverso: crie, edite, valide e exporte fichas de
    Mutantes & Malfeitores 3e pelo terminal."""
    if _estado["repl"]:
        _estado["json"] = _estado.get("json_base", False) or usar_json
    elif usar_json:
        _estado["json"] = True
    if projeto:
        _estado["projeto"] = projeto
    if arquivo and not _estado["repl"]:
        _estado["auto_salvar"] = True
        if Path(arquivo).exists():
            try:
                _sessao.abrir(arquivo)
            except project.FichaError as e:
                _falha(str(e))
        else:
            _sessao.caminho = Path(arquivo)
    if ctx.invoked_subcommand is None:
        ctx.invoke(repl, arquivo=arquivo)


# ── ficha ─────────────────────────────────────────────────────────
@cli.group()
def ficha():
    """Criar, abrir, salvar, analisar e validar fichas."""


@ficha.command("nova")
@click.option("-n", "--nome", default="", help="Nome do personagem.")
@click.option("--np", type=int, default=10, show_default=True, help="Nível de poder.")
@click.option("-o", "--saida", type=click.Path(dir_okay=False), help="Arquivo a criar.")
@_comando
def ficha_nova(nome, np, saida):
    """Cria uma ficha em branco (pelo motor do app)."""
    r = _motor("nova", nome=nome, np=np)
    destino = saida or (_sessao.caminho if _sessao.ficha is None else None)
    _sessao.definir(r["ficha"], destino)
    if destino:
        _sessao.salvar(destino)
    _saida({"criada": True, "arquivo": str(_sessao.caminho) if _sessao.caminho else None,
            **project.resumo(_sessao.ficha)})


@ficha.command("abrir")
@click.argument("arquivo", type=click.Path(exists=True, dir_okay=False))
@_comando
def ficha_abrir(arquivo):
    """Abre uma ficha .zip ou .json."""
    _sessao.abrir(arquivo)
    _saida({"arquivo": arquivo, **project.resumo(_sessao.ficha)})


@ficha.command("salvar")
@click.argument("arquivo", required=False, type=click.Path(dir_okay=False))
@_comando
def ficha_salvar(arquivo):
    """Salva a ficha (.zip no formato do app, ou .json)."""
    p = _sessao.salvar(arquivo)
    _saida({"salva": str(p)})


@ficha.command("fechar")
@click.option("--forcar", is_flag=True, help="Descarta alterações não salvas.")
@_comando
def ficha_fechar(forcar):
    """Fecha a ficha aberta."""
    if _sessao.modificada and not forcar:
        raise SessaoError("Há alterações não salvas (use --forcar ou `ficha salvar`)")
    _sessao.fechar()
    _saida({"fechada": True})


@ficha.command("info")
@_comando
def ficha_info():
    """Resumo rápido da ficha (sem o motor)."""
    _sessao.exige_ficha()
    _saida({"arquivo": str(_sessao.caminho) if _sessao.caminho else None,
            **project.resumo(_sessao.ficha)})


@ficha.command("mostrar")
@_comando
def ficha_mostrar():
    """Imprime o JSON completo da ficha."""
    click.echo(json.dumps(_sessao.exige_ficha(), ensure_ascii=False, indent=2))


def _humano_analise(a: dict) -> None:
    pts = a["pontos"]
    click.secho(f"{a['nome'] or '(sem nome)'} — NP {a['npAtual']}"
                f"{' (inicial ' + str(a['np']) + ')' if a['npAtual'] != a['np'] else ''}"
                f" · Iniciativa {a['iniciativa']:+d}", bold=True)
    click.echo()
    _tabela(["Módulo", "PP"], [[k.capitalize(), pts[k]] for k in
                               ("habilidades", "defesas", "pericias", "vantagens", "poderes")])
    click.echo(f"\nTotal {pts['total']} / {pts['disponivel']} disponíveis "
               f"(restam {pts['restante']}) · Equipamento {pts['equipamentoUsado']}"
               f"/{pts['equipamentoDisponivel']}")
    click.echo()
    _tabela(["Habilidade", "Grad", "Total"],
            [[h["nome"], "—" if h["ausente"] else h["valor"], h["total"]] for h in a["habilidades"]])
    click.echo()
    _tabela(["Defesa", "Grad", "Total"], [[d["nome"], d["valor"], d["total"]] for d in a["defesas"]])
    _humano_erros(a["erros"])


def _humano_erros(erros: list) -> None:
    click.echo()
    if not erros:
        click.secho("✓ Ficha dentro das regras", fg="green")
        return
    click.secho(f"✗ {len(erros)} problema(s):", fg="red")
    for e in erros:
        click.echo(f"  [{e['tipo']}] {e['msg']}")


@ficha.command("analisar")
@_comando
def ficha_analisar():
    """Pontos gastos, totais, iniciativa e validação (motor do app)."""
    r = _motor("analisar", ficha=_sessao.exige_ficha())
    _saida(r["analise"], _humano_analise)


@ficha.command("validar")
@click.option("--estrito", is_flag=True, help="Sai com código 2 se houver problemas.")
@_comando
def ficha_validar(estrito):
    """Valida limites de NP, pontos e vantagens (motor do app)."""
    r = _motor("analisar", ficha=_sessao.exige_ficha())
    erros = r["analise"]["erros"]
    _saida({"valida": not erros, "erros": erros}, lambda d: _humano_erros(d["erros"]))
    if estrito and erros and not _estado["repl"]:
        sys.exit(2)


@ficha.command("normalizar")
@_comando
def ficha_normalizar():
    """Recarrega a ficha no motor e grava o formato canônico do app."""
    _editar("normalizar", lambda f: _motor("normalizar", ficha=f))
    _saida({"normalizada": True})


@ficha.command("imagem")
@click.argument("arquivo", type=click.Path(exists=True, dir_okay=False))
@_comando
def ficha_imagem(arquivo):
    """Define o retrato do personagem (vai no .zip e no PDF)."""
    _sessao.exige_ficha()
    _sessao.imagem = Path(arquivo).read_bytes()
    _sessao.modificada = True
    if _estado["auto_salvar"]:
        _sessao.salvar()
    _saida({"imagem": arquivo, "bytes": len(_sessao.imagem)})


# ── personagem ────────────────────────────────────────────────────
@cli.group()
def personagem():
    """Nome e nível de poder."""


@personagem.command("nome")
@click.argument("nome")
@_comando
def personagem_nome(nome):
    _saida(_editar(f"nome = {nome}", edicao.definir_nome, nome))


@personagem.command("np")
@click.argument("np", type=int)
@_comando
def personagem_np(np):
    """Define o NP inicial (a progressão soma por cima)."""
    _saida(_editar(f"NP = {np}", edicao.definir_np, np))


# ── habilidades / defesas / perícias ──────────────────────────────
@cli.group()
def habilidade():
    """Habilidades (FOR, VIG, AGI, DES, LUT, INT, PRO, PRE)."""


@habilidade.command("listar")
@_comando
def habilidade_listar():
    hs = [{"id": h["id"], "nome": h["nome"], "valor": h["valor"],
           "ausente": h.get("ausente", False), "bonus": sum(b.get("valor", 0) for b in h.get("bonus", []))}
          for h in _sessao.exige_ficha()["habilidades"]]
    _saida(hs, lambda d: _tabela(["ID", "Habilidade", "Grad", "Bônus", "Ausente"],
                                 [[h["id"], h["nome"], h["valor"], h["bonus"], "sim" if h["ausente"] else ""] for h in d]))


@habilidade.command("definir")
@click.argument("habilidade")
@click.argument("valor", type=int)
@_comando
def habilidade_definir(habilidade, valor):
    """Ex.: habilidade definir FOR 4  |  habilidade definir Agilidade 2"""
    _saida(_editar(f"habilidade {habilidade} = {valor}", edicao.definir_habilidade, habilidade, valor))


@habilidade.command("ausente")
@click.argument("habilidade")
@click.option("--nao", is_flag=True, help="Volta a ter a habilidade.")
@_comando
def habilidade_ausente(habilidade, nao):
    """Marca a habilidade como ausente (devolve 10 PP)."""
    _saida(_editar(f"habilidade {habilidade} ausente", edicao.definir_ausente, habilidade, not nao))


@cli.group()
def defesa():
    """Esquiva, Aparar, Fortitude, Vontade (Resistência é derivada)."""


@defesa.command("listar")
@_comando
def defesa_listar():
    ds = [{"id": d["id"], "nome": d["nome"], "valor": d["valor"], "habilidade": d.get("idHabi")}
          for d in _sessao.exige_ficha()["defesas"]]
    _saida(ds, lambda d: _tabela(["ID", "Defesa", "Grad", "Hab"],
                                 [[x["id"], x["nome"], x["valor"], x["habilidade"]] for x in d]))


@defesa.command("definir")
@click.argument("defesa")
@click.argument("valor", type=int)
@_comando
def defesa_definir(defesa, valor):
    """Ex.: defesa definir Esquiva 6  |  defesa definir D005 4"""
    _saida(_editar(f"defesa {defesa} = {valor}", edicao.definir_defesa, defesa, valor))


@cli.group()
def pericia():
    """Perícias."""


@pericia.command("listar")
@click.option("--treinadas", is_flag=True, help="Só as com graduação.")
@_comando
def pericia_listar(treinadas):
    ps = [{"id": p["id"], "nome": p["nome"], "valor": p["valor"], "habilidade": p.get("idHab")}
          for p in _sessao.exige_ficha()["pericias"] if not treinadas or p["valor"] > 0]
    _saida(ps, lambda d: _tabela(["ID", "Perícia", "Grad", "Hab"],
                                 [[x["id"], x["nome"], x["valor"], x["habilidade"]] for x in d]))


@pericia.command("definir")
@click.argument("pericia")
@click.argument("valor", type=int)
@_comando
def pericia_definir(pericia, valor):
    """Ex.: pericia definir Percepção 8  |  pericia definir P001 4"""
    _saida(_editar(f"perícia {pericia} = {valor}", edicao.definir_pericia, pericia, valor))


# ── vantagens ─────────────────────────────────────────────────────
@cli.group()
def vantagem():
    """Vantagens."""


@vantagem.command("listar")
@_comando
def vantagem_listar():
    vs = [{"id": v["id"], "nome": v["nome"], "graduacao": v.get("graduacao", 1) if v.get("graduado") else None,
           "texto": v.get("txtDec", ""), "por_poder": bool(v.get("addByPower"))}
          for v in _sessao.exige_ficha()["vantagens"]]
    _saida(vs, lambda d: _tabela(["ID", "Vantagem", "Grad", "Texto"],
                                 [[x["id"], x["nome"], x["graduacao"] or "", x["texto"]] for x in d]))


@vantagem.command("adicionar")
@click.argument("vantagem")
@click.option("-g", "--graduacao", type=int, default=1, show_default=True)
@click.option("-t", "--texto", default="", help="Descrição/escolha (ex.: perícia de Foco).")
@_comando
def vantagem_adicionar(vantagem, graduacao, texto):
    """Adiciona do catálogo por id ou nome. Ex.: vantagem adicionar "Ataque Poderoso" """
    achadas = cat.vantagens(_projeto(), vantagem)
    exata = [v for v in achadas if v["id"] == vantagem.upper() or v["nome"].lower() == vantagem.lower()]
    escolha = exata or achadas
    if len(escolha) != 1:
        raise edicao.EdicaoError(
            f"Vantagem '{vantagem}' " + ("não encontrada" if not escolha else
                                         "ambígua: " + ", ".join(f"{v['id']} {v['nome']}" for v in escolha[:10])))
    vid = escolha[0]["id"]
    r = _editar(f"vantagem + {escolha[0]['nome']}",
                lambda f: _motor("vantagem-nova", ficha=f, id=vid, graduacao=graduacao, texto=texto))
    _saida(r["vantagem"])


@vantagem.command("remover")
@click.argument("vantagem")
@_comando
def vantagem_remover(vantagem):
    _saida(_editar(f"vantagem - {vantagem}", edicao.remover_vantagem, vantagem))


@vantagem.command("graduar")
@click.argument("vantagem")
@click.argument("graduacao", type=int)
@_comando
def vantagem_graduar(vantagem, graduacao):
    _saida(_editar(f"vantagem {vantagem} = {graduacao}", edicao.graduar_vantagem, vantagem, graduacao))


# ── poderes ───────────────────────────────────────────────────────
@cli.group()
def poder():
    """Poderes (efeitos e pacotes)."""


@poder.command("listar")
@_comando
def poder_listar():
    ps = edicao.listar_poderes(_sessao.exige_ficha())
    _saida(ps, lambda d: _tabela(["#", "Nome", "Efeito", "Grad", "Custo", "Modificadores"],
                                 [[p["indice"], p["nome"], p["efeito"], p["graduacao"] if p["graduacao"] is not None else "",
                                   p["custo"] if p["custo"] is not None else "", ", ".join(p["modificadores"])] for p in d]))


@poder.command("mostrar")
@click.argument("poder")
@_comando
def poder_mostrar(poder):
    """Mostra o JSON de um poder (por índice, nome ou idCriacao)."""
    _, p = edicao.achar_poder(_sessao.exige_ficha(), poder)
    click.echo(json.dumps(p, ensure_ascii=False, indent=2))


def _mods(valores: tuple[str, ...]) -> list[dict]:
    saida = []
    for v in valores:
        mid, _, grad = v.partition(":")
        saida.append({"m_id": mid.strip().upper(), "grad": int(grad) if grad else 1})
    return saida


@poder.command("adicionar")
@click.argument("efeito")
@click.option("-n", "--nome", help="Nome do poder (padrão: nome do efeito).")
@click.option("-g", "--graduacao", type=int, default=1, show_default=True)
@click.option("-m", "--modificador", "mods", multiple=True,
              help="Modificador por id, opcionalmente com graduações: -m EG010 -m EO003:2")
@click.option("-o", "--opcao", "opcoes", multiple=True,
              help="Opção de efeitos de escolha, com texto opcional: -o E020OP01 -o 'OP01:Pedra'")
@click.option("-d", "--descricao", help="Descrição do poder.")
@_comando
def poder_adicionar(efeito, nome, graduacao, mods, opcoes, descricao):
    """Cria um poder a partir de um efeito do catálogo (id ou nome).

    Ex.: poder adicionar Dano -n "Rajada" -g 10 -m EO003"""
    achados = cat.efeitos(_projeto(), efeito)
    exatos = [e for e in achados if e["id"] == efeito.upper() or e["efeito"].lower() == efeito.lower()]
    escolha = exatos or achados
    if len(escolha) != 1:
        raise edicao.EdicaoError(
            f"Efeito '{efeito}' " + ("não encontrado" if not escolha else
                                     "ambíguo: " + ", ".join(f"{e['id']} {e['efeito']}" for e in escolha[:10])))
    e = escolha[0]
    params = {"efeito": e["id"], "nome": nome or e["efeito"], "graduacao": graduacao,
              "modificadores": _mods(mods),
              "opcoes": [{"id": i.strip(), **({"texto": t} if t else {})}
                         for i, _, t in (o.partition(":") for o in opcoes)]}
    if descricao:
        params["descricao"] = descricao
    r = _editar(f"poder + {params['nome']}", lambda f: _motor("poder-novo", ficha=f, **params))
    p = r["poder"]
    aviso = None
    if p.get("class") in ("EfeitoBonus", "EfeitoCrescimento"):
        aviso = "Efeitos de bônus/crescimento precisam ter os alvos configurados no app."
    _saida({"indice": str(len(_sessao.ficha["poderes"]) - 1), "nome": p["nome"], "efeito": p["efeito"],
            "graduacao": p["graduacao"], "custo": p.get("custo"), "idCriacao": p["idCriacao"],
            **({"aviso": aviso} if aviso else {})})


@poder.command("graduacao")
@click.argument("poder")
@click.argument("graduacao", type=int)
@_comando
def poder_graduacao(poder, graduacao):
    """Muda a graduação de um efeito e recalcula o custo (motor do app)."""
    _, p = edicao.achar_poder(_sessao.exige_ficha(), poder)
    if p.get("class") == "PacotesEfeitos":
        raise edicao.EdicaoError("Pacotes não têm graduação; altere um efeito interno (ex.: 0.1)")
    if not any(p is q for q in _sessao.ficha["poderes"]):
        raise edicao.EdicaoError("Por ora só efeitos no nível raiz podem ser regraduados pela CLI")
    r = _editar(f"poder {poder} = {graduacao}",
                lambda f: _motor("poder-graduacao", ficha=f, idCriacao=p["idCriacao"], graduacao=graduacao))
    _saida({"nome": r["poder"]["nome"], "graduacao": r["poder"]["graduacao"], "custo": r["poder"].get("custo")})


@poder.command("remover")
@click.argument("poder")
@_comando
def poder_remover(poder):
    _saida(_editar(f"poder - {poder}", edicao.remover_poder, poder))


@poder.command("renomear")
@click.argument("poder")
@click.argument("nome")
@_comando
def poder_renomear(poder, nome):
    _saida(_editar(f"poder {poder} → {nome}", edicao.renomear_poder, poder, nome))


@poder.command("descrever")
@click.argument("poder")
@click.argument("texto")
@_comando
def poder_descrever(poder, texto):
    _saida(_editar(f"descrição de {poder}", edicao.descrever_poder, poder, texto))


# ── complicações ──────────────────────────────────────────────────
@cli.group()
def complicacao():
    """Complicações (motivações, fraquezas…)."""


@complicacao.command("listar")
@_comando
def complicacao_listar():
    cs = [{"indice": i, **c} for i, c in enumerate(_sessao.exige_ficha().get("complicacoes", []))]
    _saida(cs, lambda d: _tabela(["#", "Título", "Descrição"], [[c["indice"], c.get("titulo", ""), c.get("desc", "")] for c in d]))


@complicacao.command("adicionar")
@click.argument("titulo")
@click.argument("descricao", default="")
@_comando
def complicacao_adicionar(titulo, descricao):
    _saida(_editar(f"complicação + {titulo}", edicao.adicionar_complicacao, titulo, descricao))


@complicacao.command("remover")
@click.argument("indice", type=int)
@_comando
def complicacao_remover(indice):
    _saida(_editar(f"complicação - {indice}", edicao.remover_complicacao, indice))


# ── progressão ────────────────────────────────────────────────────
@cli.group()
def progressao():
    """Diário de sessões: XP (PP) e NP ganhos."""


@progressao.command("listar")
@_comando
def progressao_listar():
    rs = [{"indice": i, **r} for i, r in enumerate(_sessao.exige_ficha().get("progressao") or [])]
    _saida(rs, lambda d: _tabela(["#", "Data", "Título", "PP", "NP", "Ativa"],
                                 [[r["indice"], r["data"], r["titulo"], r["pp"], r["np"], "sim" if r["ativo"] else "não"] for r in d]))


@progressao.command("adicionar")
@click.argument("titulo")
@click.option("--pp", type=int, default=0, help="XP/Pontos de poder ganhos.")
@click.option("--np", type=int, default=0, help="Níveis de poder ganhos.")
@click.option("--data", help="aaaa-mm-dd (padrão: hoje).")
@click.option("-d", "--descricao", default="")
@_comando
def progressao_adicionar(titulo, pp, np, data, descricao):
    _saida(_editar(f"sessão + {titulo}", edicao.adicionar_sessao, titulo, pp, np, data, descricao))


@progressao.command("remover")
@click.argument("sessao")
@_comando
def progressao_remover(sessao):
    _saida(_editar(f"sessão - {sessao}", edicao.remover_sessao, sessao))


@progressao.command("ativar")
@click.argument("sessao")
@click.option("--nao", is_flag=True, help="Desativa a sessão.")
@_comando
def progressao_ativar(sessao, nao):
    _saida(_editar(f"sessão {sessao} ativa={not nao}", edicao.ativar_sessao, sessao, not nao))


# ── ofensiva ──────────────────────────────────────────────────────
@cli.command("ofensiva")
@click.option("--desarmado/--sem-desarmado", default=None, help="Ataque desarmado na Ofensiva.")
@click.option("--arremesso/--sem-arremesso", default=None, help="Arremesso na Ofensiva.")
@_comando
def ofensiva(desarmado, arremesso):
    """Mostra ou altera os ataques básicos do menu Ofensiva."""
    if desarmado is None and arremesso is None:
        _saida(_sessao.exige_ficha().get("ofensiva", {"desarmado": True, "arremesso": True}))
    else:
        _saida(_editar("ofensiva", edicao.definir_ofensiva, desarmado, arremesso))


# ── catálogo ──────────────────────────────────────────────────────
@cli.group()
def catalogo():
    """Consulta os catálogos do app (efeitos, modificadores, vantagens…)."""


@catalogo.command("efeitos")
@click.argument("busca", default="")
@_comando
def catalogo_efeitos(busca):
    es = cat.efeitos(_projeto(), busca)
    _saida(es, lambda d: _tabela(["ID", "Efeito", "Custo", "Ação", "Alcance", "Duração", "Classe"],
                                 [[e["id"], e["efeito"], e["custo_base"], e["acao"], e["alcance"], e["duracao"], e["classe"]] for e in d]))


@catalogo.command("opcoes")
@click.argument("efeito")
@_comando
def catalogo_opcoes(efeito):
    """Opções de um efeito de escolha. Ex.: catalogo opcoes Imunidade"""
    os_ = cat.opcoes(_projeto(), efeito)
    _saida(os_, lambda d: _tabela(["ID", "Opção", "Valor", "Texto"],
                                  [[o["id"], o["desc"], o["valor"], "sim" if o["exige_texto"] else ""] for o in d]))


@catalogo.command("modificadores")
@click.argument("busca", default="")
@click.option("-e", "--efeito", help="Inclui os modificadores próprios deste efeito (id).")
@_comando
def catalogo_modificadores(busca, efeito):
    ms = cat.modificadores(_projeto(), busca, efeito)
    _saida(ms, lambda d: _tabela(["ID", "Modificador", "Custo", "Fixo", "Grupo"],
                                 [[m["m_id"], m["nome"], m.get("custo_base"), "sim" if m.get("fixo") else "", m["grupo"]] for m in d]))


@catalogo.command("vantagens")
@click.argument("busca", default="")
@_comando
def catalogo_vantagens(busca):
    vs = cat.vantagens(_projeto(), busca)
    _saida(vs, lambda d: _tabela(["ID", "Vantagem", "Graduada"],
                                 [[v["id"], v["nome"], "sim" if v.get("graduado") else ""] for v in d]))


@catalogo.command("pericias")
@_comando
def catalogo_pericias():
    ps = cat.pericias(_projeto())
    _saida(ps, lambda d: _tabela(["ID", "Perícia", "Hab", "Só treinada"],
                                 [[p["id"], p["nome"], p["idHab"], "sim" if p.get("treinado") else ""] for p in d]))


# ── exportar / importar ───────────────────────────────────────────
@cli.group()
def exportar():
    """Exporta a ficha (PDF do app, JSON, ZIP)."""


@exportar.command("pdf")
@click.argument("destino", type=click.Path(dir_okay=False))
@click.option("--tema", type=click.Choice(["Padrão", "Claro"]), default="Padrão", show_default=True)
@_comando
def exportar_pdf(destino, tema):
    """Gera o PDF da ficha com o mesmo layout do app."""
    f = _sessao.exige_ficha()
    destino = str(Path(destino).resolve())
    params = {"ficha": f, "destino": destino, "tema": tema}
    if _sessao.imagem:
        import tempfile
        with tempfile.NamedTemporaryFile(suffix=".jpg", delete=False) as t:
            t.write(_sessao.imagem)
        params["imagem"] = t.name
    try:
        r = _motor("pdf", **params)
    finally:
        if "imagem" in params:
            Path(params["imagem"]).unlink(missing_ok=True)
    _saida({"pdf": r["destino"], "bytes": r["bytes"]})


@exportar.command("json")
@click.argument("destino", type=click.Path(dir_okay=False))
@_comando
def exportar_json(destino):
    p = project.salvar(Path(destino).with_suffix(".json"), _sessao.exige_ficha())
    _saida({"json": str(p)})


@exportar.command("zip")
@click.argument("destino", type=click.Path(dir_okay=False))
@_comando
def exportar_zip(destino):
    p = project.salvar(Path(destino).with_suffix(".zip"), _sessao.exige_ficha(), _sessao.imagem)
    _saida({"zip": str(p)})


@cli.group()
def importar():
    """Importa fichas de outros formatos."""


@importar.command("poder-supremo")
@click.argument("arquivo", type=click.Path(exists=True, dir_okay=False))
@click.option("-i", "--indice", type=int, default=0, show_default=True,
              help="Personagem do portfólio (0 = primeiro).")
@click.option("-o", "--saida", type=click.Path(dir_okay=False), help="Grava a ficha convertida.")
@_comando
def importar_poder_supremo(arquivo, indice, saida):
    """Converte um portfólio do Poder Supremo (.json) para ficha da Fábrica."""
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        img = Path(tmp) / "imagem.jpg"
        r = _motor("importar-poder-supremo", arquivo=str(Path(arquivo).resolve()),
                   indice=indice, imagem_destino=str(img))
        imagem = img.read_bytes() if r.get("imagem") else b""
    destino = saida or (_sessao.caminho if _estado["auto_salvar"] else None)
    _sessao.definir(r["ficha"], destino, imagem)
    if destino:
        _sessao.salvar(destino)
    _saida({"importada": True, "arquivo": str(_sessao.caminho) if _sessao.caminho else None,
            "personagens": r["personagens"], "avisos": r["avisos"],
            **project.resumo(_sessao.ficha)})


# ── sessão ────────────────────────────────────────────────────────
@cli.group()
def sessao():
    """Estado da sessão, desfazer e refazer."""


@sessao.command("status")
def sessao_status():
    _saida(_sessao.status())


@sessao.command("desfazer")
@_comando
def sessao_desfazer():
    _saida({"desfeito": _sessao.desfazer()})


@sessao.command("refazer")
@_comando
def sessao_refazer():
    _saida({"refeito": _sessao.refazer()})


@sessao.command("historico")
def sessao_historico():
    _saida(_sessao.historico())


# ── REPL ──────────────────────────────────────────────────────────
_AJUDA_REPL = {
    "ficha nova|abrir|salvar|info|analisar|validar|mostrar": "Ciclo de vida e análise da ficha",
    "personagem nome|np": "Nome e nível de poder",
    "habilidade|defesa|pericia listar|definir": "Valores básicos",
    "vantagem listar|adicionar|remover|graduar": "Vantagens",
    "poder listar|adicionar|graduacao|remover|renomear": "Poderes",
    "complicacao / progressao": "Complicações e diário de sessões",
    "catalogo efeitos|modificadores|vantagens|pericias": "Consulta os catálogos",
    "exportar pdf|json|zip  /  importar poder-supremo": "Arquivos",
    "desfazer / refazer / status": "Sessão",
    "ajuda / sair": "Esta ajuda / sai do REPL",
}


@cli.command(hidden=True)
@click.option("--arquivo", hidden=True)
def repl(arquivo=None):
    """Modo interativo."""
    from cli_anything.fabrica.utils.repl_skin import ReplSkin

    _estado["repl"] = True
    _estado["auto_salvar"] = False
    _estado["json_base"] = _estado["json"]
    skin = ReplSkin("fabrica", version=__version__)
    skin.print_banner()
    if arquivo and Path(arquivo).exists() and _sessao.ficha is None:
        try:
            _sessao.abrir(arquivo)
            skin.success(f"Ficha aberta: {arquivo}")
        except project.FichaError as e:
            skin.error(str(e))
    pt = skin.create_prompt_session()
    atalhos = {"desfazer": ["sessao", "desfazer"], "refazer": ["sessao", "refazer"],
               "status": ["sessao", "status"], "historico": ["sessao", "historico"]}
    while True:
        nome = (_sessao.ficha or {}).get("pesonagem", {}).get("nome") or (
            _sessao.caminho.name if _sessao.caminho else "")
        try:
            linha = skin.get_input(pt, project_name=nome, modified=_sessao.modificada)
        except (EOFError, KeyboardInterrupt):
            linha = "sair"
        if not linha:
            continue
        if linha in ("sair", "exit", "quit"):
            if _sessao.modificada:
                skin.warning("Há alterações não salvas. Use `ficha salvar` ou `sair!`.")
                continue
            break
        if linha == "sair!":
            break
        if linha in ("ajuda", "help", "?"):
            skin.help(_AJUDA_REPL)
            continue
        try:
            args = shlex.split(linha)
        except ValueError as e:
            skin.error(str(e))
            continue
        args = atalhos.get(args[0], [args[0]]) + args[1:] if args[0] in atalhos else args
        try:
            cli.main(args=args, prog_name="", standalone_mode=False)
        except click.exceptions.UsageError as e:
            skin.error(e.format_message())
        except click.exceptions.Abort:
            pass
        except SystemExit:
            pass
        except Exception as e:  # noqa: BLE001 — o REPL não deve cair
            skin.error(f"{type(e).__name__}: {e}")
    skin.print_goodbye()


def main():
    cli(prog_name="cli-anything-fabrica")


if __name__ == "__main__":
    main()
