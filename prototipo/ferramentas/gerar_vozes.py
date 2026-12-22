#!/usr/bin/env python3
"""Vozes e bases sonoras das cenas de câmera (design/conteudo/historia-e-cenas.md).

  python prototipo/ferramentas/gerar_vozes.py --gravar [ids]   chama os serviços e guarda a voz crua
  python prototipo/ferramentas/gerar_vozes.py                  mixa as cruas e monta as bases das cenas
  python prototipo/ferramentas/gerar_vozes.py --conferir       transcreve o que foi mixado (Deepgram)

Crua: prototipo/audio/fontes_fish/vozes/<idioma>/ (pasta ignorada pelo Godot). Mixada: prototipo/audio/vozes/<idioma>/.
INGLÊS: preencher FALAS["en"] com os mesmos ids e rodar com --idioma=en; o jogo escolhe a pasta pelo idioma e cai no
português quando a fala não existe. A voz do Lume (Fish) fala inglês com o mesmo timbre; a do Vigia (Deepgram) precisa
de uma voz inglesa parecida.

CHAVES: lidas de ~/.claude/secrets/ (fishaudio.key e deepgram.key); nunca entram no repositório.
LICENÇA: o Lume usa o modelo gratuito do Fish Audio (s3-pro-free), liberado para teste e protótipo. Antes de vender o
jogo, pôr crédito na API e regravar com o modelo pago, conferindo os direitos da voz escolhida. As vozes da Deepgram
podem ter uso comercial, sem dizer que são de uma pessoa. Os trechos de audio/fontes_fish têm a mesma pendência (ver
importar_ambientes.py).
"""
import json
import os
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

import numpy as np
import scipy.io.wavfile as wav

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gerar_sons as g  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
FONTES = RAIZ / "audio" / "fontes_fish"
SR = g.SR
VOZ_LUME = "8d476990e4774722b020803945dc8679"  # pública, neutra, sem ser de famoso ou personagem
VOZ_VIGIA = {"pt": "flux-miguel-pt"}

FALAS = {
    "pt": {
        "lume_bosque_1": "Este é o Bosque Sussurrante. A Rede já soube o nome de cada árvore daqui.",
        "lume_bosque_2": "Hoje ela quase não lembra de nada... Nem de mim.",
        "lume_bosque_3": "Vem comigo, Leitor. Vamos ajudar ela a lembrar.",
        "lume_vigia_fim": "Ele olhou para mim como quem tenta lembrar um nome.",
        "vigia_1": "Eu vi você chegar pela Clareira. Daqui de cima vejo cada passo.",
        "vigia_2": "E esse brilho aí do seu lado... Faz tempo que a Rede não manda um Leitor.",
        "vigia_3": "Sou eu quem escolhe quem sobe até o Mestre das Marés.",
        "vigia_4": "Quando estiver pronto, me desafie no Salão. Chegue perto, se conseguir.",
    },
    "en": {},
}


def _chave(nome):
    return (Path.home() / ".claude" / "secrets" / nome).read_text().strip()


def _post(url, corpo, cab):
    r = urllib.request.Request(url, data=corpo, headers={"User-Agent": "game-audio-tool/1.0", **cab})
    with urllib.request.urlopen(r, timeout=120) as f:
        return f.read()


def gravar(idioma, ids):
    for id_, texto in FALAS[idioma].items():
        if ids and id_ not in ids:
            continue
        if id_.startswith("lume"):
            b = _post("https://api.fish.audio/v1/tts", json.dumps({
                "text": texto, "reference_id": VOZ_LUME, "format": "mp3", "mp3_bitrate": 192, "temperature": 0.7}).encode(),
                {"Authorization": "Bearer " + _chave("fishaudio.key"), "Content-Type": "application/json",
                 "model": "s3-pro-free"})
        else:
            b = _post(f"https://api.deepgram.com/v2/speak?model={VOZ_VIGIA[idioma]}&mip_opt_out=true",
                      json.dumps({"text": texto}).encode(),
                      {"Authorization": "Token " + _chave("deepgram.key"), "Content-Type": "application/json"})
        destino = FONTES / "vozes" / idioma / f"{id_}.mp3"
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.write_bytes(b)
        print("gravada", id_, len(b))


