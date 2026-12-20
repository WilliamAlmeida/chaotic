#!/usr/bin/env python3
"""Troca os ambientes sintetizados por gravações da biblioteca de efeitos do Fish Audio.

As fontes (.mp3, baixadas à mão da biblioteca "Efeitos Sonoros" do Fish Audio) ficam em
prototipo/audio/fontes_fish/ (pasta com .gdignore: o Godot não importa). Este script converte cada uma
para o formato do jogo (WAV 44,1 kHz, 16 bits, mono), fecha o laço com fusão cruzada e iguala o volume
(RMS) ao do som antigo, para os volumes de dados/ajustes/som.tres continuarem valendo.

LICENÇA: plano gratuito do Fish Audio = uso pessoal, não comercial. Antes de vender o jogo, assinar um
plano pago ou trocar estes arquivos.

ATENÇÃO: `gerar_sons.py` sem filtro regrava os amb_*.wav sintetizados por cima destes. Depois de rodá-lo,
rode este script de novo.

COMO RODAR (da raiz do repositório, com numpy, scipy e ffmpeg):
    python prototipo/ferramentas/importar_ambientes.py
"""
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import scipy.io.wavfile as wav
from scipy.signal import butter, sosfilt

RAIZ = Path(__file__).resolve().parent.parent
FONTES = RAIZ / "audio" / "fontes_fish"
SFX = RAIZ / "audio" / "sfx"
TAXA = 44100
CRUZ = 2.5  # segundos de fusão cruzada na emenda do laço

# id do som no jogo: (fonte, RMS alvo, passa-baixa em Hz ou None, início em s)
# RMS alvo = o do som sintetizado antigo (medido em 2026-12-19).
TABELA = {
    "amb_mar": ("ondas4.mp3", 0.0346, None, 0.0),
    "amb_chuva": ("chuva2.mp3", 0.0387, None, 0.0),
    "amb_dia": ("passaro3.mp3", 0.0346, None, 0.0),
    "amb_vento_areia": ("vento5.mp3", 0.0391, None, 0.0),
    "amb_nevoa": ("vento2.mp3", 0.0507, 1800.0, 0.0),
    "amb_lava": ("fogo5.mp3", 0.0288, None, 0.0),
}


def _ffmpeg() -> str:
    return os.environ.get("FFMPEG") or shutil.which("ffmpeg") or "C:/wamp/resources/ffmpeg/bin/ffmpeg.exe"


def _ler(caminho: Path) -> np.ndarray:
    with tempfile.TemporaryDirectory() as tmp:
        saida = Path(tmp) / "x.wav"
        subprocess.run([_ffmpeg(), "-v", "error", "-y", "-i", str(caminho), "-ac", "1", "-ar", str(TAXA), str(saida)],
                       check=True)
        _, x = wav.read(saida)
    return x.astype(np.float64) / 32768.0


def _rms(x: np.ndarray) -> float:
    return float(np.sqrt(np.mean(x * x)))


def fechar_laco(x: np.ndarray, cruz: float) -> np.ndarray:
    """Funde o fim do som sobre o começo (potência constante): o último quadro emenda no primeiro."""
    n = int(cruz * TAXA)
    corpo = x[n:].copy()
    t = np.linspace(0.0, np.pi / 2, n)
    corpo[-n:] = corpo[-n:] * np.cos(t) + x[:n] * np.sin(t)
    return corpo


def converter(id_som: str) -> None:
    fonte, alvo, corte, inicio = TABELA[id_som]
    destino = SFX / f"{id_som}.wav"
    if alvo is None:
        _, antigo = wav.read(destino)
        alvo = _rms(antigo.astype(np.float64) / 32768.0)
    x = _ler(FONTES / fonte)[int(inicio * TAXA):]
    x = sosfilt(butter(2, 40.0, "highpass", fs=TAXA, output="sos"), x)
    if corte:
        x = sosfilt(butter(2, corte, "lowpass", fs=TAXA, output="sos"), x)
    x = fechar_laco(x, CRUZ)
    x *= alvo / max(_rms(x), 1e-9)
    pico = float(np.max(np.abs(x)))
    if pico > 0.97:  # limita o pico sem distorcer: ambiente pode ficar um pouco mais baixo
        x *= 0.97 / pico
    wav.write(destino, TAXA, (x * 32767.0).astype(np.int16))
    print(f"{id_som}: {fonte} -> {len(x) / TAXA:.1f} s, RMS {_rms(x):.4f} (alvo {alvo:.4f}), pico {min(pico, 0.97):.2f}")


if __name__ == "__main__":
    for id_som in TABELA:
        converter(id_som)
