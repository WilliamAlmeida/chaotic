#!/usr/bin/env python3
"""Som da transformação na entrada da luta (plano v1, H6): mistura a gravação mágica do Fish Audio com a camada
digital sintetizada de gerar_sons.py.

A gravação (prototipo/audio/fontes_fish/magia2.mp3, "ativação mágica, cintilante e brilhante") tem uma subida
cintilante de ~2 s e um estouro com cauda grave: o estouro é alinhado ao clarão da sequência (1,08 s na completa,
0,04 s na rápida) e a subida acompanha a varredura. Por cima entra o sintetizado (bipes, dados correndo, pixels,
cascata descendo e o baque de "pronto"), que dá a cara digital que a gravação não tem.

LICENÇA: plano gratuito do Fish Audio = uso pessoal, não comercial. Antes de vender o jogo, assinar um plano pago
ou trocar a fonte (sem ela este script grava só o sintetizado).

ATENÇÃO: `gerar_sons.py` sem filtro regrava luta_transformacao*.wav só com o sintetizado. Depois de rodá-lo, rode
este script de novo. Os volumes de dados/ajustes/som.tres não mudam (o RMS segue a categoria "luta").

COMO RODAR (da raiz do repositório, com numpy, scipy e ffmpeg):
    python prototipo/ferramentas/misturar_transformacao.py
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import scipy.io.wavfile as wav

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gerar_sons as g  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
FONTE = RAIZ / "audio" / "fontes_fish" / "magia2.mp3"
SR = g.SR

# id: (instante do clarão no som (s), quanto da subida antes do estouro (s), quanto depois (s),
#      ganho da gravação, ganho do sintetizado)
TABELA = {
    "luta_transformacao": (1.08, 1.0, 1.5, 1.0, 0.6),
    "luta_transformacao_rapida": (0.04, 0.04, 0.75, 1.0, 0.7),
}


def _ffmpeg() -> str:
    return os.environ.get("FFMPEG") or shutil.which("ffmpeg") or "C:/wamp/resources/ffmpeg/bin/ffmpeg.exe"


def ler_fonte() -> np.ndarray:
    with tempfile.TemporaryDirectory() as tmp:
        saida = Path(tmp) / "x.wav"
        subprocess.run([_ffmpeg(), "-v", "error", "-y", "-i", str(FONTE), "-ac", "1", "-ar", str(SR), str(saida)],
                       check=True)
        _, x = wav.read(saida)
    return x.astype(np.float64) / 32768.0


def achar_estouro(x: np.ndarray) -> float:
    """Instante (s) do estouro: a maior subida do envelope (janelas de 10 ms) entre 1,5 e 3 s."""
    j = int(0.01 * SR)
    env = np.sqrt(np.convolve(x * x, np.ones(j) / j, mode="same"))[::j]
    d = np.diff(env)
    a, b = int(1.5 / 0.01), int(3.0 / 0.01)
    return (a + int(np.argmax(d[a:b]))) * 0.01


def trecho(x: np.ndarray, estouro: float, antes: float, depois: float) -> np.ndarray:
    a = max(0, int((estouro - antes) * SR))
    b = min(len(x), int((estouro + depois) * SR))
    y = x[a:b].copy()
    # Entra em rampa (a subida já cresce sozinha) e sai em queda suave.
    ent = min(len(y), int(0.15 * SR))
    y[:ent] *= np.linspace(0.0, 1.0, ent) ** 2
    sai = min(len(y), int(0.6 * SR))
    y[-sai:] *= np.cos(np.linspace(0.0, np.pi / 2, sai)) ** 2
    return y


def misturar(id_: str, fonte: np.ndarray | None) -> np.ndarray:
    cat = g.montar_catalogo()[id_]
    sint = cat["fn"](g.rng_de(id_))
    clarao, antes, depois, g_rec, g_sint = TABELA[id_]
    if fonte is None:
        return aparar(g.finalizar_sfx(sint, "luta"))
    estouro = achar_estouro(fonte)
    rec = trecho(fonte, estouro, antes, depois)
    # O começo do trecho cai em (clarão - antes); o estouro, no clarão.
    n = max(len(sint), int((clarao - antes) * SR) + len(rec))
    rec = g.pos_(rec, max(0.0, clarao - antes), n)
    # Iguala os dois pelo RMS onde soam antes de somar (a gravação vem muito mais alta).
    rec = g.norma_rms(rec)
    sint = g.norma_rms(g.pad_to(sint, n))
    return aparar(g.finalizar_sfx(rec * g_rec + sint * g_sint, "luta"))


def aparar(y: np.ndarray, limiar_db: float = -66.0) -> np.ndarray:
    """Corta o silêncio do fim (abaixo de `limiar_db`), com 50 ms de folga e rampa de 20 ms."""
    acima = np.nonzero(np.abs(y) > 10 ** (limiar_db / 20))[0]
    if acima.size == 0:
        return y
    fim = min(len(y), int(acima[-1]) + int(0.05 * SR))
    y = y[:fim].copy()
    r = min(len(y), int(0.02 * SR))
    y[-r:] *= np.linspace(1.0, 0.0, r)
    return y


def main() -> None:
    fonte = ler_fonte() if FONTE.exists() else None
    if fonte is None:
        print(f"fonte {FONTE} não encontrada: gravando só o sintetizado")
    else:
        print(f"estouro da gravação em {achar_estouro(fonte):.2f} s")
    for id_ in TABELA:
        y = misturar(id_, fonte)
        g.gravar_wav(id_, y)
        print(f"{id_}.wav: {len(y) / SR:.2f} s")


if __name__ == "__main__":
    main()