def conferir(idioma):
    for id_, texto in FALAS[idioma].items():
        b = _post("https://api.deepgram.com/v1/listen?model=nova-3&mip_opt_out=true&language="
                  + ("pt-BR" if idioma == "pt" else idioma),
                  (RAIZ / "audio" / "vozes" / idioma / f"{id_}.ogg").read_bytes(),
                  {"Authorization": "Token " + _chave("deepgram.key"), "Content-Type": "audio/ogg"})
        a = json.loads(b)["results"]["channels"][0]["alternatives"][0]
        limpo = lambda s: "".join(c for c in s.lower() if c.isalnum() or c == " ").split()
        print("ok     " if limpo(texto) == limpo(a["transcript"]) else "DIFERE ", id_, round(a["confidence"], 3),
              "" if limpo(texto) == limpo(a["transcript"]) else a["transcript"])


def ler(caminho, filtro="anull"):
    with tempfile.TemporaryDirectory() as tmp:
        s = Path(tmp) / "x.wav"
        subprocess.run([g.achar_ffmpeg(), "-v", "error", "-y", "-i", str(caminho), "-af", filtro, "-ac", "1", "-ar",
                        str(SR), str(s)], check=True)
        _, x = wav.read(s)
    return x.astype(np.float64) / 32768.0


def salvar(x, destino, lufs):
    """x: mono ou [n, 2]. Iguala o volume percebido e grava OGG."""
    destino.parent.mkdir(parents=True, exist_ok=True)
    x = x / max(1e-9, np.abs(x).max()) * 0.8
    with tempfile.TemporaryDirectory() as tmp:
        e = Path(tmp) / "x.wav"
        wav.write(e, SR, (x * 32767).astype(np.int16))
        subprocess.run([g.achar_ffmpeg(), "-v", "error", "-y", "-i", str(e), "-af", f"loudnorm=I={lufs}:TP=-2:LRA=9",
                        "-ar", str(SR), "-c:a", "libvorbis", "-q:a", "5", str(destino)], check=True)


def aparar(x, limiar=0.012, folga=0.05):
    v = np.nonzero(np.abs(x) > limiar)[0]
    f = int(folga * SR)
    return x[max(0, v[0] - f):v[-1] + f] if len(v) else x


def estereo(seco, molhado_e, molhado_d, molhado):
    n = max(len(seco), len(molhado_e), len(molhado_d))
    s = g.pad_to(seco, n)
    return np.stack([s + g.pad_to(molhado_e, n) * molhado, s + g.pad_to(molhado_d, n) * molhado], axis=1)


def so_cauda(x, semente, rt60, abafo, pre):
    rng = g.rng_de(semente)
    ir = g.resposta_impulso(rt60 * 1.3, rt60, rng, abafo, pre)
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    return g.norma_rms(y, np.sqrt(np.mean(x * x)))


def mixar_lume(crua):
    """Voz pequena e feita de luz: sobe 2,5 semitons junto com o corpo da voz (tempo igual), ganha ar, uma sombra uma
    oitava acima que só aparece na reverberação e uma cauda curta e clara. A voz seca fica na frente: tudo se entende."""
    r = 2 ** (2.5 / 12)
    x = aparar(ler(crua, f"aresample={SR},asetrate={int(SR * r)},aresample={SR},atempo={1 / r:.5f},"
                         "highpass=f=150,equalizer=f=3600:t=q:w=1:g=2.5,highshelf=f=8000:g=2"))
    alto = aparar(ler(crua, f"aresample={SR},asetrate={int(SR * r * 2)},aresample={SR},atempo=0.5,atempo={1 / r:.5f},"
                            "highpass=f=900,lowpass=f=9000"))
    alto = g.pad_to(alto, len(x))[:len(x)] * 0.35
    fonte = x + alto
    return estereo(x, so_cauda(fonte, "lume_e", 1.0, 7500.0, 0.018), so_cauda(fonte, "lume_d", 1.1, 7000.0, 0.026), 0.17)


def mixar_vigia(crua):
    """Ao ar livre: grave cheio e só um pouco de espaço."""
    x = aparar(ler(crua, "highpass=f=75,equalizer=f=180:t=q:w=1:g=2,equalizer=f=3000:t=q:w=1:g=1.5"))
    return estereo(x, so_cauda(x, "vigia_e", 0.5, 3500.0, 0.03), so_cauda(x, "vigia_d", 0.55, 3200.0, 0.037), 0.07)


