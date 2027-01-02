"""Ponte para o motor de regras real do Fábrica do Multiverso.

Os cálculos (pontos, limites de NP, validação, criação de poderes/vantagens,
PDF, importação do Poder Supremo) rodam no próprio código Dart do aplicativo,
via `flutter test`, usando o runner em `cli_anything/fabrica/dart/`.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

RUNNER_ORIGEM = Path(__file__).resolve().parent.parent / "dart" / "motor_cli_test.dart"
RUNNER_DESTINO = Path(".dart_tool") / "cli_anything_fabrica" / "motor_cli_test.dart"


class BackendError(RuntimeError):
    """Falha ao executar o motor do aplicativo."""


def _eh_projeto(pasta: Path) -> bool:
    pubspec = pasta / "pubspec.yaml"
    if not pubspec.is_file():
        return False
    try:
        return "name: fabrica_do_multiverso" in pubspec.read_text(encoding="utf-8")
    except OSError:
        return False


def localizar_projeto(explicito: str | None = None) -> Path:
    """Pasta do projeto Flutter: --projeto, $FABRICA_PROJETO, cwd ou acima, ou
    a pasta que contém o agent-harness."""
    candidatos: list[Path] = []
    for valor in (explicito, os.environ.get("FABRICA_PROJETO")):
        if valor:
            candidatos.append(Path(valor).expanduser().resolve())
    cwd = Path.cwd().resolve()
    candidatos.extend([cwd, *cwd.parents])
    candidatos.extend(Path(__file__).resolve().parents)
    for c in candidatos:
        if _eh_projeto(c):
            return c
    raise BackendError(
        "Projeto fabrica_do_multiverso não encontrado. Use --projeto <pasta> "
        "ou defina FABRICA_PROJETO."
    )


def localizar_flutter() -> str:
    flutter = os.environ.get("FABRICA_FLUTTER") or shutil.which("flutter")
    if not flutter:
        raise BackendError(
            "Flutter SDK não encontrado no PATH. Instale o Flutter "
            "(https://docs.flutter.dev/get-started/install) ou defina FABRICA_FLUTTER."
        )
    return flutter


def _instala_runner(projeto: Path) -> Path:
    destino = projeto / RUNNER_DESTINO
    destino.parent.mkdir(parents=True, exist_ok=True)
    conteudo = RUNNER_ORIGEM.read_bytes()
    if not destino.is_file() or destino.read_bytes() != conteudo:
        destino.write_bytes(conteudo)
    return destino


def executar(op: str, projeto: str | None = None, timeout: int = 600, **params) -> dict:
    """Executa uma operação do motor e devolve o dicionário de resposta."""
    raiz = localizar_projeto(projeto)
    flutter = localizar_flutter()
    runner = _instala_runner(raiz)

    with tempfile.TemporaryDirectory(prefix="fabrica_cli_") as tmp:
        req_path = Path(tmp) / "req.json"
        saida = Path(tmp) / "resp.json"
        req = {"op": op, "saida": str(saida), **params}
        req_path.write_text(json.dumps(req, ensure_ascii=False), encoding="utf-8")

        env = {**os.environ, "FABRICA_CLI_REQ": str(req_path)}
        cmd = [flutter, "test", "--no-pub", str(runner.relative_to(raiz))]
        if not (raiz / ".dart_tool" / "package_config.json").is_file():
            cmd.remove("--no-pub")
        try:
            proc = subprocess.run(
                cmd, cwd=raiz, env=env, capture_output=True, text=True, timeout=timeout
            )
        except subprocess.TimeoutExpired as e:
            raise BackendError(f"Motor excedeu {timeout}s na operação '{op}'") from e

        if not saida.is_file():
            log = (proc.stdout + proc.stderr)[-3000:]
            raise BackendError(f"Motor não respondeu à operação '{op}'.\n{log}")
        resposta = json.loads(saida.read_text(encoding="utf-8"))

    if not resposta.get("ok"):
        erro = str(resposta.get("erro", "erro desconhecido no motor"))
        raise BackendError(erro.removeprefix("Bad state: "))
    resposta.pop("ok", None)
    return resposta
