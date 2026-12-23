#!/usr/bin/env python3
"""Gera as artes usadas pelo app (assets/game) a partir dos originais.

Inimigos: remove o fundo cinza, recorta na silhueta e reduz.
Cenários: apenas reduz. Os originais nunca são alterados.

Uso: pip install opencv-python-headless numpy && python3 tool/prepare_assets.py
"""
from multiprocessing import Pool
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parent.parent / "assets"
OUT = ROOT / "game"
ENEMY_HEIGHT = 900
SCENE_WIDTH = 1600

# Menor vão interno (fração da imagem) tratado como fundo. O batedor tem uma
# lâmina cinza lisa que seria furada com o valor padrão.
MIN_HOLE = 0.00008
MIN_HOLE_BY_ENEMY = {"goblin-batedor": 0.0004}

ENEMIES = {
    "globlins/globlin-batetor": "goblin-batedor",
    "globlins/goblin-guerreiro": "goblin-guerreiro",
    "globlins/goblin-boss": "goblin-chefe",
    "globlins/goblin-alquimista": "goblin-alquimista",
    "globlins/goblin-arqueiro": "goblin-arqueiro",
    "globlins/goblin-berserker": "goblin-berserker",
    "globlins/goblin-dardo": "goblin-dardo",
    "globlins/goblin-tank": "goblin-tank",
    "skeletons/esqueleto-soldado": "esqueleto-soldado",
    "skeletons/esqueleto-arqueiro": "esqueleto-arqueiro",
    "skeletons/esqueleto-mago": "esqueleto-mago",
    "skeletons/esqueleto-boss": "esqueleto-boss",
    "slimes/slime-comum": "slime-comum",
    "slimes/slime-duplo": "slime-duplo",
    "slimes/slime-espinhos": "slime-espinhos",
    "slimes/slime-rei": "slime-rei",
}
SCENES = {
    "globlins/caverna-goblins": "caverna-goblins",
    "globlins/sala-goblin-boss": "sala-goblin-boss",
    "skeletons/caverna-esqueleto": "cripta-esqueletos",
    "skeletons/sala-esqueleto-boss": "sala-esqueleto-boss",
    "slimes/caverna-slimes": "caverna-slimes",
    "slimes/sala-slime-boss": "sala-slime-boss",
    "Gemini_Generated_Image_w0yca4w0yca4w0yc": "cavaleiro-flexao",
}


def read(name):
    return cv2.imread(str(ROOT / f"{name}.png"), cv2.IMREAD_COLOR)


def cutout(bgr, min_hole):
    h, w = bgr.shape[:2]
    img = bgr.astype(np.float32)
    # O fundo tem um leve degradê: ajusta um plano por canal usando as bordas.
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    border = np.zeros((h, w), bool)
    m = h // 25
    border[:m], border[:, :m], border[:, -m:] = True, True, True
    terms = [np.ones_like(xs), xs / w, ys / h, (xs / w) ** 2, (ys / h) ** 2]
    a = np.stack([t[border] for t in terms], 1)
    coef, *_ = np.linalg.lstsq(a, img[border], rcond=None)
    bg = sum(t[..., None] * c for t, c in zip(terms, coef))

    dist = np.abs(cv2.GaussianBlur(img, (3, 3), 0) - bg).max(2)
    flat = (dist < 14).astype(np.uint8)
    # Fundo = região lisa ligada à borda, ou vão interno grande e liso.
    n, labels, stats, _ = cv2.connectedComponentsWithStats(flat, connectivity=4)
    edge = set(np.unique(np.r_[labels[0], labels[:, 0], labels[:, -1]]))
    background = np.zeros((h, w), bool)
    for i in range(1, n):
        area = stats[i, cv2.CC_STAT_AREA]
        if i in edge or area > h * w * min_hole:
            background |= labels == i

    # Só o maior objeto fica (descarta a marca d'água e sujeiras soltas).
    fg = cv2.morphologyEx((~background).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, labels, stats, _ = cv2.connectedComponentsWithStats(fg)
    keep = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    fg = (labels == keep).astype(np.uint8)

    # Come a franja cinza e suaviza a borda.
    alpha = cv2.erode(fg, np.ones((3, 3), np.uint8)).astype(np.float32)
    alpha = cv2.GaussianBlur(alpha, (5, 5), 0)
    a3 = np.clip(alpha, 0.05, 1)[..., None]
    color = np.clip((img - bg * (1 - a3)) / a3, 0, 255)
    x, y, cw, ch = cv2.boundingRect(fg)
    out = np.dstack([color, alpha * 255]).astype(np.uint8)
    return out[y : y + ch, x : x + cw]


def job(args):
    kind, src, dst = args
    img = read(src)
    if kind == "enemies":
        img = cutout(cv2.resize(img, None, fx=0.75, fy=0.75, interpolation=cv2.INTER_AREA),
                     MIN_HOLE_BY_ENEMY.get(dst, MIN_HOLE))
        scale = min(1, ENEMY_HEIGHT / img.shape[0])
    else:
        scale = min(1, SCENE_WIDTH / img.shape[1])
    img = cv2.resize(img, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    path = OUT / kind / f"{dst}.webp"
    path.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(path), img, [cv2.IMWRITE_WEBP_QUALITY, 85])
    return f"{path.relative_to(ROOT)}  {img.shape[1]}x{img.shape[0]}  {path.stat().st_size // 1024} KB"


if __name__ == "__main__":
    jobs = [("enemies", *i) for i in ENEMIES.items()] + [("scenes", *i) for i in SCENES.items()]
    with Pool(3) as pool:
        for line in pool.imap(job, jobs):
            print(line)
