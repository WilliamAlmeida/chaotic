"""Gera ui/kit_dourado/painel_verde.png: o painel_ouro.png com a moldura em esmeralda e o fundo levemente esverdeado
(rival vencido na tela Rivais; variação PainelVerde do tema). O desenho e as fatias são os mesmos do painel_ouro.

Uso: python prototipo/ferramentas/kit_dourado/gerar_painel_verde.py"""
from pathlib import Path
import numpy as np
from PIL import Image

PASTA = Path(__file__).resolve().parents[2] / "ui" / "kit_dourado"
MOLDURA = np.array([0.30, 1.12, 0.62])   # cor da moldura por unidade de brilho
FUNDO = np.array([0.32, 0.98, 0.66])      # idem, no fundo azul-noite

peca = np.asarray(Image.open(PASTA / "painel_ouro.png").convert("RGBA")).astype(np.float32) / 255.0
rgb, alfa = peca[..., :3], peca[..., 3:]
brilho = rgb.max(axis=2, keepdims=True)
# Dourado = vermelho bem acima do azul; o resto é o fundo.
ouro = np.clip((rgb[..., :1] - rgb[..., 2:3]) / 0.18, 0, 1)
luz = np.clip(brilho - 0.72, 0, 1) * 1.6  # os reflexos continuam claros
verde = np.clip(brilho * MOLDURA + luz, 0, 1) * ouro + np.clip(brilho * FUNDO, 0, 1) * (1 - ouro)
Image.fromarray((np.dstack([verde, alfa]) * 255 + 0.5).astype(np.uint8)).save(PASTA / "painel_verde.png")
