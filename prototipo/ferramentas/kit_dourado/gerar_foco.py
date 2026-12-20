"""Gera o foco de cada moldura do kit dourado (ui/kit_dourado/<nome>_foco.png): um anel com brilho que segue o
contorno exato da peça (inclusive os losangos das pontas), em vez do retângulo do StyleBoxFlat.

Uso: python prototipo/ferramentas/kit_dourado/gerar_foco.py
O anel é branco: a cor (ciano, vermelho claro, ouro) vem da modulação no ConstrutorTema. FOLGA px em volta da peça
(o tema usa o mesmo valor em expand_margin e soma nas fatias)."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

FOLGA = 8
PECAS = ["botao", "botao_secundario", "botao_perigo", "botao_ouro", "botao_lutar", "aba", "aba_sobre", "aba_ativa",
         "aba_trapezio", "aba_trapezio_ativa"]
PASTA = Path(__file__).resolve().parents[2] / "ui" / "kit_dourado"

for nome in PECAS:
    peca = Image.open(PASTA / f"{nome}.png").convert("RGBA")
    w, h = peca.size
    alfa = Image.new("L", (w + 2 * FOLGA, h + 2 * FOLGA), 0)
    alfa.paste(peca.getchannel("A"), (FOLGA, FOLGA))
    dentro = np.asarray(alfa).astype(np.float32) / 255.0
    borda = np.asarray(alfa.filter(ImageFilter.MaxFilter(5))).astype(np.float32) / 255.0   # 2 px para fora
    brilho = np.asarray(alfa.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255.0
    linha = np.clip(borda - dentro * 0.85, 0, 1)
    halo = np.clip(brilho - dentro, 0, 1) * 0.55
    a = np.clip(np.maximum(linha, halo), 0, 1)
    rgba = np.dstack([np.full_like(a, 255), np.full_like(a, 255), np.full_like(a, 255), a * 255]).astype(np.uint8)
    Image.fromarray(rgba).save(PASTA / f"{nome}_foco.png")
    print(nome, rgba.shape[1], rgba.shape[0])
