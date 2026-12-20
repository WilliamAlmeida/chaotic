#!/usr/bin/env python3
"""Gerador dos sons e músicas provisórios de Ecos de Aetheris.

Tudo é sintetizado por código (numpy + scipy), sem pacote de áudio de terceiros, como os modelos 3D
provisórios do projeto: trocar um som depois é só substituir o arquivo em prototipo/audio/.

COMO RODAR (a partir da raiz do repositório, com Python 3, numpy, scipy e ffmpeg):
    python prototipo/ferramentas/gerar_sons.py                  # efeitos + músicas
    python prototipo/ferramentas/gerar_sons.py --so-sfx         # só os efeitos (rápido)
    python prototipo/ferramentas/gerar_sons.py --so-musica      # só as músicas
    python prototipo/ferramentas/gerar_sons.py --tabela         # regrava dados/ajustes/som.tres (volumes padrão!)
    python prototipo/ferramentas/gerar_sons.py --conferir --relatorio production/qa/som-2026-11-22.md
Depois de gerar áudio novo, rode o Godot com --import para criar/atualizar os .import.

O QUE REGRAVA: prototipo/audio/sfx/*.wav (44,1 kHz, 16 bits, mono) e prototipo/audio/musica/*.ogg (estéreo).
Só regrava dados/ajustes/som.tres com --tabela (ele guarda os volumes ajustados à mão; não use sem querer).
Determinístico: sementes fixas (SEMENTE + nome do som); rodar de novo gera os mesmos arquivos.
--conferir mede pico, RMS, duração, silêncio inicial e a emenda do laço de cada arquivo (não regrava nada).
O ffmpeg é procurado no PATH ou em C:/wamp/resources/ffmpeg/bin (variável FFMPEG sobrescreve).
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
SEMENTE = 20261122
PROTOTIPO = Path(__file__).resolve().parent.parent
RAIZ = PROTOTIPO.parent
PASTA_SFX = PROTOTIPO / "audio" / "sfx"
PASTA_MUSICA = PROTOTIPO / "audio" / "musica"
PICO_ALVO_DB = -1.5  # margem sobre o teto de -1 dBFS (quantização e ogg)

# RMS alvo (dBFS, medido onde o som está ativo) por categoria: volume percebido parecido dentro dela.
RMS_CATEGORIA = {
    "interface": -19.0, "passos": -24.0, "exploracao": -18.0, "luta": -15.0, "skill": -15.0, "ambiente": -25.0,
}


def achar_ffmpeg() -> str:
    for c in (os.environ.get("FFMPEG"), shutil.which("ffmpeg"), "C:/wamp/resources/ffmpeg/bin/ffmpeg.exe",
              "/c/wamp/resources/ffmpeg/bin/ffmpeg"):
        if c and (shutil.which(c) or Path(c).exists()):
            return c
    sys.exit("ffmpeg não encontrado (defina FFMPEG).")


# ---------------------------------------------------------------------------------------------------------------
# Ferramentas de DSP
# ---------------------------------------------------------------------------------------------------------------

def N(d: float) -> int:
    return max(1, int(round(d * SR)))


def T(n: int) -> np.ndarray:
    return np.arange(n) / SR


def rng_de(nome: str) -> np.random.Generator:
    return np.random.default_rng((zlib.crc32(nome.encode()) ^ SEMENTE) & 0xFFFFFFFF)


def db(x: float) -> float:
    return 10.0 ** (x / 20.0)


def _sos(tipo: str, f, ordem: int):
    f = np.clip(np.atleast_1d(np.asarray(f, float)), 20.0, SR * 0.45)
    wn = f / (SR / 2)
    return signal.butter(ordem, float(wn[0]) if wn.size == 1 else wn, btype=tipo, output="sos")


def lp(x, f, ordem=4):
    return signal.sosfilt(_sos("low", f, ordem), x, axis=-1)


def hp(x, f, ordem=4):
    return signal.sosfilt(_sos("high", f, ordem), x, axis=-1)


def bp(x, lo, hi, ordem=2):
    return signal.sosfilt(_sos("band", [lo, hi], ordem), x, axis=-1)


def varredura(x, tipo: str, f0: float, f1: float, largura: float = 0.5, bloco: int = 441):
    """Filtro cuja frequência vai de f0 a f1 (exponencial) ao longo do sinal. tipo: 'low', 'high' ou 'band'."""
    n = len(x)
    saida = np.zeros(n)
    nb = (n + bloco - 1) // bloco
    zi = None
    for i in range(nb):
        a, b = i * bloco, min(n, (i + 1) * bloco)
        fc = f0 * (f1 / f0) ** (i / max(1, nb - 1))
        if tipo == "band":
            s = _sos("band", [fc / (1 + largura), fc * (1 + largura)], 2)
        else:
            s = _sos(tipo, fc, 2)
        if zi is None:
            zi = np.zeros((s.shape[0], 2))
        saida[a:b], zi = signal.sosfilt(s, x[a:b], zi=zi)
    return saida


def exp_curva(a: float, b: float, n: int) -> np.ndarray:
    return a * (b / a) ** np.linspace(0.0, 1.0, n)


def osc(freq: np.ndarray) -> np.ndarray:
    return np.sin(2 * np.pi * np.cumsum(freq) / SR)


def serra(freq: np.ndarray) -> np.ndarray:
    return 2.0 * ((np.cumsum(freq) / SR) % 1.0) - 1.0


def triangulo(freq: np.ndarray) -> np.ndarray:
    return 2.0 * np.abs(serra(freq)) - 1.0


def env_perc(n: int, ataque: float, tau: float) -> np.ndarray:
    t = T(n)
    return np.exp(-t / tau) * np.minimum(1.0, t / max(ataque, 1e-4))


def env_adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    na, nd, nr = N(a), N(d), N(r)
    sus = max(0, n - na - nd - nr)
    e = np.concatenate([np.linspace(0, 1, na, endpoint=False), np.linspace(1, s, nd, endpoint=False),
                        np.full(sus, s), np.linspace(s, 0, nr)])
    if len(e) < n:
        e = np.concatenate([e, np.zeros(n - len(e))])
    return e[:n]


def contorno(n: int, pos: float, tau: float, subida: float = None) -> np.ndarray:
    """Sobe até pos (fração de n) em seno quadrado e decai exponencialmente com tau (s)."""
    t = T(n)
    tp = max(pos * n / SR, 0.002)
    sub = np.sin(np.minimum(t / tp, 1.0) * np.pi / 2) ** 2
    dec = np.where(t > tp, np.exp(-(t - tp) / tau), 1.0)
    return sub * dec


def lfo(n: int, f: float, fase: float = 0.0) -> np.ndarray:
    return np.sin(2 * np.pi * f * T(n) + fase)


def ruido(n: int, rng) -> np.ndarray:
    return rng.standard_normal(n)


def sat(x, drive: float):
    return np.tanh(drive * x) / np.tanh(drive)


def norma_rms(x, alvo=1.0):
    r = float(np.sqrt(np.mean(np.square(x))))
    return x * (alvo / r) if r > 1e-9 else x


def pad_to(x, n):
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def somar(*partes, n: int = None):
    n = n or max(len(p) for p in partes)
    s = np.zeros(n)
    for p in partes:
        s[:len(p)] += p[:n]
    return s


def pos_(x, atraso: float, n: int):
    """Posiciona x depois de `atraso` segundos num vetor de n amostras."""
    o = np.zeros(n)
    a = N(atraso) if atraso > 0 else 0
    if a < n:
        seg = x[:n - a]
        o[a:a + len(seg)] = seg
    return o


def resposta_impulso(dur: float, rt60: float, rng, amortecimento: float = 6000.0, pre: float = 0.0):
    n = N(dur)
    t = T(n)
    h = rng.standard_normal(n) * np.exp(-6.9 * t / rt60)
    h = lp(h, amortecimento, 2)
    h[: N(0.003)] *= np.linspace(0, 1, N(0.003))
    if pre > 0:
        h = np.concatenate([np.zeros(N(pre)), h])
    return h / np.sqrt(np.sum(h ** 2))


def reverb(x, rng, molhado=0.3, rt60=1.0, amortecimento=5000.0, pre=0.005, cauda=None):
    """Mono. Reverberação por convolução com ruído decaindo (a cauda estende o sinal)."""
    cauda = cauda if cauda is not None else min(rt60 * 1.1, 3.0)
    h = resposta_impulso(cauda, rt60, rng, amortecimento, pre)
    n = len(x) + N(cauda)
    y = signal.fftconvolve(x, h)[:n]
    return pad_to(x, n) + molhado * y * np.sqrt(len(x) / max(1, len(x)))


def eco(x, atraso: float, realim: float, vezes: int, filtro=4000.0):
    n = len(x) + N(atraso) * vezes
    y = pad_to(x, n)
    atual = x
    for i in range(1, vezes + 1):
        atual = lp(atual, filtro, 1) * realim
        y[N(atraso) * i: N(atraso) * i + len(atual)] += atual[: n - N(atraso) * i]
    return y


def bordas(x, ini=0.002, fim=0.012):
    x = x.copy()
    a, b = min(N(ini), len(x) // 2), min(N(fim), len(x) // 2)
    if a > 1:
        x[:a] *= np.linspace(0, 1, a)
    if b > 1:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def laco(x, cruz: float):
    """Faz o sinal (com `cruz` s a mais no fim) virar um laço sem emenda: a cauda é misturada ao começo."""
    c = N(cruz)
    base = x[:-c].copy()
    cauda = x[-c:]
    fi = np.sin(np.linspace(0, np.pi / 2, c)) ** 1
    fo = np.cos(np.linspace(0, np.pi / 2, c)) ** 1
    base[:c] = base[:c] * fi + cauda * fo
    return base


# Sintetizadores básicos ---------------------------------------------------------------------------------------

def sino_fm(f: float, dur: float, razao: float = 3.5, indice: float = 3.0, tau: float = None):
    n = N(dur)
    tau = tau or dur / 4.0
    t = T(n)
    mod = indice * np.exp(-t / (tau * 0.6)) * np.sin(2 * np.pi * f * razao * t)
    y = np.sin(2 * np.pi * f * t + mod) * np.exp(-t / tau)
    y *= np.minimum(1.0, t / 0.002)
    return y


def pancada(f0: float, f1: float, dur: float, tau: float, forca: float = 1.0):
    n = N(dur)
    y = osc(exp_curva(f0, f1, n)) * env_perc(n, 0.001, tau)
    return sat(y * forca, 1.5)


def estalo(dur: float, rng, f_baixa=2000.0, tau=0.004):
    n = N(dur)
    return hp(ruido(n, rng), f_baixa, 2) * np.exp(-T(n) / tau)


def crepitar(dur: float, rng, dens: float, f_lo=1500.0, f_hi=6000.0, tau=0.006):
    n = N(dur)
    pulsos = np.zeros(n)
    k = max(1, int(dens * dur))
    pos = rng.integers(0, n, k)
    pulsos[pos] = rng.uniform(0.2, 1.0, k) * rng.choice([-1, 1], k)
    ker = np.exp(-T(N(0.03)) / tau)
    y = signal.fftconvolve(pulsos, ker)[:n]
    return bp(y, f_lo, f_hi, 2)


def bolhas(dur: float, rng, dens: float, f_lo=300.0, f_hi=1000.0):
    n = N(dur)
    y = np.zeros(n)
    for _ in range(max(1, int(dens * dur))):
        f = rng.uniform(f_lo, f_hi)
        d = rng.uniform(0.03, 0.07)
        m = N(d)
        b = osc(exp_curva(f, f * rng.uniform(1.8, 2.6), m)) * np.exp(-T(m) / (d * 0.35))
        a = rng.integers(0, max(1, n - m))
        y[a:a + m] += b * rng.uniform(0.3, 1.0)
    return y


def zap(dur: float, rng, f0=6000.0, f1=350.0):
    n = N(dur)
    t = T(n)
    f = exp_curva(f0, f1, n)
    ruidoso = lp(ruido(n, rng), 3000, 1) * 40.0
    y = np.sin(2 * np.pi * np.cumsum(f + ruidoso) / SR) * np.exp(-t / (dur * 0.35))
    y += 0.5 * hp(ruido(n, rng), 3500, 2) * np.exp(-t / (dur * 0.25))
    return y


# ---------------------------------------------------------------------------------------------------------------
# Acabamento
# ---------------------------------------------------------------------------------------------------------------

def finalizar_sfx(x, categoria: str, laco_=False):
    x = np.nan_to_num(x)
    if not laco_:  # laço: nada de filtro nem rampa nas pontas, senão a emenda aparece
        x = hp(x, 22, 2)
        x = bordas(x, 0.0015, 0.012)
    pico = float(np.max(np.abs(x))) or 1e-9
    ativo = x[np.abs(x) > 0.1 * pico]
    rms = float(np.sqrt(np.mean(ativo ** 2))) or 1e-9
    g = db(RMS_CATEGORIA[categoria]) / rms
    y = x * g
    teto = db(PICO_ALVO_DB)
    if float(np.max(np.abs(y))) > teto:
        y = teto * np.tanh(y / teto)  # limitador suave: nunca passa do teto
    return y.astype(np.float64)


def gravar_wav(nome: str, x):
    PASTA_SFX.mkdir(parents=True, exist_ok=True)
    wavfile.write(PASTA_SFX / f"{nome}.wav", SR, np.round(np.clip(x, -1, 1) * 32767).astype(np.int16))


# ---------------------------------------------------------------------------------------------------------------
# Efeitos: interface
# ---------------------------------------------------------------------------------------------------------------

def s_ui_foco(rng):
    n = N(0.07)
    y = osc(np.full(n, 1480.0)) * env_perc(n, 0.001, 0.014) + 0.4 * osc(np.full(n, 2960.0)) * env_perc(n, 0.001, 0.008)
    return reverb(y * 0.8, rng, 0.15, 0.25)


def s_ui_clique(rng):
    n = N(0.14)
    corpo = osc(exp_curva(900, 520, n)) * env_perc(n, 0.001, 0.03)
    tic = estalo(0.02, rng, 2500, 0.003)
    y = somar(corpo * 0.8, pad_to(tic, n) * 0.6, 0.35 * osc(np.full(n, 1800.0)) * env_perc(n, 0.001, 0.02))
    return reverb(y, rng, 0.12, 0.2)


def s_ui_voltar(rng):
    n = N(0.2)
    a = osc(exp_curva(700, 480, N(0.1))) * env_perc(N(0.1), 0.001, 0.035)
    b = osc(exp_curva(520, 330, N(0.12))) * env_perc(N(0.12), 0.001, 0.04)
    y = somar(a, pos_(b, 0.07, n))
    return reverb(y, rng, 0.15, 0.25)


def s_ui_erro(rng):
    d = 0.1
    n = N(d)
    def pulso():
        y = lp(serra(np.full(n, 110.0)) + 0.6 * serra(np.full(n, 113.5)), 650, 2)
        return sat(y, 2.0) * env_adsr(n, 0.004, 0.03, 0.6, 0.04)
    y = somar(pulso(), pos_(pulso(), 0.13, N(0.26)), n=N(0.26))
    return y


def s_ui_abrir(rng):
    n = N(0.5)
    sopro = varredura(ruido(n, rng), "band", 500, 3500, 0.7) * contorno(n, 0.5, 0.1)
    acorde = somar(sino_fm(523.25, 0.5, 2.0, 1.2, 0.18), pos_(sino_fm(659.25, 0.45, 2.0, 1.0, 0.15), 0.05, n),
                   pos_(sino_fm(783.99, 0.4, 2.0, 1.0, 0.14), 0.1, n), n=n)
    return reverb(somar(sopro * 0.25, acorde * 0.5, n=n), rng, 0.3, 0.6)


def s_ui_fechar(rng):
    n = N(0.4)
    sopro = varredura(ruido(n, rng), "band", 3000, 400, 0.7) * contorno(n, 0.2, 0.1)
    acorde = somar(sino_fm(783.99, 0.4, 2.0, 1.0, 0.12), pos_(sino_fm(587.33, 0.35, 2.0, 1.0, 0.12), 0.06, n),
                   pos_(sino_fm(440.0, 0.3, 2.0, 1.0, 0.12), 0.12, n), n=n)
    return reverb(somar(sopro * 0.2, acorde * 0.45, n=n), rng, 0.25, 0.5)


def s_ui_deck_entra(rng):
    n = N(0.3)
    desliza = varredura(ruido(n, rng), "band", 900, 3200, 0.6) * contorno(n, 0.4, 0.05)
    tic = pos_(estalo(0.03, rng, 1800, 0.006), 0.17, n) * 0.8
    nota = pos_(sino_fm(880, 0.2, 2.0, 1.0, 0.07), 0.17, n)
    return reverb(somar(desliza * 0.35, tic, nota * 0.55, n=n), rng, 0.15, 0.3)


def s_ui_deck_sai(rng):
    n = N(0.3)
    desliza = varredura(ruido(n, rng), "band", 3000, 700, 0.6) * contorno(n, 0.15, 0.07)
    tic = estalo(0.03, rng, 1500, 0.006) * 0.7
    nota = pos_(sino_fm(587, 0.18, 2.0, 0.8, 0.06), 0.02, n)
    return reverb(somar(desliza * 0.3, pad_to(tic, n), nota * 0.4, n=n), rng, 0.12, 0.25)


def s_ui_lutar(rng):
    n = N(1.4)
    riser = varredura(ruido(n, rng), "band", 200, 5000, 0.8) * contorno(n, 0.55, 0.12)
    boom = pos_(pancada(110, 38, 0.8, 0.28, 1.3), 0.5, n)
    metal = pos_(somar(sino_fm(220, 1.0, 2.76, 4.0, 0.35), sino_fm(330, 0.9, 3.1, 3.0, 0.3), n=N(1.0)), 0.5, n)
    estoura = pos_(estalo(0.1, rng, 1200, 0.03), 0.5, n)
    y = somar(riser * 0.5, boom * 0.9, metal * 0.35, estoura * 0.4, n=n)
    return reverb(y, rng, 0.35, 1.0)


def s_ui_carta_nova(rng):
    notas = [659.25, 783.99, 987.77, 1318.5]
    n = N(1.5)
    y = np.zeros(n)
    for i, f in enumerate(notas):
        y += pos_(sino_fm(f, 1.0, 3.0, 2.0, 0.28), 0.09 * i, n) * (0.8 - 0.1 * i)
    brilho = varredura(ruido(n, rng), "high", 3000, 9000, 0.5) * contorno(n, 0.1, 0.12) * 0.08
    return reverb(somar(y, brilho, n=n), rng, 0.4, 1.0)


# ---------------------------------------------------------------------------------------------------------------
# Efeitos: exploração
# ---------------------------------------------------------------------------------------------------------------

def passo(superficie: str, variacao: int):
    rng = rng_de(f"passo_{superficie}_{variacao}")
    j = rng.uniform(0.85, 1.2)
    if superficie == "grama":
        n = N(0.16)
        y = varredura(ruido(n, rng), "band", 900 * j, 2600 * j, 0.9) * contorno(n, 0.18, 0.04)
        y += 0.5 * crepitar(0.16, rng, 70, 3000, 8000, 0.003)[:n]
        y += 0.5 * pancada(110 * j, 70, 0.12, 0.03)[:n] if False else 0
        y = somar(y, 0.35 * pad_to(pancada(130 * j, 75, 0.12, 0.03), n), n=n)
    elif superficie == "pedra":
        n = N(0.2)
        corpo = pad_to(pancada(170 * j, 80, 0.12, 0.035, 1.2), n)
        tap = pad_to(bp(ruido(N(0.03), rng), 1800, 5500) * np.exp(-T(N(0.03)) / 0.005), n)
        y = reverb(somar(corpo, tap * 1.5, n=n), rng, 0.25, 0.35)
    elif superficie == "areia":
        n = N(0.24)
        y = varredura(ruido(n, rng), "band", 1400 * j, 4200 * j, 0.9) * contorno(n, 0.3, 0.07)
        y = somar(y, 0.3 * pad_to(pancada(100 * j, 60, 0.15, 0.04), n), n=n)
    else:  # agua rasa
        n = N(0.34)
        splash = varredura(ruido(n, rng), "band", 700, 3600, 0.8) * contorno(n, 0.08, 0.09)
        gotas = bolhas(0.34, rng, 22, 500, 1500)
        y = somar(splash * 0.8, gotas * 0.55, 0.3 * pad_to(pancada(150, 80, 0.1, 0.03), n), n=n)
    return y


def s_pulo(rng):
    n = N(0.24)
    ar = varredura(ruido(n, rng), "band", 350, 1500, 0.7) * contorno(n, 0.4, 0.07)
    hup = pad_to(osc(exp_curva(220, 380, N(0.12))) * env_perc(N(0.12), 0.004, 0.05), n)
    return somar(ar * 0.6, hup * 0.35, n=n)


def s_aterrissagem(rng):
    n = N(0.32)
    thud = pad_to(pancada(130, 55, 0.25, 0.07, 1.3), n)
    poeira = varredura(ruido(n, rng), "band", 2200, 500, 0.9) * contorno(n, 0.04, 0.08)
    return somar(thud, poeira * 0.5, n=n)


def s_pedra_arremesso(rng):
    n = N(0.3)
    y = varredura(ruido(n, rng), "band", 600, 3200, 0.5) * contorno(n, 0.35, 0.06)
    y2 = pad_to(osc(exp_curva(180, 90, N(0.1))) * env_perc(N(0.1), 0.002, 0.04), n)
    return somar(y * 0.7, y2 * 0.3, n=n)


def s_pedra_impacto(rng):
    n = N(0.5)
    t1 = pad_to(osc(np.full(N(0.15), 320.0)) * env_perc(N(0.15), 0.001, 0.025), n)
    t2 = pos_(osc(np.full(N(0.15), 210.0)) * env_perc(N(0.15), 0.001, 0.03), 0.07, n)
    t3 = pos_(osc(np.full(N(0.15), 270.0)) * env_perc(N(0.15), 0.001, 0.02), 0.13, n) * 0.6
    seixos = crepitar(0.45, rng, 35, 700, 3500, 0.01) * np.exp(-T(N(0.45)) / 0.12)
    clique = pad_to(estalo(0.02, rng, 2500, 0.003), n)
    y = somar(t1, t2, t3, pad_to(seixos, n) * 0.4, clique * 0.7, n=n)
    return reverb(y, rng, 0.2, 0.4)


def s_scan_marcando(rng):
    d = 1.2
    n = N(d)
    t = T(n)
    vib = 1.0 + 0.004 * np.sin(2 * np.pi * 5 * t)
    base = np.sin(2 * np.pi * 440 * t + 0.35 * np.sin(2 * np.pi * 5 * t)) * 0.5 + 0.35 * np.sin(2 * np.pi * 660 * t)         + 0.18 * np.sin(2 * np.pi * 1320 * t)
    trem = 0.6 + 0.4 * np.sin(2 * np.pi * 10 * t) ** 2
    pulso = (np.sin(2 * np.pi * 5 * t) > 0.6) * 0.0
    bip = np.zeros(n)
    for k in range(6):
        i = N(k * 0.2)
        m = N(0.04)
        bip[i:i + m] += osc(np.full(m, 1760.0)) * env_perc(m, 0.001, 0.012) * 0.35
    ar = lp(ruido(n, rng), 3000, 2)
    ar = ar - np.roll(ar, 0)
    y = base * trem + bip
    return y


def s_scan_concluido(rng):
    notas = [523.25, 659.25, 783.99, 1046.5]
    n = N(1.2)
    y = np.zeros(n)
    for i, f in enumerate(notas):
        y += pos_(sino_fm(f, 0.9, 2.0, 1.5, 0.25), 0.075 * i, n) * 0.7
    y += pos_(varredura(ruido(n, rng), "high", 2500, 8000, 0.5) * contorno(n, 0.1, 0.12), 0.2, n) * 0.06
    return reverb(y, rng, 0.35, 0.9)


def s_scan_perdida(rng):
    n = N(0.4)
    a = osc(exp_curva(660, 330, N(0.3))) * env_perc(N(0.3), 0.002, 0.1)
    b = 0.4 * osc(exp_curva(990, 440, N(0.3))) * env_perc(N(0.3), 0.002, 0.07)
    return reverb(pad_to(somar(a, b), n), rng, 0.2, 0.4)


def s_poder_registrado(rng):
    n = N(0.8)
    y = somar(sino_fm(880, 0.5, 3.0, 1.5, 0.12), pos_(sino_fm(1318.5, 0.7, 3.0, 1.5, 0.2), 0.11, n), n=n)
    y += pos_(varredura(ruido(n, rng), "high", 4000, 10000, 0.5) * contorno(n, 0.05, 0.1), 0.11, n) * 0.05
    return reverb(y, rng, 0.35, 0.8)


def s_criatura_desconfiada(rng):
    n = N(0.7)
    t = T(n)
    f = 170 + 70 * np.sin(np.pi * np.minimum(t / 0.5, 1.0))
    voz = serra(f * (1 + 0.012 * np.sin(2 * np.pi * 6 * t)))
    voz = lp(voz, 700, 2) + 0.4 * bp(voz, 900, 1400, 2)
    sopro = lp(ruido(n, rng), 1200, 2) * 0.25
    return (voz * 0.7 + sopro) * contorno(n, 0.3, 0.2)


def s_criatura_alerta(rng):
    n = N(0.6)
    t = T(n)
    f = exp_curva(420, 190, n) * (1 + 0.03 * np.sin(2 * np.pi * 28 * t))
    voz = sat(lp(serra(f) + 0.5 * serra(f * 1.01), 1800, 2), 3.0)
    ar = varredura(ruido(n, rng), "band", 2500, 900, 0.8) * 0.4
    return (voz * 0.8 + ar) * contorno(n, 0.04, 0.2)


def s_portal_no(rng):
    d = 4.0
    c = 0.5
    n = N(d + c)
    t = T(n)
    pad = np.zeros(n)
    for f, a in [(110, 1.0), (165, 0.7), (220.5, 0.6), (330, 0.4)]:
        for det in (-0.003, 0.0, 0.003):
            pad += a * np.sin(2 * np.pi * f * (1 + det) * t + rng.uniform(0, 6.28)) / 3
    giro = lp(ruido(n, rng), 900, 2) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t))
    cintila = bolhas(d + c, rng, 5, 1500, 3500) * 0.12
    y = pad * 0.5 + giro * 0.5 + cintila
    return laco(y, c)


def s_no_entrar(rng):
    n = N(1.5)
    sopro = varredura(ruido(n, rng), "band", 200, 4500, 0.8) * contorno(n, 0.4, 0.15)
    sub = pos_(pancada(90, 30, 0.9, 0.3, 1.2), 0.4, n)
    sinos = somar(sino_fm(392, 1.0, 2.0, 1.5, 0.3), pos_(sino_fm(587, 0.9, 2.0, 1.5, 0.3), 0.04, n),
                  pos_(sino_fm(784, 0.8, 2.0, 1.5, 0.3), 0.08, n), n=n)
    return reverb(somar(sopro * 0.5, sub * 0.8, pos_(sinos, 0.4, n) * 0.4, n=n), rng, 0.4, 1.3)


# ---------------------------------------------------------------------------------------------------------------
# Efeitos: luta
# ---------------------------------------------------------------------------------------------------------------

def gongo(f: float, dur: float, rng, brilho=1.0):
    n = N(dur)
    partes = [(1.0, 1.0), (1.58, 0.7), (2.0, 0.6), (2.76, 0.5), (4.1, 0.3 * brilho), (5.4, 0.2 * brilho)]
    y = np.zeros(n)
    t = T(n)
    for r, a in partes:
        y += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / (dur / (2.5 + r)))
    y *= np.minimum(1.0, t / 0.003)
    return y + 0.3 * pad_to(estalo(0.05, rng, 1500, 0.01), n)


def s_luta_round_inicio(rng):
    y = gongo(160, 1.8, rng)
    return reverb(y, rng, 0.3, 1.2)


def s_golpe_basico(rng):
    n = N(0.24)
    y = varredura(ruido(n, rng), "band", 700, 3000, 0.45) * contorno(n, 0.35, 0.05)
    return y


def s_impacto_leve(rng):
    n = N(0.2)
    y = somar(pad_to(pancada(220, 90, 0.15, 0.04, 1.2), n), pad_to(estalo(0.05, rng, 1500, 0.01), n) * 0.7,
              pad_to(lp(ruido(n, rng), 2500, 2) * np.exp(-T(n) / 0.03), n) * 0.5, n=n)
    return y


def s_impacto_pesado(rng):
    n = N(0.5)
    y = somar(pancada(140, 42, 0.45, 0.12, 1.5), pad_to(estalo(0.08, rng, 900, 0.02), n) * 0.9,
              lp(ruido(n, rng), 1800, 2) * np.exp(-T(n) / 0.08) * 0.8, n=n)
    return reverb(sat(y, 1.4), rng, 0.2, 0.4)


def s_impacto_critico(rng):
    n = N(0.8)
    base = s_impacto_pesado(rng)
    ting = somar(sino_fm(1760, 0.6, 3.5, 3.0, 0.15), sino_fm(2349, 0.5, 3.0, 2.0, 0.12) * 0.6, n=N(0.6))
    corte = pad_to(varredura(ruido(N(0.2), rng), "high", 2000, 9000, 0.4) * env_perc(N(0.2), 0.001, 0.05), n)
    return reverb(somar(base, ting * 0.5, corte * 0.5, n=n), rng, 0.25, 0.6)


def s_esquiva(rng):
    n = N(0.28)
    y = varredura(ruido(n, rng), "band", 2800, 600, 0.6) * contorno(n, 0.2, 0.06)
    return y


def s_escudo_absorve(rng):
    n = N(0.5)
    ping = somar(sino_fm(1320, 0.45, 2.1, 3.0, 0.1), sino_fm(1980, 0.35, 2.0, 2.0, 0.08), n=N(0.45))
    thum = pad_to(pancada(180, 90, 0.2, 0.05, 1.0), n)
    brilho = pad_to(varredura(ruido(N(0.4), rng), "high", 3500, 9000, 0.5) * contorno(N(0.4), 0.05, 0.1), n)
    return reverb(somar(ping * 0.7, thum * 0.6, brilho * 0.15, n=n), rng, 0.2, 0.5)


def s_atordoado(rng):
    n = N(0.9)
    t = T(n)
    f = 300 * (1 + 0.5 * np.sin(2 * np.pi * 4 * t)) * np.exp(-t / 1.2)
    y = osc(f) * np.exp(-t / 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 8 * t))
    estrelas = somar(*[pos_(sino_fm(1200 + 250 * k, 0.3, 2.0, 1.0, 0.07), 0.13 * k + 0.05, n) for k in range(4)], n=n)
    return reverb(somar(y * 0.6, estrelas * 0.4, n=n), rng, 0.25, 0.5)


def s_empurrao(rng):
    n = N(0.5)
    ar = varredura(ruido(n, rng), "band", 300, 1800, 0.9) * contorno(n, 0.25, 0.12)
    thump = pos_(pancada(100, 45, 0.3, 0.08, 1.2), 0.04, n)
    return somar(ar * 0.7, thump * 0.9, n=n)


def s_ring_out(rng):
    n = N(1.3)
    t = T(n)
    f = exp_curva(1400, 150, n)
    assobio = osc(f) * contorno(n, 0.05, 0.5) * 0.5 + 0.3 * osc(f * 2.01) * contorno(n, 0.05, 0.4)
    ar = varredura(ruido(n, rng), "band", 2500, 300, 0.7) * contorno(n, 0.05, 0.4)
    fim = pos_(pancada(70, 30, 0.4, 0.1, 1.0) * 0.5, 1.0, n)
    return reverb(somar(assobio * 0.7, ar * 0.5, fim, n=n), rng, 0.2, 0.8)


def s_ko(rng):
    n = N(1.2)
    y = somar(pancada(100, 28, 1.1, 0.3, 1.6), lp(ruido(n, rng), 1500, 2) * np.exp(-T(n) / 0.2) * 0.8,
              pad_to(estalo(0.08, rng, 900, 0.02), n), gongo(90, 1.2, rng, 0.5) * 0.4, n=n)
    return reverb(sat(y, 1.3), rng, 0.3, 1.0)


def s_energia_baixa(rng):
    n = N(0.8)
    def bat(f, tau):
        return pad_to(pancada(f, f * 0.5, 0.25, tau, 1.2), n)
    y = somar(bat(80, 0.07), pos_(bat(70, 0.08), 0.18, n) * 0.8, pos_(bat(80, 0.07), 0.55, n) * 0.0, n=n)
    return lp(y, 400, 2)


def s_recarga_pronta(rng):
    n = N(0.3)
    a = pad_to(estalo(0.02, rng, 3000, 0.003), n) * 0.6
    b = pos_(sino_fm(1568, 0.22, 2.0, 1.0, 0.07), 0.03, n)
    c = pos_(sino_fm(2093, 0.2, 2.0, 1.0, 0.06), 0.07, n) * 0.6
    return reverb(somar(a, b, c, n=n), rng, 0.15, 0.3)


def s_round_fim(rng):
    y = gongo(120, 1.7, rng, 0.7)
    return reverb(y, rng, 0.3, 1.2)


def s_luta_vitoria(rng):
    notas = [(523.25, 0.0), (659.25, 0.12), (783.99, 0.24), (1046.5, 0.38)]
    n = N(2.0)
    y = np.zeros(n)
    for f, a in notas:
        corpo = somar(sino_fm(f, 1.4, 2.0, 1.2, 0.5), 0.5 * serra(np.full(N(0.5), f)) * env_adsr(N(0.5), 0.01, 0.1, 0.4, 0.2),
                      n=N(1.4))
        y += pos_(lp(corpo, 3500, 2), a, n)
    return reverb(y, rng, 0.35, 1.2)


def s_luta_derrota(rng):
    notas = [(392.0, 0.0), (349.23, 0.25), (311.13, 0.5), (261.63, 0.8)]
    n = N(2.2)
    y = np.zeros(n)
    for f, a in notas:
        corpo = somar(sino_fm(f, 1.6, 2.0, 1.0, 0.6), 0.4 * lp(serra(np.full(N(0.7), f)), 1200, 2)
                      * env_adsr(N(0.7), 0.02, 0.15, 0.4, 0.3), n=N(1.6))
        y += pos_(corpo, a, n)
    return reverb(y, rng, 0.35, 1.4)


def s_aviso_golpe(rng):
    n = N(0.4)
    t = T(n)
    f = exp_curva(280, 720, n)
    y = (osc(f) * 0.6 + 0.3 * osc(f * 2)) * (0.65 + 0.35 * np.sin(2 * np.pi * 14 * t))
    y *= np.sin(np.minimum(t / 0.4, 1.0) * np.pi / 2) ** 2 * np.exp(-np.maximum(t - 0.34, 0) / 0.02)
    return y + 0.15 * varredura(ruido(n, rng), "band", 400, 2000, 0.7) * contorno(n, 0.8, 0.1)


# ---------------------------------------------------------------------------------------------------------------
# Skills: arquétipo x elemento (corpo do arquétipo + camada do elemento, sob o mesmo contorno)
# ---------------------------------------------------------------------------------------------------------------

ARQUETIPOS = ["projetil", "area", "investida", "salto"]
ELEMENTOS = ["brasa", "mare", "pedra", "tempestade", "neutro"]

# (duração, posição do pico, tau do decaimento) por (arquétipo, fase)
FORMA = {
    ("projetil", "lancar"): (0.5, 0.25, 0.14), ("projetil", "impacto"): (0.6, 0.01, 0.16),
    ("area", "lancar"): (0.9, 0.7, 0.12), ("area", "impacto"): (1.2, 0.01, 0.34),
    ("investida", "lancar"): (0.55, 0.15, 0.17), ("investida", "impacto"): (0.8, 0.01, 0.2),
    ("salto", "lancar"): (0.55, 0.35, 0.15), ("salto", "impacto"): (1.0, 0.01, 0.28),
}


def corpo_arquetipo(arq: str, fase: str, rng):
    d = FORMA[(arq, fase)][0]
    n = N(d)
    if fase == "lancar":
        if arq == "projetil":
            y = varredura(ruido(n, rng), "band", 500, 3800, 0.55)
            y = y + 0.7 * pad_to(osc(exp_curva(850, 300, N(0.3))) * env_perc(N(0.3), 0.003, 0.09), n)
        elif arq == "area":
            y = varredura(ruido(n, rng), "low", 250, 2600, 0.5) * 1.2
            y = y + 0.9 * osc(exp_curva(55, 80, n)) + pos_(pancada(130, 45, 0.3, 0.1, 1.2), 0.58, n)
        elif arq == "investida":
            y = varredura(ruido(n, rng), "band", 350, 2000, 0.7)
            y = y + 0.6 * osc(exp_curva(150, 520, n)) * env_perc(n, 0.01, 0.2) + pos_(pancada(100, 55, 0.2, 0.07), 0.0, n) * 0.8
        else:
            y = varredura(ruido(n, rng), "band", 300, 1700, 0.6)
            y = y + 0.8 * pad_to(osc(exp_curva(220, 480, N(0.2))) * env_perc(N(0.2), 0.004, 0.08), n)
    else:
        if arq == "projetil":
            y = pancada(200, 70, d, 0.07, 1.3) + 0.9 * lp(ruido(n, rng), 3200, 2) * np.exp(-T(n) / 0.05)
        elif arq == "area":
            y = pancada(95, 32, d, 0.3, 1.6) + 0.9 * lp(ruido(n, rng), 1600, 2) * np.exp(-T(n) / 0.22)
        elif arq == "investida":
            y = pancada(130, 45, d, 0.14, 1.6) + 1.0 * bp(ruido(n, rng), 800, 4000) * np.exp(-T(n) / 0.1)
        else:
            y = pancada(85, 28, d, 0.28, 1.6) + 0.8 * lp(ruido(n, rng), 1200, 2) * np.exp(-T(n) / 0.3)
    return y


def camada_elemento(el: str, n: int, fase: str, rng):
    d = n / SR
    if el == "brasa":
        rugido = sat(varredura(ruido(n, rng), "band", 260, 1500, 0.9), 2.5) * (0.75 + 0.25 * lfo(n, 11))
        crep = crepitar(d, rng, 90 if fase == "lancar" else 130, 1800, 7000, 0.008)
        grave = osc(exp_curva(95, 60, n)) * 0.6
        y = norma_rms(rugido) * 0.7 + norma_rms(crep) * 0.9 + grave * 0.5
    elif el == "mare":
        onda = varredura(ruido(n, rng), "low", 2600, 700, 0.5) * (0.6 + 0.4 * lfo(n, 6.5))
        bolhas_ = bolhas(d, rng, 26, 350, 1100)
        lavado = varredura(ruido(n, rng), "band", 900, 3200, 0.9) * 0.4
        y = norma_rms(onda) * 0.8 + norma_rms(bolhas_) * 0.9 + norma_rms(lavado) * 0.35
    elif el == "pedra":
        grave = osc(exp_curva(75, 42, n)) * np.exp(-T(n) / 0.22)
        areia = lp(ruido(n, rng), 800, 2) * np.exp(-T(n) / 0.1)
        cascalho = crepitar(d, rng, 55, 500, 2800, 0.012) * np.exp(-T(n) / 0.18)
        y = grave * 1.0 + norma_rms(areia) * 0.7 + norma_rms(cascalho) * 0.8
        y = sat(y, 1.8)
    elif el == "tempestade":
        ar = hp(ruido(n, rng), 1600, 2) * (0.6 + 0.4 * lfo(n, 9))
        raios = np.zeros(n)
        for k in range(3 if fase == "lancar" else 4):
            zz = zap(rng.uniform(0.04, 0.09), rng)
            a = rng.integers(0, max(1, n - len(zz)))
            raios[a:a + len(zz)] += zz * rng.uniform(0.6, 1.0)
        chia = hp(ruido(n, rng), 5000, 2) * (rng.standard_normal(n) > 0.4) * 0.5
        y = norma_rms(ar) * 0.5 + norma_rms(raios) * 1.1 + norma_rms(chia) * 0.25
    else:  # neutro
        t = T(n)
        y = (osc(exp_curva(260, 180, n)) + 0.4 * osc(exp_curva(520, 360, n))) * np.exp(-t / 0.2) \
            + 0.4 * norma_rms(lp(ruido(n, rng), 3000, 2))
    return y


def skill(arq: str, fase: str, el: str):
    rng = rng_de(f"{fase}_{arq}_{el}")
    d, pos, tau = FORMA[(arq, fase)]
    n = N(d)
    corpo = pad_to(corpo_arquetipo(arq, fase, rng), n)
    cont = contorno(n, pos, tau)
    elem = camada_elemento(el, n, fase, rng)
    y = norma_rms(corpo * np.maximum(cont, 0.0) + 1e-9) * 0.62 + norma_rms(elem * cont + 1e-9) * 0.7
    y = y * (cont ** 0.35)
    if fase == "impacto":
        if arq in ("area", "salto"):
            y = reverb(y, rng, 0.3, 0.8, 4500 if el != "pedra" else 2500)
        else:
            y = reverb(y, rng, 0.15, 0.35)
    else:
        y = reverb(y, rng, 0.12 if el != "mare" else 0.2, 0.3)
    return y


# ---------------------------------------------------------------------------------------------------------------
# Ambiente (laços longos sem emenda) e viradas do mundo
# ---------------------------------------------------------------------------------------------------------------

def _lento(n: int, rng, hz: float = 0.3, prof: float = 0.6):
    """Envelope lento aleatório entre (1-prof) e 1 (ruído passa-baixa normalizado)."""
    x = lp(ruido(n, rng), hz, 2)
    x = (x - x.min()) / (x.max() - x.min() + 1e-9)
    return (1.0 - prof) + prof * x


def _amb(dur: float, fn, nome: str, cruz: float = 2.0):
    rng = rng_de(nome)
    n = N(dur + cruz)
    return laco(fn(n, rng), cruz)


def s_amb_chuva(rng=None):
    def f(n, rng):
        chuva = bp(ruido(n, rng), 1500, 9000, 2) * _lento(n, rng, 0.4, 0.3)
        gotas = crepitar(n / SR, rng, 350, 3000, 9000, 0.003)
        grave = lp(ruido(n, rng), 300, 2) * 0.5
        return norma_rms(chuva) * 0.7 + norma_rms(gotas) * 0.35 + norma_rms(grave) * 0.2
    return _amb(30.0, f, "amb_chuva")


def s_amb_vento_areia(rng=None):
    def f(n, rng):
        env = _lento(n, rng, 0.25, 0.8)
        vento = lp(ruido(n, rng), 900, 2) * env
        assobio = bp(ruido(n, rng), 500, 1100, 2) * env ** 2
        areia = hp(ruido(n, rng), 3500, 2) * (env ** 2.5) * 0.5
        return norma_rms(vento) * 0.6 + norma_rms(assobio) * 0.35 + norma_rms(areia) * 0.3
    return _amb(30.0, f, "amb_vento_areia")


def s_amb_calor(rng=None):
    def f(n, rng):
        ar = bp(ruido(n, rng), 150, 700, 2) * _lento(n, rng, 0.2, 0.5)
        crep = crepitar(n / SR, rng, 5, 1200, 5000, 0.01)
        trem = osc(np.full(n, 98.0)) * 0.25 * _lento(n, rng, 0.15, 0.7)
        return norma_rms(ar) * 0.5 + norma_rms(crep) * 0.18 + trem
    return _amb(30.0, f, "amb_calor")


def s_amb_nevoa(rng=None):
    def f(n, rng):
        t = T(n)
        grave = np.sin(2 * np.pi * 55 * t) * 0.5 + np.sin(2 * np.pi * 82.4 * t) * 0.25
        distante = osc(np.full(n, 110.0)) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 11.0)) ** 3 * 0.35
        ar = lp(ruido(n, rng), 250, 2) * 0.15
        return grave * _lento(n, rng, 0.1, 0.5) + distante + ar
    return _amb(33.0, f, "amb_nevoa")


def _pios(n: int, rng, qtd: int):
    y = np.zeros(n)
    for _ in range(qtd):
        inicio = rng.integers(0, max(1, n - N(1.0)))
        f0 = rng.uniform(2500, 4500)
        for k in range(int(rng.integers(2, 5))):
            m = N(rng.uniform(0.05, 0.09))
            ff = exp_curva(f0, f0 * rng.uniform(0.7, 1.5), m)
            pio = osc(ff) * np.sin(np.linspace(0, np.pi, m)) ** 2
            a = inicio + k * N(0.11)
            if a + m < n:
                y[a:a + m] += pio * 0.8
    return y


def s_amb_dia(rng=None):
    def f(n, rng):
        brisa = lp(ruido(n, rng), 700, 2) * _lento(n, rng, 0.2, 0.7)
        folhas = bp(ruido(n, rng), 2500, 6000, 2) * _lento(n, rng, 0.3, 0.9) ** 2
        pios = reverb(_pios(n, rng, 8), rng, 0.3, 0.8)[:n]
        return norma_rms(brisa) * 0.3 + norma_rms(folhas) * 0.12 + norma_rms(pios) * 0.18
    return _amb(40.0, f, "amb_dia")


def s_amb_noite(rng=None):
    def f(n, rng):
        t = T(n)
        grilos = np.zeros(n)
        for fc, per in ((4300.0, 0.31), (4650.0, 0.27), (3900.0, 0.37)):
            portadora = np.sin(2 * np.pi * fc * t)
            fase = (t % per) / per
            pulsos = np.where(fase < 0.45, np.sin(2 * np.pi * 36 * t) ** 2, 0.0)
            grilos += portadora * pulsos * _lento(n, rng, 0.5, 0.8)
        coruja = np.zeros(n)
        for pos in (0.22, 0.71):
            a = int(pos * n)
            for k, (dd, f0) in enumerate(((0.28, 390.0), (0.45, 340.0))):
                m = N(dd)
                tom = osc(exp_curva(f0, f0 * 0.92, m)) * np.sin(np.linspace(0, np.pi, m)) ** 1.5
                b = a + N(0.45) * k
                if b + m < n:
                    coruja[b:b + m] += tom
        coruja = reverb(coruja, rng, 0.5, 1.2)[:n]
        ar = lp(ruido(n, rng), 400, 2) * 0.08
        return norma_rms(grilos) * 0.35 + norma_rms(coruja) * 0.25 + ar
    return _amb(40.0, f, "amb_noite")


def s_amb_mar(rng=None):
    def f(n, rng):
        t = T(n)
        env = (0.5 + 0.5 * np.sin(2 * np.pi * t / 8.0 + 1.0)) ** 2 * 0.85 + 0.15
        env2 = (0.5 + 0.5 * np.sin(2 * np.pi * t / 5.0)) ** 2 * 0.5 + 0.5
        onda = lp(ruido(n, rng), 1200, 2) * env
        espuma = hp(ruido(n, rng), 2500, 2) * env ** 2 * 0.5
        fundo = lp(ruido(n, rng), 250, 2) * env2
        return norma_rms(onda) * 0.55 + norma_rms(espuma) * 0.25 + norma_rms(fundo) * 0.3
    return _amb(32.0, f, "amb_mar")


def s_amb_lava(rng=None):
    def f(n, rng):
        bol = bolhas(n / SR, rng, 7, 70, 260)
        ronco = lp(ruido(n, rng), 130, 2) * _lento(n, rng, 0.2, 0.5)
        chia = hp(ruido(n, rng), 3000, 2) * _lento(n, rng, 0.3, 0.9) ** 3 * 0.4
        crep = crepitar(n / SR, rng, 8, 800, 3000, 0.008)
        return norma_rms(bol) * 0.45 + norma_rms(ronco) * 0.5 + norma_rms(chia) * 0.1 + norma_rms(crep) * 0.15
    return _amb(30.0, f, "amb_lava")


def _virada(notas, rng, dur=1.6, gap=0.12, tau=0.4, indice=1.5, extra=None):
    n = N(dur)
    y = np.zeros(n)
    for i, f in enumerate(notas):
        y += pos_(sino_fm(f, dur * 0.7, 2.0, indice, tau), gap * i, n) * 0.7
    if extra is not None:
        y = somar(y, extra(n), n=n)
    return reverb(y, rng, 0.35, 1.0)


def s_periodo_amanhecer(rng):
    return _virada([392.0, 493.88, 587.33], rng, extra=lambda n: _pios(n, rng, 2)[:n] * 0.2)


def s_periodo_dia(rng):
    return _virada([523.25, 659.25, 783.99, 1046.5], rng, gap=0.09, tau=0.35)


def s_periodo_entardecer(rng):
    return _virada([329.63, 261.63, 220.0], rng, gap=0.18, tau=0.5)


def s_periodo_noite(rng):
    grave = lambda n: osc(np.full(n, 110.0)) * env_perc(n, 0.05, 0.6) * 0.4
    return _virada([196.0, 146.83], rng, dur=2.0, gap=0.3, tau=0.7, extra=grave)


def s_clima_muda(rng):
    n = N(1.2)
    sopro = varredura(ruido(n, rng), "band", 400, 2500, 0.8) * contorno(n, 0.4, 0.2)
    tons = somar(sino_fm(440, 0.9, 2.0, 0.8, 0.3), pos_(sino_fm(554.37, 0.8, 2.0, 0.8, 0.3), 0.15, n), n=n)
    return reverb(somar(sopro * 0.35, tons * 0.5, n=n), rng, 0.4, 1.0)


def s_descanso_no(rng):
    n = N(2.8)
    t = T(n)
    pad = np.zeros(n)
    for f in (196.0, 246.94, 293.66):
        pad += np.sin(2 * np.pi * f * t) * env_adsr(n, 0.5, 0.3, 0.6, 1.5) / 3
    sopro = varredura(ruido(n, rng), "low", 3000, 300, 0.5) * contorno(n, 0.1, 0.5) * 0.2
    sino = pos_(sino_fm(587.33, 1.4, 2.0, 1.0, 0.45), 1.3, n)
    return reverb(somar(pad * 0.7, sopro, sino * 0.5, n=n), rng, 0.45, 1.5)


def s_criatura_auge(rng):
    notas = [523.25, 659.25, 783.99, 1046.5, 1318.5]
    n = N(1.6)
    y = np.zeros(n)
    for i, f in enumerate(notas):
        y += pos_(sino_fm(f, 1.0, 2.0, 1.5, 0.3), 0.07 * i, n) * 0.7
    y += varredura(ruido(n, rng), "high", 3000, 9000, 0.5) * contorno(n, 0.3, 0.2) * 0.08
    return reverb(y, rng, 0.4, 1.2)


# Transformação na entrada da luta (plano v1, H6): a pessoa vira dados (varredura subindo, tagarelar digital,
# pixels se soltando), clarão e a criatura se monta (cascata descendo e um baque de "pronto").
# O arquivo do jogo leva também uma gravação mágica do Fish Audio: depois de gerar, rode misturar_transformacao.py.

def _quadrada(freq):
    return np.sign(osc(freq))


def _esmigalhar(x, niveis=24, passo=3):
    """Bitcrush leve: segura a amostra por `passo` e quantiza a amplitude (cara de digital)."""
    y = np.repeat(x[::passo], passo)[:len(x)]
    return np.round(y * niveis) / niveis


def _tagarelar(dur: float, rng, dens: float, f_lo=900.0, f_hi=3600.0, subir=0.0):
    """Bipes curtos de onda quadrada em alturas sorteadas (dados correndo); `subir` puxa as alturas no tempo."""
    n = N(dur)
    y = np.zeros(n)
    for _ in range(max(1, int(dens * dur))):
        a = int(rng.integers(0, max(1, n - N(0.05))))
        frac = a / n
        f = rng.uniform(f_lo, f_hi) * (1.0 + subir * frac)
        d = rng.uniform(0.012, 0.035)
        m = N(d)
        b = _quadrada(np.full(m, f)) * np.exp(-T(m) / (d * 0.5))
        y[a:a + m] += b * rng.uniform(0.2, 0.6)
    return lp(y, 7000, 2)


def _cascata(dur: float, notas, rng, gap: float):
    n = N(dur)
    y = np.zeros(n)
    for i, f in enumerate(notas):
        m = N(min(0.16, dur))
        b = (0.6 * _quadrada(np.full(m, f)) + 0.4 * osc(np.full(m, f * 2))) * np.exp(-T(m) / 0.05)
        y += pos_(b, gap * i, n) * (0.5 + 0.5 * rng.uniform())
    return lp(y, 6000, 2)


def s_luta_transformacao(rng):
    n = N(2.3)
    t_clarao = 1.08
    # Liga: dois bipes.
    liga = pos_(_cascata(0.2, [1318.5, 1975.5], rng, 0.07), 0.02, n) * 0.5
    # Varredura subindo (0,25 a 0,85 s): serra filtrada abrindo, com tremolo digital.
    nv = N(0.6)
    fv = exp_curva(180.0, 1500.0, nv)
    sv = varredura(serra(fv) * 0.5 + _quadrada(fv * 0.5) * 0.3, "low", 600, 5000, 0.4)
    sv *= np.linspace(0.3, 1.0, nv) * (0.75 + 0.25 * np.sign(lfo(nv, 24.0)))
    sobe = pos_(sv, 0.25, n) * 0.55
    dados = pos_(_tagarelar(0.85, rng, 38.0, subir=1.2), 0.22, n) * 0.6
    # Pixels se soltando e o sopro que leva ao clarão.
    pixels = pos_(crepitar(0.3, rng, 260.0, 2500, 9000), 0.8, n) * 0.8
    sopro = pos_(varredura(ruido(N(0.35), rng), "band", 800, 7000, 0.4) * np.linspace(0.0, 1.0, N(0.35)) ** 2,
                 t_clarao - 0.33, n) * 0.35
    # Clarão: acorde brilhante, estouro de ruído e baque grave.
    acorde = np.zeros(n)
    for f, a in ((880.0, 0.7), (1318.5, 0.5), (1760.0, 0.45), (2637.0, 0.25)):
        acorde += pos_(sino_fm(f, 1.0, 2.0, 1.2, 0.35), t_clarao, n) * a
    estouro = pos_(hp(ruido(N(0.25), rng), 1500, 2) * np.exp(-T(N(0.25)) / 0.05), t_clarao, n) * 0.7
    baque = pos_(pancada(140, 45, 0.4, 0.12, 1.2), t_clarao, n) * 0.8
    # Criatura se montando: cascata descendo e o baque de "pronto" quando a faixa chega aos pés.
    desce = pos_(_cascata(0.6, [2093.0, 1760.0, 1568.0, 1318.5, 1174.7, 987.8, 880.0, 784.0], rng, 0.065),
                 t_clarao + 0.12, n) * 0.55
    pronto = pos_(pancada(110, 60, 0.3, 0.09, 1.0), 1.64, n) * 0.6 + pos_(sino_fm(1046.5, 0.6, 3.0, 1.0, 0.2), 1.64, n) * 0.3
    y = somar(liga, sobe, dados, pixels, sopro, acorde, estouro, baque, desce, pronto, n=n)
    y = _esmigalhar(y * 0.5, 40, 2) * 2.0
    return reverb(y, rng, 0.25, 0.9)


def s_luta_transformacao_rapida(rng):
    n = N(1.0)
    acorde = sum(pos_(sino_fm(f, 0.6, 2.0, 1.0, 0.2), 0.03, n) * a for f, a in ((1318.5, 0.6), (1760.0, 0.4)))
    estouro = pos_(hp(ruido(N(0.15), rng), 1500, 2) * np.exp(-T(N(0.15)) / 0.04), 0.03, n) * 0.6
    desce = pos_(_cascata(0.35, [1760.0, 1318.5, 1046.5, 880.0, 659.3], rng, 0.06), 0.1, n) * 0.55
    pronto = pos_(pancada(120, 60, 0.25, 0.08, 1.0), 0.47, n) * 0.6
    y = somar(acorde, estouro, desce, pronto, n=n)
    y = _esmigalhar(y * 0.5, 40, 2) * 2.0
    return reverb(y, rng, 0.2, 0.6)


# ---------------------------------------------------------------------------------------------------------------
# Catálogo de efeitos
# ---------------------------------------------------------------------------------------------------------------
# Cada entrada: id -> (categoria, função(rng), barramento, onde toca, sinal que dispara, laço?)

def montar_catalogo():
    c = {}

    def add(id_, cat, fn, bus, onde, sinal, lacos=False, prio=1, intervalo=0.0, vol=None):
        c[id_] = dict(categoria=cat, fn=fn, bus=bus, onde=onde, sinal=sinal, laco=lacos, prio=prio,
                      intervalo=intervalo, vol=vol)

    UI = "Interface"
    add("ui_foco", "interface", s_ui_foco, UI, "Qualquer botão recebe foco ou o mouse passa por cima",
        "BaseButton.focus_entered / mouse_entered (node_added)", intervalo=0.04)
    add("ui_clique", "interface", s_ui_clique, UI, "Qualquer botão é apertado", "BaseButton.pressed", intervalo=0.05)
    add("ui_voltar", "interface", s_ui_voltar, UI, "Botão de voltar/fechar/cancelar/sair apertado",
        "BaseButton.pressed (nome ou texto casa com voltar/fechar/cancelar/sair)", intervalo=0.05)
    add("ui_erro", "interface", s_ui_erro, UI, "Clique num botão desabilitado (bloqueado)",
        "BaseButton.gui_input com disabled", intervalo=0.2)
    add("ui_abrir", "interface", s_ui_abrir, UI, "Uma camada de interface abre ou a Pausa abre",
        "CamadaInterface.child_entered_tree; Fluxo.pausa_mudou(true)", intervalo=0.1)
    add("ui_fechar", "interface", s_ui_fechar, UI, "Uma camada fecha ou a Pausa fecha",
        "CamadaInterface.child_exiting_tree; Fluxo.pausa_mudou(false)", intervalo=0.1)
    add("ui_deck_entra", "interface", s_ui_deck_entra, UI, "Carta entra no deck (Pasta e Sala de Treino)",
        "FALTA SINAL: nenhum sinal de deck mudou; hoje toca pelo clique do botão/ficha", intervalo=0.05)
    add("ui_deck_sai", "interface", s_ui_deck_sai, UI, "Carta sai do deck", "FALTA SINAL (ver ui_deck_entra)", intervalo=0.05)
    add("ui_lutar", "interface", s_ui_lutar, UI, "Botão LUTAR confirmado", "BaseButton.pressed (texto LUTAR)", prio=3, intervalo=0.5)
    add("ui_carta_nova", "interface", s_ui_carta_nova, UI, "Carta de scan nova registrada (painel de carta nova)",
        "Jogo.scan_registrado", prio=2, intervalo=0.3)

    EF = "Efeitos"
    for sup in ("grama", "pedra", "areia", "agua"):
        c[f"passo_{sup}"] = dict(categoria="passos", fn=None, bus=EF, sup=sup, laco=False, prio=0, intervalo=0.12,
                                 onde=f"Explorador anda sobre {sup}", sinal="SomMundo: distância percorrida no chão (velocidade_plana)")
    add("pulo", "exploracao", s_pulo, EF, "Explorador pula", "Explorador.pulou", intervalo=0.1)
    add("aterrissagem", "exploracao", s_aterrissagem, EF, "Explorador volta ao chão depois de cair",
        "SomMundo: is_on_floor() passa a verdadeiro com queda", intervalo=0.15)
    add("pedra_arremesso", "exploracao", s_pedra_arremesso, EF, "Explorador arremessa a pedra", "Provocacao.pedra_arremessada")
    add("pedra_impacto", "exploracao", s_pedra_impacto, EF, "Pedra cai no chão/objeto/criatura", "Provocacao.pedra_caiu")
    add("scan_marcando", "ambiente", s_scan_marcando, EF, "Scan segurando a marcação (laço)", "Scan.marcacao_mudou (estado marcando)", lacos=True)
    add("scan_concluido", "exploracao", s_scan_concluido, EF, "Carta de scan concluída", "Scan.carta_concluida", prio=2)
    add("scan_perdida", "exploracao", s_scan_perdida, EF, "Marca da criatura perdida", "Scan.marca_perdida")
    add("poder_registrado", "exploracao", s_poder_registrado, EF, "Poder visto e registrado no scan", "Scan.poder_registrado", prio=2)
    add("criatura_desconfiada", "exploracao", s_criatura_desconfiada, EF, "Criatura passa a investigar",
        "CerebroCriatura.comportamento_mudou(investigando)", intervalo=0.5)
    add("criatura_alerta", "exploracao", s_criatura_alerta, EF, "Criatura entra em alerta/reage",
        "CerebroCriatura.comportamento_mudou(alerta|reagindo)", intervalo=0.5)
    add("portal_no", "ambiente", s_portal_no, EF, "Ao lado de um Nó (laço ambiente)", "SomMundo: proximidade de nós Portal/No", lacos=True)
    add("no_entrar", "exploracao", s_no_entrar, EF, "Entrar no Nó (Salão para a região)", "Fluxo.cena_trocada(regiao) vindo do Salão", prio=2)

    add("luta_round_inicio", "luta", s_luta_round_inicio, EF, "Começo de round (LUTEM!)", "Batalha.round_iniciado", prio=2)
    add("golpe_basico", "luta", s_golpe_basico, EF, "Golpe básico (whoosh)", "Lutador.poder_usado (poder básico)")
    add("impacto_leve", "luta", s_impacto_leve, EF, "Acerto de dano baixo", "Lutador.golpe_calculado (final < 12)", intervalo=0.05)
    add("impacto_pesado", "luta", s_impacto_pesado, EF, "Acerto de dano alto", "Lutador.golpe_calculado (final >= 12)", intervalo=0.05)
    add("impacto_critico", "luta", s_impacto_critico, EF, "Acerto crítico", "Lutador.golpe_calculado (res.critico)", prio=2)
    add("esquiva", "luta", s_esquiva, EF, "Esquiva (rolamento ou golpe evitado)", "Lutador.desviou; Lutador.esquivando()", intervalo=0.1)
    add("escudo_absorve", "luta", s_escudo_absorve, EF, "Escudo absorve parte do golpe", "Lutador.golpe_calculado (res.absorvido > 0)", intervalo=0.08)
    add("atordoado", "luta", s_atordoado, EF, "Lutador fica atordoado", "Lutador.atordoamento_aplicado", prio=2)
    add("empurrao", "luta", s_empurrao, EF, "Empurrão ou arremesso", "Lutador.empurrado", intervalo=0.1)
    add("ring_out", "luta", s_ring_out, EF, "Saída da arena (ring-out)", "Batalha.round_terminou (motivo ring_out)", prio=2)
    add("ko", "luta", s_ko, EF, "Energia zerada (KO)", "Lutador.derrotado", prio=2)
    add("energia_baixa", "luta", s_energia_baixa, EF, "Energia do jogador abaixo de 25%", "SomLuta: energia/energia_max", intervalo=2.0)
    add("recarga_pronta", "luta", s_recarga_pronta, EF, "Assinatura ou carta recarregada", "SomLuta: assinatura_pronta() / mao.slots", intervalo=0.1)
    add("round_fim", "luta", s_round_fim, EF, "Fim de round", "Batalha.round_terminou", prio=2)
    add("luta_vitoria", "luta", s_luta_vitoria, EF, "Jogador vence a luta", "Fluxo.luta_terminou (vitória)", prio=3)
    add("luta_derrota", "luta", s_luta_derrota, EF, "Jogador perde a luta", "Fluxo.luta_terminou (derrota)", prio=3)
    add("luta_transformacao", "luta", s_luta_transformacao, EF,
        "Começo da luta: a pessoa de cada lado vira a criatura (H6)", "TransformacaoEntrada._ready (completa)", prio=2)
    add("luta_transformacao_rapida", "luta", s_luta_transformacao_rapida, EF,
        "Sala de Treino: a criatura se monta (versão rápida, H6)", "TransformacaoEntrada._ready (rápida)", prio=2)
    add("aviso_golpe", "skill", s_aviso_golpe, EF, "Aviso antes do golpe de um poder (assinatura ou criatura)",
        "Lutador: acao_atual() sai de vazio (SomLuta); Criatura.preparando_poder", intervalo=0.1)

    AM = "Ambiente"
    amb = [
        ("amb_chuva", s_amb_chuva, "Mundo: clima chuva (camada de ambiente)", "RelogioMundo.clima(região) = chuva", -5.0),
        ("amb_vento_areia", s_amb_vento_areia, "Mundo: clima vento", "RelogioMundo.clima(região) = vento", -5.0),
        ("amb_calor", s_amb_calor, "Mundo: clima calor", "RelogioMundo.clima(região) = calor", -6.0),
        ("amb_nevoa", s_amb_nevoa, "Mundo: clima névoa (quase silêncio)", "RelogioMundo.clima(região) = nevoa", -8.0),
        ("amb_dia", s_amb_dia, "Mundo: clima limpo fora da noite (brisa e pássaros)",
         "RelogioMundo: clima limpo e período diferente de noite", -6.0),
        ("amb_noite", s_amb_noite, "Mundo: camada da noite (grilos e coruja) em qualquer clima",
         "RelogioMundo.periodo() = noite", -7.0),
        ("amb_mar", s_amb_mar, "Mundo: Costa (mares), ao fundo", "MundoTeralume.regiao_do_explorador() = mares", -6.0),
        ("amb_lava", s_amb_lava, "Mundo: Cinzas, lava borbulhando baixo", "MundoTeralume.regiao_do_explorador() = cinzas", -7.0),
    ]
    for id_, fn, onde, sinal, vol in amb:
        add(id_, "ambiente", fn, AM, onde, sinal, lacos=True, vol=vol)
    for p, fn in (("amanhecer", s_periodo_amanhecer), ("dia", s_periodo_dia), ("entardecer", s_periodo_entardecer),
                  ("noite", s_periodo_noite)):
        add(f"periodo_{p}", "exploracao", fn, EF, f"Vira o período: {p}", "RelogioMundo.periodo_mudou", prio=2)
    add("clima_muda", "exploracao", s_clima_muda, EF, "O clima da região do jogador muda", "RelogioMundo.clima_mudou",
        prio=2, intervalo=1.0)
    add("descanso_no", "exploracao", s_descanso_no, EF, "Descanso no Nó (fade)", "MundoTeralume.descansou", prio=2)
    add("criatura_auge", "exploracao", s_criatura_auge, EF, "Criatura perto entra no auge",
        "Criatura.estado_mudou (auge)", prio=2, intervalo=0.5)

    for arq in ARQUETIPOS:
        for el in ELEMENTOS:
            for fase in ("lancar", "impacto"):
                quando = "lançamento do poder" if fase == "lancar" else "acerto do poder"
                sinal = "Lutador.poder_usado" if fase == "lancar" else "Lutador.golpe_calculado"
                add(f"{fase}_{arq}_{el}", "skill", (lambda r, a=arq, f=fase, e=el: skill(a, f, e)), EF,
                    f"Skill {arq} de {el}: {quando}", sinal, prio=1, intervalo=0.04)
    return c


SUPERFICIES = ("grama", "pedra", "areia", "agua")


def gerar_sfx():
    catalogo = montar_catalogo()
    PASTA_SFX.mkdir(parents=True, exist_ok=True)
    total = 0
    for id_, e in catalogo.items():
        if e.get("sup"):
            for v in range(1, 5):
                x = finalizar_sfx(passo(e["sup"], v), "passos")
                gravar_wav(f"{id_}_{v}", x)
                total += 1
            continue
        x = e["fn"](rng_de(id_))
        # o laço já foi fechado dentro da função (periódico ou dobrado)
        x = finalizar_sfx(x, e["categoria"], e["laco"])
        gravar_wav(id_, x)
        total += 1
    print(f"{total} efeitos gravados em {PASTA_SFX}")


# ---------------------------------------------------------------------------------------------------------------
# Música
# ---------------------------------------------------------------------------------------------------------------

def mtof(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


class Faixa:
    """Mistura estéreo com cauda extra: tudo que toca depois do fim do laço é dobrado sobre o início."""

    def __init__(self, dur_laco: float, cauda: float, rng):
        self.n_laco = N(dur_laco)
        self.n = self.n_laco + N(cauda)
        self.rng = rng
        self.trilhas = {}

    def trilha(self, nome: str):
        if nome not in self.trilhas:
            self.trilhas[nome] = np.zeros((2, self.n))
        return self.trilhas[nome]

    def colocar(self, nome: str, sinal, t0: float, pan: float = 0.0, ganho: float = 1.0):
        b = self.trilha(nome)
        a = N(t0)
        if a >= self.n:
            return
        seg = sinal[: self.n - a]
        ang = (pan + 1) * np.pi / 4
        b[0, a:a + len(seg)] += seg * np.cos(ang) * ganho
        b[1, a:a + len(seg)] += seg * np.sin(ang) * ganho

    def filtrar(self, nome, fn):
        self.trilhas[nome] = fn(self.trilhas[nome])

    def reverb_estereo(self, nome, molhado, rt60, amort=4500.0):
        if nome not in self.trilhas:
            return
        b = self.trilhas[nome]
        for c in (0, 1):
            h = resposta_impulso(min(rt60 * 1.2, 4.0), rt60, self.rng, amort, 0.012 + 0.004 * c)
            y = signal.fftconvolve(b[c], h)[: self.n]
            b[c] += molhado * y

    def eco_ping_pong(self, nome, atraso, realim, vezes, filtro=3500.0, molhado=1.0):
        b = self.trilhas[nome]
        saida = b.copy()
        a = N(atraso)
        atual = b.copy()
        for i in range(1, vezes + 1):
            atual = lp(atual, filtro, 1) * realim
            atual = atual[::-1].copy()  # troca os canais (ping-pong)
            if i * a >= self.n:
                break
            saida[:, i * a:] += molhado * atual[:, : self.n - i * a]
        self.trilhas[nome] = saida

    def mixar(self, niveis: dict):
        m = np.zeros((2, self.n))
        for nome, b in self.trilhas.items():
            m += b * niveis.get(nome, 1.0)
        return m

    def dobrar(self, m):
        """Dobra a cauda sobre o início e devolve exatamente n_laco amostras (laço sem emenda)."""
        m = hp(m, 28, 2)  # antes da dobra: o filtro não pode começar no meio do laço (criaria salto na emenda)
        saida = m[:, : self.n_laco].copy()
        resto = m[:, self.n_laco:]
        saida[:, : resto.shape[1]] += resto
        return saida


# Instrumentos (mono) ---------------------------------------------------------------------------------------

def nota_pad(m: float, dur: float, rng, ataque=1.2, liberacao=1.5, brilho=1500.0):
    n = N(dur + liberacao)
    f = mtof(m)
    t = T(n)
    y = np.zeros(n)
    for det in (-0.0035, 0.0, 0.0035):
        ph = rng.uniform(0, 1)
        y += 2 * (((f * (1 + det) * t) + ph) % 1.0) - 1
    y = lp(y / 3, brilho, 2)
    return y * env_adsr(n, ataque, 0.3, 0.85, liberacao) * 0.5


def nota_pluck(m: float, dur: float, brilho=1.0, tau=0.35):
    n = N(dur)
    f = mtof(m)
    t = T(n)
    y = np.zeros(n)
    for k in range(1, 9):
        if f * k > 9000:
            break
        y += np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * (1 + 1.2 * k * brilho) / tau)
    return y * np.minimum(1.0, t / 0.003) * 0.5


def nota_sino(m: float, dur: float, tau=None):
    return sino_fm(mtof(m), dur, 3.5, 2.5, tau or dur / 3.0) * 0.45


def nota_baixo(m: float, dur: float, corte=500.0, drive=1.5):
    n = N(dur)
    f = mtof(m)
    y = np.sin(2 * np.pi * f * T(n)) + 0.5 * serra(np.full(n, f))
    y = sat(lp(y, corte, 2), drive)
    return y * env_adsr(n, 0.006, 0.08, 0.7, min(0.12, dur * 0.5)) * 0.8


def nota_flauta(m: float, dur: float, rng, vib=5.0):
    n = N(dur)
    t = T(n)
    f = mtof(m) * (1 + 0.006 * np.sin(2 * np.pi * vib * t) * np.minimum(1.0, t / 0.4))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / SR)
    y += 0.12 * bp(ruido(n, rng), 2500, 5000, 2)
    return y * env_adsr(n, 0.07, 0.1, 0.8, min(0.25, dur * 0.4)) * 0.45


def nota_lead(m: float, dur: float, corte=3500.0):
    n = N(dur)
    f = mtof(m)
    y = serra(np.full(n, f)) * 0.5 + serra(np.full(n, f * 1.006)) * 0.5
    y = lp(y, corte, 2)
    return y * env_adsr(n, 0.004, 0.06, 0.55, min(0.08, dur * 0.4)) * 0.5


def nota_stab(m: float, dur: float, corte=2200.0):
    n = N(dur)
    f = mtof(m)
    y = serra(np.full(n, f)) + serra(np.full(n, f * 1.008)) * 0.7
    y = lp(y / 1.7, corte, 2)
    return y * env_adsr(n, 0.004, 0.05, 0.5, min(0.06, dur * 0.4)) * 0.5


def kick(rng, forca=1.0):
    n = N(0.28)
    corpo = osc(exp_curva(165, 42, n)) * env_perc(n, 0.001, 0.09)
    click = pad_to(estalo(0.01, rng, 3000, 0.002), n) * 0.5
    return sat((corpo + click) * forca, 1.8) * 0.9


def caixa(rng):
    n = N(0.25)
    tom = osc(exp_curva(240, 170, n)) * env_perc(n, 0.001, 0.05) * 0.7
    ruid = bp(ruido(n, rng), 1200, 6000, 2) * env_perc(n, 0.001, 0.07)
    return sat(tom + ruid * 1.1, 1.5) * 0.75


def chimbal(rng, aberto=False):
    n = N(0.28 if aberto else 0.07)
    return hp(ruido(n, rng), 7500, 2) * env_perc(n, 0.001, 0.09 if aberto else 0.02) * 0.4


def chocalho(rng):
    n = N(0.09)
    return bp(ruido(n, rng), 4500, 9000, 2) * contorno(n, 0.3, 0.03) * 0.35


def tambor(rng, f=110.0):
    n = N(0.5)
    return osc(exp_curva(f * 1.6, f, n)) * env_perc(n, 0.002, 0.16) * 0.8


def timpano(rng, f=90.0):
    n = N(1.0)
    return (osc(exp_curva(f * 1.3, f, n)) + 0.3 * osc(exp_curva(f * 2.9, f * 2.3, n))) * env_perc(n, 0.003, 0.35) * 0.8


def acorde(raiz: int, tipo: str):
    iv = {"m": [0, 3, 7], "M": [0, 4, 7], "m7": [0, 3, 7, 10], "M7": [0, 4, 7, 11], "m9": [0, 3, 7, 10, 14],
          "sus": [0, 5, 7, 10], "7": [0, 4, 7, 10], "dim": [0, 3, 6], "M9": [0, 4, 7, 11, 14]}[tipo]
    return [raiz + i for i in iv]


def escala_nota(escala, grau: int, base: int):
    """Grau pode ser negativo ou maior que o tamanho: sobe/desce oitavas."""
    o, i = divmod(grau, len(escala))
    return base + escala[i] + 12 * o


def finalizar_musica(m, pico_db=-4.5, filtrar=False):
    if filtrar:
        m = hp(m, 28, 2)
    # compressão suave só para domar picos
    teto = db(-3.0)
    m = teto * np.tanh(m / teto * 0.9) / np.tanh(0.9) if np.max(np.abs(m)) > teto else m
    p = float(np.max(np.abs(m)))
    return m * (db(pico_db) / p)


def gravar_ogg(nome: str, m):
    PASTA_MUSICA.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        w = Path(tmp) / f"{nome}.wav"
        wavfile.write(w, SR, np.round(m.T * 32767).astype(np.int16))
        subprocess.run([achar_ffmpeg(), "-y", "-loglevel", "error", "-i", str(w), "-c:a", "libvorbis", "-q:a", "5",
                        "-map_metadata", "-1", "-fflags", "+bitexact", str(PASTA_MUSICA / f"{nome}.ogg")], check=True)


def musica_salao():
    bpm = 72.0
    compassos = 24
    beat = 60.0 / bpm
    dur = compassos * 4 * beat
    rng = rng_de("musica_salao")
    f = Faixa(dur, 5.0, rng)
    # Ré dórico: Dm9 | Bbmaj7 | Gm9 | Am7sus (2 compassos cada)
    ciclo = [(50, "m9"), (46, "M7"), (43, "m9"), (45, "sus")]
    escala = [0, 2, 3, 5, 7, 9, 10]  # dórico
    for c in range(compassos):
        raiz, tipo = ciclo[(c // 2) % 4]
        t0 = c * 4 * beat
        if c % 2 == 0:
            notas = acorde(raiz + 12, tipo)
            for m in notas:
                f.colocar("pad", nota_pad(m, 8 * beat, rng, 1.8, 2.0, 1100), t0, pan=rng.uniform(-0.7, 0.7))
            f.colocar("sub", nota_baixo(raiz - 12, 8 * beat, 220, 1.2), t0, 0.0, 0.9)
        # coração baixo no 1 e sopro de vento a cada 4 compassos
        if c >= 2:
            f.colocar("pulso", pancada(70, 42, 0.5, 0.18, 1.0) * 0.35, t0, 0.0)
        if c % 4 == 1:
            v = varredura(ruido(N(6.0), rng), "band", 300, 1400, 0.8) * contorno(N(6.0), 0.5, 1.6) * 0.18
            f.colocar("vento", v, t0 + 2 * beat, pan=rng.uniform(-0.8, 0.8))
        # sinos esparsos
        if c >= 4:
            tons = [raiz + 12 + i for i in escala] + [raiz + 24 + i for i in escala]
            for k in range(rng.integers(1, 4)):
                m = int(rng.choice(tons))
                f.colocar("sinos", nota_sino(m, 3.5, 1.1), t0 + rng.integers(0, 8) * 0.5 * beat, pan=rng.uniform(-0.9, 0.9),
                          ganho=rng.uniform(0.35, 0.7))
        # melodia sussurrada (flauta grave) nas seções B
        if 8 <= c < 16 and c % 2 == 0:
            grau = [2, 4, 3, 1, 2, 0, -1, 1][(c - 8) // 2 % 8 if False else (c // 2) % 8]
            m = escala_nota(escala, grau, raiz + 24)
            f.colocar("flauta", nota_flauta(m, 5 * beat, rng, 4.5), t0 + beat, pan=0.25, ganho=0.55)
    f.filtrar("pad", lambda b: lp(b, 1800, 2))
    f.reverb_estereo("pad", 0.6, 4.0, 3500)
    f.reverb_estereo("sinos", 0.9, 3.5, 5000)
    f.eco_ping_pong("sinos", beat * 0.75, 0.55, 5, 3000)
    f.reverb_estereo("flauta", 0.7, 3.0, 4000)
    f.reverb_estereo("vento", 0.5, 3.0, 3000)
    m = f.mixar({"pad": 0.9, "sub": 0.9, "pulso": 0.8, "vento": 0.8, "sinos": 0.9, "flauta": 0.8})
    return finalizar_musica(f.dobrar(m), -4.5)


def musica_mundo(noite: bool = False):
    bpm = 96.0
    compassos = 32
    beat = 60.0 / bpm
    dur = compassos * 4 * beat
    rng = rng_de("musica_mundo_noite" if noite else "musica_mundo")
    f = Faixa(dur, 4.0, rng)
    # Dó lídio: C | G | Am7 | Fmaj7#11 (1 compasso cada)
    ciclo = [(48, "M"), (43, "M"), (45, "m7"), (41, "M7")]
    escala = [0, 2, 4, 6, 7, 9, 11]  # lídio
    tema = [(4, 1.0), (2, 0.5), (4, 0.5), (5, 1.5), (4, 0.5), (2, 2.0)]  # graus e duração (em tempos)
    for c in range(compassos):
        raiz, tipo = ciclo[c % 4]
        t0 = c * 4 * beat
        secao = c // 8  # 0 A, 1 B, 2 C, 3 A'
        notas = acorde(raiz + (0 if noite else 12), tipo)
        if c % 2 == 0 or True:
            for m in notas:
                f.colocar("pad", nota_pad(m, 4 * beat, rng, 0.6, 0.9, 1800), t0, pan=rng.uniform(-0.6, 0.6))
        # arpejo de colcheias
        padrao = [0, 1, 2, 1, 3 if len(notas) > 3 else 2, 2, 1, 2]
        for i, g in enumerate(padrao):
            if noite and i % 2 == 1:
                continue
            m = notas[g % len(notas)] + (12 if i % 4 == 3 else 0) + (12 if noite else 12)
            f.colocar("arpejo", nota_pluck(m, 0.9, 0.9, 0.35), t0 + i * 0.5 * beat, pan=-0.4 + 0.8 * (i % 2),
                      ganho=0.55 + 0.1 * (i % 2 == 0))
        # baixo: raiz no 1, quinta no 3
        f.colocar("baixo", nota_baixo(raiz - 12, 1.8 * beat, 420, 1.3), t0, 0.0, 0.9)
        f.colocar("baixo", nota_baixo(raiz - 12 + 7, 1.4 * beat, 420, 1.3), t0 + 2 * beat, 0.0, 0.7)
        if secao in (1, 3, 2) and not noite:
            f.colocar("perc", kick(rng, 0.7) * 0.7, t0, 0.0)
            f.colocar("perc", kick(rng, 0.6) * 0.55, t0 + 2.5 * beat, 0.0)
            f.colocar("perc", caixa(rng) * 0.45, t0 + 1 * beat, 0.1)
            f.colocar("perc", caixa(rng) * 0.45, t0 + 3 * beat, 0.1)
            for i in range(8):
                f.colocar("perc", chocalho(rng), t0 + i * 0.5 * beat, pan=0.5 if i % 2 else -0.3, ganho=0.5)
        elif secao == 0 and c % 2 == 1 and not noite:
            f.colocar("perc", chocalho(rng), t0 + 3.5 * beat, 0.3, 0.7)
        # melodia (flauta) nas seções B e C
        if noite and c % 2 == 0:
            f.colocar("sinos", nota_sino(escala_nota(escala, 3 + (c // 2) % 5, 60), 3.0, 1.0), t0 + beat, pan=rng.uniform(-0.8, 0.8), ganho=0.5)
        if secao in (1, 2) and c % 4 in (0, 2) and not noite:
            tt = t0
            for g, d in tema:
                grau = g + (2 if secao == 2 and c % 4 == 2 else 0) + (3 if raiz == 41 else 0)
                m = escala_nota(escala, grau, 60)
                f.colocar("flauta", nota_flauta(m, d * beat * 0.95, rng, 5.2), tt, pan=0.15)
                tt += d * beat
        if secao == 2 and c % 4 == 3 and not noite:
            f.colocar("sinos", nota_sino(escala_nota(escala, 8, 60), 2.5, 0.9), t0 + 2 * beat, pan=0.6, ganho=0.5)
    f.filtrar("pad", lambda b: lp(b, 2500, 2))
    f.reverb_estereo("pad", 0.45, 2.4)
    f.reverb_estereo("arpejo", 0.35, 1.6)
    f.eco_ping_pong("arpejo", beat * 0.75, 0.35, 3, 3500, 0.5)
    f.reverb_estereo("flauta", 0.5, 2.2)
    f.reverb_estereo("sinos", 0.6, 2.5)
    m = f.mixar({"pad": 0.8, "arpejo": 0.85, "baixo": 0.9, "perc": 0.85, "flauta": 0.85, "sinos": 0.7})
    return finalizar_musica(f.dobrar(m), -4.5)


def musica_luta():
    bpm = 130.0
    compassos = 40
    beat = 60.0 / bpm
    dur = compassos * 4 * beat
    rng = rng_de("musica_luta")
    f = Faixa(dur, 3.0, rng)
    # Mi menor: Em | C | G | D (1 compasso cada)
    ciclo = [(40, "m"), (36, "M"), (43, "M"), (38, "M")]
    pent = [0, 3, 5, 7, 10]  # pentatônica menor
    motivo = [(7, 0.5), (7, 0.5), (10, 0.5), (12, 0.5), (10, 1.0), (7, 0.5), (5, 0.5), (7, 1.0), (3, 1.0)]
    # seções por compasso: 0 intro (4), 1 A (8), 2 B (8), 3 quebra (4), 4 A' (8), 5 B' (8)
    secoes = [0] * 4 + [1] * 8 + [2] * 8 + [3] * 4 + [4] * 8 + [5] * 8
    for c in range(compassos):
        raiz, tipo = ciclo[c % 4]
        s = secoes[c]
        t0 = c * 4 * beat
        passo16 = beat / 4
        tons = acorde(raiz + 24, tipo)
        # bateria
        if s != 3:
            for i in range(4):
                f.colocar("bateria", kick(rng, 1.0), t0 + i * beat, 0.0, 1.0)
            f.colocar("bateria", caixa(rng), t0 + 1 * beat, 0.0, 0.9)
            f.colocar("bateria", caixa(rng), t0 + 3 * beat, 0.0, 0.9)
        else:
            f.colocar("bateria", kick(rng, 0.8), t0, 0.0, 0.8)
            if c == compassos - 0 or c % 4 == 3:
                for i in range(8):
                    f.colocar("bateria", caixa(rng), t0 + (2 + i * 0.25) * beat, 0.0, 0.3 + 0.08 * i)
        if s >= 1 and s != 3:
            for i in range(8):
                f.colocar("bateria", chimbal(rng), t0 + (i + 0.5) * 0.5 * beat, 0.3, 0.8)
            f.colocar("bateria", chimbal(rng, True), t0 + 1.75 * beat, -0.3, 0.7)
        if s in (2, 5):
            for i in range(16):
                f.colocar("bateria", chimbal(rng), t0 + i * passo16, 0.3, 0.35)
            f.colocar("bateria", tambor(rng, 110), t0 + 3.5 * beat, -0.3, 0.6)
        # baixo pulsante em colcheias
        if s != 3:
            for i in range(8):
                m = raiz - 12 + (12 if i in (3, 7) and s >= 2 else 0)
                f.colocar("baixo", nota_baixo(m, 0.42 * beat, 650, 2.5), t0 + i * 0.5 * beat, 0.0, 1.0 if i % 2 == 0 else 0.7)
        else:
            f.colocar("baixo", nota_baixo(raiz - 12, 3.6 * beat, 300, 1.5), t0, 0.0, 0.9)
        # acordes cortados (stabs) fora do tempo
        if s in (1, 2, 4, 5):
            for pos in (0.0, 1.5, 2.0 if s in (2, 5) else 2.5):
                for m in acorde(raiz + 12, tipo):
                    f.colocar("stab", nota_stab(m, 0.3 * beat), t0 + pos * beat, pan=0.4, ganho=0.35)
        # pad na quebra
        if s == 3:
            for m in acorde(raiz + 12, tipo):
                f.colocar("pad", nota_pad(m, 4 * beat, rng, 0.8, 0.5, 2200), t0, pan=rng.uniform(-0.5, 0.5))
            sob = varredura(ruido(N(4 * beat), rng), "band", 300, 7000, 0.8) * contorno(N(4 * beat), 0.95, 0.1) * 0.3
            f.colocar("sob", sob, t0, 0.0)
        # arpejo de semicolcheias (lead)
        if s in (1, 4, 2, 5):
            ordem = [0, 1, 2, 1, 0, 1, 2, 3 % len(tons)] * 2
            for i in range(16):
                m = tons[ordem[i] % len(tons)] + (12 if s in (2, 5) and i % 4 == 2 else 0)
                f.colocar("arp", nota_lead(m, 0.9 * passo16 * 2, 4200), t0 + i * passo16, pan=-0.35 + 0.7 * ((i // 2) % 2),
                          ganho=0.4 if s in (1, 4) else 0.5)
        # melodia sobre o arpejo, seções B
        if s in (2, 5) and c % 2 == 0:
            tt = t0
            for iv, d in motivo:
                m = 64 + iv + (2 if (c // 2) % 2 == 1 and iv > 7 else 0)
                f.colocar("melodia", nota_lead(m, d * beat * 0.9, 5000), tt, pan=0.1, ganho=0.7)
                tt += d * beat
        if s == 3 and c % 4 == 0:
            f.colocar("bateria", timpano(rng, 80), t0, 0.0, 0.9)
    f.filtrar("pad", lambda b: lp(b, 2500, 2))
    f.reverb_estereo("pad", 0.4, 1.5)
    f.reverb_estereo("arp", 0.3, 1.0)
    f.eco_ping_pong("arp", beat * 0.75, 0.4, 4, 3500, 0.6)
    f.reverb_estereo("melodia", 0.35, 1.2)
    f.eco_ping_pong("melodia", beat * 0.75, 0.35, 3, 3200, 0.5)
    f.reverb_estereo("stab", 0.25, 0.8)
    f.reverb_estereo("bateria", 0.12, 0.5)
    m = f.mixar({"bateria": 1.0, "baixo": 0.85, "stab": 0.8, "arp": 0.8, "melodia": 0.85, "pad": 0.8, "sob": 0.8})
    return finalizar_musica(f.dobrar(m), -5.0)


def vinheta(nome: str, bpm: float, notas, tipo_nota: str, pad_acordes, final_rt60: float, tam: float):
    """Vinheta sem laço: lista de (compasso-em-tempos, grau-MIDI, duração-em-tempos)."""
    beat = 60.0 / bpm
    rng = rng_de(nome)
    f = Faixa(tam, 0.01, rng)
    f.n = N(tam)
    f.n_laco = f.n
    for t, m, d in notas:
        if tipo_nota == "fanfarra":
            corpo = somar(nota_stab(m, d * beat, 3500) * 1.2, nota_sino(m + 12, d * beat + 0.8, 0.5) * 0.6,
                          n=N(d * beat + 0.8))
        else:
            corpo = somar(nota_pad(m, d * beat, rng, 0.05, 0.6, 1600) * 1.3, nota_sino(m + 12, d * beat + 1.0, 0.7) * 0.5,
                          n=N(d * beat + 1.2))
        f.colocar("lead", corpo, t * beat, pan=0.1)
    for t, ms, d in pad_acordes:
        for m in ms:
            f.colocar("pad", nota_pad(m, d * beat, rng, 0.15, 1.0, 2200), t * beat, pan=rng.uniform(-0.5, 0.5))
        f.colocar("baixo", nota_baixo(ms[0] - 12, d * beat, 350, 1.4), t * beat, 0.0, 0.9)
    if tipo_nota == "fanfarra":
        for t in (0, 1, 2, 3, 4, 5, 6):
            f.colocar("perc", kick(rng, 0.9), t * beat, 0.0, 0.8)
        f.colocar("perc", timpano(rng, 98), 8 * beat, 0.0, 1.0)
    f.filtrar("pad", lambda b: lp(b, 2500, 2))
    f.reverb_estereo("lead", 0.6, final_rt60)
    f.reverb_estereo("pad", 0.5, final_rt60)
    m = f.mixar({"lead": 0.9, "pad": 0.8, "baixo": 0.9, "perc": 0.8})
    m = finalizar_musica(m, -4.5, True)
    fade = N(0.6)
    m[:, -fade:] *= np.linspace(1, 0, fade)
    m[:, :N(0.004)] *= np.linspace(0, 1, N(0.004))
    return m


def musica_vitoria():
    bpm = 120.0
    c, e, g = 60, 64, 67
    notas = [(0, c + 12, 0.5), (0.5, e + 12, 0.5), (1, g + 12, 0.5), (1.5, c + 24, 1.0), (2.5, g + 12, 0.5),
             (3, c + 24, 0.5), (3.5, e + 24, 0.5), (4, g + 24, 0.75), (4.75, e + 24, 0.25), (5, c + 24, 3.0)]
    acordes = [(0, [48, 55, 60, 64], 2), (2, [53, 60, 65, 69], 2), (4, [55, 59, 62, 67], 1), (5, [48, 55, 60, 64, 67], 3.5)]
    return vinheta("musica_vitoria", bpm, notas, "fanfarra", acordes, 1.8, 11.0)


def musica_derrota():
    bpm = 66.0
    notas = [(0, 69, 1.5), (1.5, 67, 1.5), (3, 65, 1.5), (4.5, 64, 4.0)]
    acordes = [(0, [45, 52, 57, 60], 3), (3, [41, 48, 53, 57], 3), (6, [40, 47, 52, 56], 4)]
    return vinheta("musica_derrota", bpm, notas, "lamento", acordes, 2.5, 12.0)


MUSICAS = {"musica_salao": musica_salao, "musica_mundo": musica_mundo, "musica_mundo_noite": lambda: musica_mundo(True), "musica_luta": musica_luta,
           "musica_vitoria": musica_vitoria, "musica_derrota": musica_derrota}
MUSICAS_LACO = {"musica_salao", "musica_mundo", "musica_mundo_noite", "musica_luta"}


def gerar_musicas():
    for nome, fn in MUSICAS.items():
        m = fn()
        gravar_ogg(nome, m)
        print(f"{nome}: {m.shape[1] / SR:.1f} s")


# ---------------------------------------------------------------------------------------------------------------
# Tabela de sons do jogo (dados/ajustes/som.tres)
# ---------------------------------------------------------------------------------------------------------------

DB_CATEGORIA = {"interface": -4.0, "passos": -2.0, "exploracao": -3.0, "luta": -3.0, "skill": -4.0, "ambiente": -3.0}
TOM_CATEGORIA = {"interface": 0.0, "passos": 1.2, "exploracao": 0.6, "luta": 1.0, "skill": 0.0, "ambiente": 0.0}


def escrever_tabela():
    cat = montar_catalogo()
    subs, refs = [], []
    for id_, e in cat.items():
        if e.get("sup"):
            arquivos = [f"res://audio/sfx/{id_}_{v}.wav" for v in range(1, 5)]
        else:
            arquivos = [f"res://audio/sfx/{id_}.wav"]
        ar = ", ".join(f'"{a}"' for a in arquivos)
        tom = TOM_CATEGORIA[e["categoria"]] if not id_.startswith(("lancar_", "impacto_")) else 0.8
        vol = e["vol"] if e.get("vol") is not None else DB_CATEGORIA[e["categoria"]]
        subs.append(
            f'[sub_resource type="Resource" id="e_{id_}"]\nscript = ExtResource("2")\nid = &"{id_}"\n'
            f'arquivos = PackedStringArray({ar})\nvolume_db = {vol}\nvariacao_tom = {tom}\nvariacao_volume_db = 1.0\n'
            f'barramento = &"{e["bus"]}"\nintervalo_min = {e["intervalo"]}\nprioridade = {e["prio"]}\n'
            f'laco = {"true" if e["laco"] else "false"}\n')
        refs.append(f'SubResource("e_{id_}")')
    for nome in MUSICAS:
        laco = nome in MUSICAS_LACO
        subs.append(
            f'[sub_resource type="Resource" id="e_{nome}"]\nscript = ExtResource("2")\nid = &"{nome}"\n'
            f'arquivos = PackedStringArray("res://audio/musica/{nome}.ogg")\nvolume_db = -6.0\nvariacao_tom = 0.0\n'
            f'variacao_volume_db = 0.0\nbarramento = &"Musica"\nintervalo_min = 0.0\nprioridade = 0\n'
            f'laco = {"true" if laco else "false"}\n')
        refs.append(f'SubResource("e_{nome}")')
    texto = (f'[gd_resource type="Resource" script_class="AjustesSom" load_steps={len(subs) + 3} format=3]\n\n'
             '[ext_resource type="Script" path="res://scripts/recursos/ajustes_som.gd" id="1"]\n'
             '[ext_resource type="Script" path="res://scripts/recursos/entrada_som.gd" id="2"]\n\n'
             + "\n".join(subs) + "\n[resource]\nscript = ExtResource(\"1\")\n"
             + 'entradas = Array[ExtResource("2")]([' + ", ".join(refs) + "])\n")
    destino = PROTOTIPO / "dados" / "ajustes" / "som.tres"
    destino.write_text(texto, encoding="utf-8", newline="\n")
    print(f"tabela gravada em {destino} ({len(refs)} entradas)")


# ---------------------------------------------------------------------------------------------------------------
# Conferência
# ---------------------------------------------------------------------------------------------------------------

def ler_audio(caminho: Path):
    if caminho.suffix == ".wav":
        sr, d = wavfile.read(caminho)
        d = d.astype(np.float64) / 32768.0
        return sr, (d if d.ndim == 1 else d.T)
    r = subprocess.run([achar_ffmpeg(), "-loglevel", "error", "-i", str(caminho), "-f", "f32le", "-ac", "2",
                        "-ar", str(SR), "-"], capture_output=True, check=True)
    d = np.frombuffer(r.stdout, dtype="<f4").astype(np.float64).reshape(-1, 2).T
    return SR, d


def medir(caminho: Path) -> dict:
    sr, d = ler_audio(caminho)
    mono = d if d.ndim == 1 else d.mean(axis=0)
    pico = float(np.max(np.abs(d)))
    rms = float(np.sqrt(np.mean(d ** 2)))
    ativo = mono[np.abs(mono) > 0.1 * max(pico, 1e-9)]
    rms_ativo = float(np.sqrt(np.mean(ativo ** 2))) if len(ativo) else 0.0
    acima = np.where(np.abs(mono) > db(-40))[0]
    silencio_ini = float(acima[0] / sr * 1000) if len(acima) else float("nan")
    fim = float(np.max(np.abs(d[..., -2:])))
    # descontinuidade na emenda: salto entre a última e a primeira amostra, contra o salto típico do sinal
    dif = np.abs(np.diff(mono))
    tipico = float(np.percentile(dif, 95)) or 1e-9
    emenda = float(np.max(np.abs(d[..., 0] - d[..., -1])))
    return {
        "arquivo": caminho.name, "duracao": mono.shape[0] / sr, "pico_db": 20 * np.log10(max(pico, 1e-9)),
        "rms_db": 20 * np.log10(max(rms, 1e-9)), "rms_ativo_db": 20 * np.log10(max(rms_ativo, 1e-9)),
        "silencio_ini_ms": silencio_ini, "fim_abs": fim, "emenda": emenda, "emenda_razao": emenda / tipico,
        "canais": 1 if d.ndim == 1 else d.shape[0],
    }


def conferir(relatorio: str = None):
    cat = montar_catalogo()
    linhas, problemas = [], []
    laco_ids = {i for i, e in cat.items() if e["laco"]}
    for caminho in sorted(PASTA_SFX.glob("*.wav")):
        m = medir(caminho)
        m["tipo"] = "sfx"
        base = caminho.stem
        id_ = base.rsplit("_", 1)[0] if base.rsplit("_", 1)[-1].isdigit() and base.startswith("passo_") else base
        e = cat.get(id_)
        m["id"] = id_
        m["onde"] = e["onde"] if e else "(sem catálogo)"
        m["sinal"] = e["sinal"] if e else ""
        m["laco"] = id_ in laco_ids
        linhas.append(m)
    for caminho in sorted(PASTA_MUSICA.glob("*.ogg")):
        m = medir(caminho)
        m["tipo"] = "musica"
        m["id"] = caminho.stem
        m["laco"] = caminho.stem in MUSICAS_LACO
        m["onde"] = {"musica_salao": "Salão", "musica_mundo": "Mundo (dia)", "musica_mundo_noite": "Mundo (noite)", "musica_luta": "Luta",
                     "musica_vitoria": "Resultado: vitória (vinheta, sem laço)",
                     "musica_derrota": "Resultado: derrota (vinheta, sem laço)"}.get(caminho.stem, "")
        m["sinal"] = {"musica_salao": "Fluxo.cena_trocada(salao)", "musica_mundo": "Fluxo.cena_trocada(regiao)", "musica_mundo_noite": "RelogioMundo.periodo_mudou (noite)",
                      "musica_luta": "Fluxo.cena_trocada(luta) e SomLuta", "musica_vitoria": "Fluxo.luta_terminou (vitória)",
                      "musica_derrota": "Fluxo.luta_terminou (derrota)"}.get(caminho.stem, "")
        linhas.append(m)
    for m in linhas:
        if m["pico_db"] > -1.0:
            problemas.append(f"{m['arquivo']}: pico {m['pico_db']:.2f} dBFS acima de -1")
        if m["fim_abs"] > 0.004 and not m["laco"]:
            problemas.append(f"{m['arquivo']}: fim não zerado ({m['fim_abs']:.4f})")
        if m["tipo"] == "sfx" and m["silencio_ini_ms"] > 40 and not m["id"].startswith(("lancar_area", "no_entrar", "ui_lutar", "aviso_golpe", "ui_deck_entra")):
            problemas.append(f"{m['arquivo']}: silêncio inicial de {m['silencio_ini_ms']:.0f} ms")
        if m["laco"] and m["emenda_razao"] > 4.0:
            problemas.append(f"{m['arquivo']}: emenda do laço com salto {m['emenda']:.4f} ({m['emenda_razao']:.1f}x o típico)")
    print(f"{len(linhas)} arquivos medidos; {len(problemas)} fora do alvo")
    for p in problemas:
        print("  FORA:", p)
    for m in linhas:
        print(f"{m['arquivo']:<38} {m['duracao']:6.2f}s pico {m['pico_db']:6.2f} rms {m['rms_ativo_db']:6.2f} "
              f"ini {m['silencio_ini_ms']:5.1f}ms emenda {m['emenda_razao']:5.2f}x")
    if relatorio:
        escrever_relatorio(Path(relatorio) if Path(relatorio).is_absolute() else RAIZ / relatorio, linhas, problemas)
    return problemas


def escrever_relatorio(destino: Path, linhas, problemas):
    sfx = [m for m in linhas if m["tipo"] == "sfx"]
    mus = [m for m in linhas if m["tipo"] == "musica"]
    out = ["# Som: medições e mapa de sons (2026-11-22)", "",
           "Gerado por `prototipo/ferramentas/gerar_sons.py --conferir --relatorio ...`. Todos os sons são **provisórios, ",
           "sintetizados por código**; trocar um é substituir o arquivo em `prototipo/audio/`.", "",
           "## O que ninguém ouviu", "",
           "- **Nenhum som foi ouvido por pessoa alguma.** Só foram medidos forma de onda, pico, RMS, duração, silêncio inicial e emenda do laço.",
           "- Não se sabe se os timbres soam agradáveis, se os elementos (brasa, maré, pedra, tempestade) são reconhecíveis,",
           "  se a música cansa no laço, nem se o volume relativo entre música, efeitos e interface está bom no alto-falante.",
           "- A ligação com o jogo foi testada em modo `--headless` (driver de áudio falso): os sons são disparados e carregam,",
           "  mas ninguém conferiu o momento exato ou a espacialização 3D em partida real.",
           "- Os passos do MundoTeralume usam `superficie_em`; no Salão (pedra) e na Região cinza vale a adivinhação pelo nome do chão.",
           "- Ambiente por clima/período (chuva, vento com areia, calor, névoa, dia, noite, mar, lava): ninguém ouviu, nem a",
           "  transição de 3 s entre camadas, nem se a camada da noite sobre a chuva fica coerente. Pássaros, grilos e coruja são sintéticos.",
           "- A música noturna do mundo é a mesma base mais esparsa e grave; ninguém ouviu se parece a mesma canção.",
           "- Viradas (período, clima, descanso no Nó) e o auge da criatura: testados só por ids e ligações em `--headless`.",
           "- O som de carta entra/sai do deck depende dos sinais novos de `tela_pasta.gd` e `treino_config.gd`; a Pasta só emite no mover",
           "  uma carta (Sugerir e Limpar não emitem).", "",
           "## Pico acima de -1 dBFS ou outros fora do alvo", ""]
    out += [f"- {p}" for p in problemas] if problemas else ["Nenhum arquivo fora do alvo (pico <= -1 dBFS, fim zerado, início sem silêncio longo, emenda dos laços ok)."]
    out += ["", f"## Músicas ({len(mus)})", "",
            "| id | arquivo | duração (s) | pico (dBFS) | RMS (dBFS) | laço | emenda (salto) | onde toca | sinal |",
            "|---|---|---:|---:|---:|---|---:|---|---|"]
    for m in mus:
        out.append(f"| {m['id']} | {m['arquivo']} | {m['duracao']:.1f} | {m['pico_db']:.2f} | {m['rms_db']:.1f} | "
                   f"{'sim' if m['laco'] else 'não'} | {m['emenda']:.4f} ({m['emenda_razao']:.1f}x) | {m['onde']} | {m['sinal']} |")
    out += ["", f"## Efeitos ({len(sfx)} arquivos)", "",
            "| id | arquivo | duração (s) | pico (dBFS) | RMS ativo (dBFS) | início (ms) | onde toca | sinal |",
            "|---|---|---:|---:|---:|---:|---|---|"]
    for m in sfx:
        out.append(f"| {m['id']} | {m['arquivo']} | {m['duracao']:.2f} | {m['pico_db']:.2f} | {m['rms_ativo_db']:.1f} | "
                   f"{m['silencio_ini_ms']:.1f} | {m['onde']} | {m['sinal']} |")
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print("relatório em", destino)


def main():
    ap = argparse.ArgumentParser(description="Gera os sons provisórios do jogo.")
    ap.add_argument("--so-sfx", action="store_true")
    ap.add_argument("--so-musica", action="store_true")
    ap.add_argument("--tabela", action="store_true", help="regrava dados/ajustes/som.tres com os volumes padrão")
    ap.add_argument("--conferir", action="store_true", help="só mede os arquivos existentes")
    ap.add_argument("--relatorio", help="com --conferir: grava o relatório markdown neste caminho")
    a = ap.parse_args()
    if a.conferir:
        sys.exit(1 if conferir(a.relatorio) else 0)
    if a.tabela:
        escrever_tabela()
        return
    if not a.so_musica:
        gerar_sfx()
    if not a.so_sfx:
        gerar_musicas()


if __name__ == "__main__":
    main()