def acorde(freqs, dur, ataque, solta, rng):
    n = g.N(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f in freqs:
        for d in (-0.0022, 0.0, 0.0025):
            fase = rng.random() * 2 * np.pi
            y += np.sin(2 * np.pi * f * (1 + d) * t + fase) + 0.22 * np.sin(4 * np.pi * f * (1 + d) * t + fase)
    env = np.minimum(1, t / ataque) * np.minimum(1, (dur - t) / solta)
    return g.norma_rms(y * env ** 1.5)


def por(base, x, em, ganho):
    i = g.N(em)
    fim = min(len(base), i + len(x))
    base[i:fim] += x[:fim - i] * ganho


def natureza(nome, dur, inicio, ganho, corte):
    x = ler(FONTES / nome)[g.N(inicio):]
    x = g.norma_rms(g.lp(g.pad_to(x, g.N(dur))[:g.N(dur)], corte, 2)) * ganho
    f = g.N(1.6)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    return x


def base_bosque(dur=17.0):
    """Chegada: folhas e pássaros, um acorde quente que abre devagar e sinos raros, como a Rede tentando lembrar."""
    rng = g.rng_de("cena_bosque")
    y = natureza("passaro3.mp3", dur, 1.0, 0.30, 9000) + natureza("vento2.mp3", dur, 2.0, 0.22, 1500)
    por(y, acorde([146.8, 220.0, 293.7, 370.0], 8.0, 3.0, 3.5, rng), 0.0, 0.34)
    por(y, acorde([123.5, 185.0, 293.7, 440.0], 6.5, 2.5, 3.0, rng), 5.2, 0.30)
    por(y, acorde([98.0, 196.0, 293.7, 493.9], 7.0, 2.5, 4.0, rng), 9.6, 0.36)
    for em, f, v in [(1.2, 1174.7, .5), (2.6, 880.0, .4), (5.9, 1480.0, .35), (7.1, 987.8, .3), (9.9, 1174.7, .5),
                     (10.4, 1480.0, .45), (10.9, 1760.0, .45), (12.4, 2349.3, .3)]:
        por(y, g.norma_rms(g.sino_fm(f, 2.6, 3.5, 1.2)), em, 0.24 * v)
    return estereo(y, so_cauda(y, "be", 1.8, 5000, .02), so_cauda(y, "bd", 1.9, 4800, .03), 0.35)


def base_encontro(dur=15.0):
    """Encontro com o Vigia: vento alto, um grave contido e duas notas de cobre."""
    rng = g.rng_de("cena_encontro")
    y = natureza("vento2.mp3", dur, 8.0, 0.34, 2200)
    por(y, acorde([73.4, 110.0, 146.8], 9.0, 2.0, 4.0, rng), 0.0, 0.42)
    por(y, acorde([82.4, 123.5, 196.0], 8.0, 2.5, 4.5, rng), 6.8, 0.36)
    for em, f, v in [(0.5, 293.7, .7), (1.5, 440.0, .5), (7.0, 246.9, .5), (8.1, 370.0, .4)]:
        por(y, g.norma_rms(g.sino_fm(f, 3.2, 1.41, 1.6)), em, 0.34 * v)
    return estereo(y, so_cauda(y, "ee", 1.4, 3500, .02), so_cauda(y, "ed", 1.5, 3300, .03), 0.3)


def main():
    idioma = next((a.split("=")[1] for a in sys.argv[1:] if a.startswith("--idioma=")), "pt")
    ids = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--gravar" in sys.argv:
        gravar(idioma, ids)
        return
    if "--conferir" in sys.argv:
        conferir(idioma)
        return
    for id_ in FALAS[idioma]:
        crua = FONTES / "vozes" / idioma / f"{id_}.mp3"
        salvar(mixar_lume(crua) if id_.startswith("lume") else mixar_vigia(crua),
               RAIZ / "audio" / "vozes" / idioma / f"{id_}.ogg", -17)
        print("mixada", id_)
    salvar(base_bosque(), RAIZ / "audio" / "sfx" / "cena_bosque.ogg", -24)
    salvar(base_encontro(), RAIZ / "audio" / "sfx" / "cena_encontro.ogg", -25)
    print("bases prontas")


if __name__ == "__main__":
    main()
