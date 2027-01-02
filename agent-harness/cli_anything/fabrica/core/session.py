"""Sessão de edição: ficha aberta, caminho, imagem, desfazer/refazer."""

from __future__ import annotations

import copy
from pathlib import Path

from cli_anything.fabrica.core import project

LIMITE_HISTORICO = 100


class SessaoError(RuntimeError):
    pass


class Sessao:
    def __init__(self) -> None:
        self.ficha: dict | None = None
        self.imagem: bytes = b""
        self.caminho: Path | None = None
        self.modificada = False
        self._desfazer: list[tuple[str, dict]] = []
        self._refazer: list[tuple[str, dict]] = []

    # ── ciclo de vida ──────────────────────────────────────────────
    def abrir(self, caminho: str | Path) -> dict:
        self.ficha, self.imagem = project.carregar(caminho)
        self.caminho = Path(caminho)
        self._limpa_historico()
        return self.ficha

    def definir(self, ficha: dict, caminho: str | Path | None = None,
                imagem: bytes = b"") -> None:
        project.validar_estrutura(ficha)
        self.ficha = ficha
        self.imagem = imagem
        self.caminho = Path(caminho) if caminho else None
        self._limpa_historico()
        self.modificada = True

    def salvar(self, caminho: str | Path | None = None) -> Path:
        self.exige_ficha()
        destino = caminho or self.caminho
        if destino is None:
            raise SessaoError("Informe o arquivo de destino (ainda não foi salva)")
        self.caminho = project.salvar(destino, self.ficha, self.imagem)
        self.modificada = False
        return self.caminho

    def fechar(self) -> None:
        self.__init__()

    def _limpa_historico(self) -> None:
        self._desfazer.clear()
        self._refazer.clear()
        self.modificada = False

    # ── edição ─────────────────────────────────────────────────────
    def exige_ficha(self) -> dict:
        if self.ficha is None:
            raise SessaoError("Nenhuma ficha aberta (use `ficha nova` ou `ficha abrir`)")
        return self.ficha

    def aplicar(self, descricao: str, funcao, *args, **kwargs):
        """Executa `funcao(ficha, ...)` guardando o estado anterior.
        Se a função devolver um dict com 'ficha', ela substitui a atual."""
        ficha = self.exige_ficha()
        antes = copy.deepcopy(ficha)
        resultado = funcao(ficha, *args, **kwargs)
        if isinstance(resultado, dict) and isinstance(resultado.get("ficha"), dict):
            project.validar_estrutura(resultado["ficha"])
            self.ficha = resultado["ficha"]
        self._desfazer.append((descricao, antes))
        del self._desfazer[:-LIMITE_HISTORICO]
        self._refazer.clear()
        self.modificada = True
        return resultado

    def desfazer(self) -> str:
        if not self._desfazer:
            raise SessaoError("Nada para desfazer")
        descricao, estado = self._desfazer.pop()
        self._refazer.append((descricao, copy.deepcopy(self.ficha)))
        self.ficha = estado
        self.modificada = True
        return descricao

    def refazer(self) -> str:
        if not self._refazer:
            raise SessaoError("Nada para refazer")
        descricao, estado = self._refazer.pop()
        self._desfazer.append((descricao, copy.deepcopy(self.ficha)))
        self.ficha = estado
        self.modificada = True
        return descricao

    def historico(self) -> dict:
        return {
            "desfazer": [d for d, _ in self._desfazer],
            "refazer": [d for d, _ in reversed(self._refazer)],
        }

    def status(self) -> dict:
        return {
            "aberta": self.ficha is not None,
            "arquivo": str(self.caminho) if self.caminho else None,
            "modificada": self.modificada,
            "nome": self.ficha["pesonagem"].get("nome") if self.ficha else None,
            "desfazer": len(self._desfazer),
            "refazer": len(self._refazer),
        }
