#!/usr/bin/env python3
"""Gera as artes do mercado (assets/game/market) a partir de assets/market.

Uso: pip install numpy pillow scipy && python3 tool/prepare_market.py
"""
import numpy as np
from PIL import Image, ImageEnhance

from prepare_avatar import ASSETS, cut

SRC, OUT = ASSETS / "market", ASSETS / "game/market"


def read(name):
    return Image.open(SRC / f"{name}.jpg").convert("RGB")


def save(im, name, width):
    im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    im.save(OUT / f"{name}.webp", quality=84, method=6)


def cutout(im):
    """Tira o fundo verde e as sobras em volta."""
    c, alpha = cut(im)
    rgba = Image.fromarray((np.dstack([c, alpha]) * 255 + 0.5).astype("uint8"), "RGBA")
    return rgba.crop(rgba.getchannel("A").point(lambda v: 255 * (v > 20)).getbbox())


if __name__ == "__main__":
    for scene in ("rua", "barraca"):
        save(read(scene), scene, 1080)
    save(cutout(read("mercador")), "mercador", 760)
    save(cutout(read("balcao").crop((0, 0, 2576, 1240))), "balcao", 1290)
    # Mais viva: aparece pequena, ao lado dos preços.
    coin = ImageEnhance.Brightness(read("moeda")).enhance(1.35)
    save(cutout(coin), "moeda", 96)
