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
    **{
        f"portais/{name}-cenario": f"{name}-cenario"
        for name in ("matilha", "aranhas", "orcs", "bruxas", "golens", "cavaleiros", "dragao")
    },
}
# Folhas com quatro inimigos: em cima, embaixo, e o chefe por último. Os pedidos
# usados estão em docs/ARTES_DOS_PORTAIS.md.
SHEETS = {
    "portais/matilha": ("lobo-gelo", "lobo-cristal", "lobo-cacador", "lobo-alfa"),
    "portais/aranhas": ("aranha-caverna", "aranha-veneno", "aranha-couraca", "aranha-rainha"),
    "portais/orcs": ("orc-aprendiz", "orc-guerreiro", "orc-fundidor", "orc-senhor"),
    "portais/bruxas": ("sapo-pantano", "bruxa-pantano", "raiz-viva", "bruxa-ancia"),
    "portais/golens": ("golem-pedra", "golem-musgo", "golem-cristal", "golem-colosso"),
    "portais/cavaleiros": ("cavaleiro-caido", "lanceiro-caido", "cavaleiro-pesado", "rei-caido"),
    "portais/dragao": ("draco", "cultista-dragao", "guardiao-dourado", "dragao-anciao"),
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
    return cut(img, bg, (labels == keep).astype(np.uint8))


def cutout_sheet(bgr, gray):
    """Recorta uma folha de quatro. O fundo tem um degradê que muda no meio, e com
    [gray] os inimigos são da cor dele: só é fundo o vão liso de verdade."""
    h, w = bgr.shape[:2]
    img = bgr.astype(np.float32)
    blur = cv2.GaussianBlur(img, (3, 3), 0)
    mean = cv2.blur(img, (7, 7))
    rough = np.sqrt(np.maximum(cv2.blur(img * img, (7, 7)) - mean * mean, 0)).max(2)
    known = (rough < 2.5) & (np.ptp(mean, axis=2) < 10) & (np.abs(mean[..., 0] - 172) < 24)
    # Preenche o que falta com a média do fundo conhecido em volta.
    weight = cv2.GaussianBlur(known.astype(np.float32), (0, 0), 24)
    usual = img[known].mean(0)
    bg = np.dstack(
        [
            (cv2.GaussianBlur(img[..., c] * known, (0, 0), 24) + 0.01 * usual[c]) / (weight + 0.01)
            for c in range(3)
        ]
    )
    dist = np.abs(blur - bg).max(2)
    n, labels, stats, _ = cv2.connectedComponentsWithStats((dist < (9 if gray else 12)).astype(np.uint8), connectivity=4)
    edge = set(np.unique(np.r_[labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    background = np.zeros((h, w), bool)
    for i in range(1, n):
        area = stats[i, cv2.CC_STAT_AREA]
        inside = labels == i
        if i in edge or (
            area > 60 and known[inside].mean() > 0.12 if gray else area > 24
        ):
            background |= inside
    # O brilho em volta do fogo e da magia vira transparência aos poucos. O
    # contorno preto segura o resto.
    glow = background.astype(np.uint8)
    for _ in range(12):
        glow = cv2.dilate(glow, np.ones((3, 3), np.uint8)) & (dist < 55).astype(np.uint8) | glow
    soft = np.where((glow > 0) & ~background, np.clip(dist / 55, 0, 1), 1).astype(np.float32)
    return [cut(img, bg, part, soft) for part in quarters(~background)]


def quarters(fg):
    """Os quatro inimigos da folha, com o que flutua em volta de cada um."""
    h, w = fg.shape
    n, labels, stats, _ = cv2.connectedComponentsWithStats(fg.astype(np.uint8))
    parts = [np.zeros((h, w), np.uint8) for _ in range(4)]

    def split(mask, axis):
        """As duas metades. Quem se encosta é cortado na linha mais vazia."""
        size = mask.shape[1 - axis]
        lines = mask.sum(axis)
        line = size // 2
        share = lines[line:].sum() / lines.sum()
        if 0.1 < share < 0.9:
            start = size * 2 // 5
            line = start + int(np.argmin(lines[start : size * 3 // 5]))
        elif share > 0.5:
            line = 0
        else:
            line = size
        after = np.arange(size) >= line
        after = after[None, :] if axis == 0 else after[:, None]
        return mask & ~after, mask & after

    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] > 60:
            for row, half in enumerate(split(labels == i, 1)):
                if half.any():
                    for column, part in enumerate(split(half, 0)):
                        parts[row * 2 + column][part] = 1
    return parts


def cut(img, bg, fg, soft=1):
    # Come a franja cinza e suaviza a borda.
    alpha = cv2.erode(fg, np.ones((3, 3), np.uint8)).astype(np.float32)
    alpha = cv2.GaussianBlur(alpha, (5, 5), 0) * soft
    a3 = np.clip(alpha, 0.05, 1)[..., None]
    color = np.clip((img - bg * (1 - a3)) / a3, 0, 255)
    x, y, cw, ch = cv2.boundingRect(fg)
    out = np.dstack([color, alpha * 255]).astype(np.uint8)
    return out[y : y + ch, x : x + cw]


def save(kind, dst, img):
    path = OUT / kind / f"{dst}.webp"
    path.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(path), img, [cv2.IMWRITE_WEBP_QUALITY, 85])
    return f"{path.relative_to(ROOT)}  {img.shape[1]}x{img.shape[0]}  {path.stat().st_size // 1024} KB"


def job(args):
    kind, src, dst = args
    img = read(src)
    if kind == "sheets":
        return "\n".join(
            save("enemies", name, part)
            for name, part in zip(dst, cutout_sheet(img, src == "portais/matilha"))
        )
    if kind == "enemies":
        img = cutout(cv2.resize(img, None, fx=0.75, fy=0.75, interpolation=cv2.INTER_AREA),
                     MIN_HOLE_BY_ENEMY.get(dst, MIN_HOLE))
        scale = min(1, ENEMY_HEIGHT / img.shape[0])
    else:
        scale = min(1, SCENE_WIDTH / img.shape[1])
    img = cv2.resize(img, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    return save(kind, dst, img)


if __name__ == "__main__":
    jobs = [("enemies", *i) for i in ENEMIES.items()] + [("scenes", *i) for i in SCENES.items()]
    jobs += [("sheets", *i) for i in SHEETS.items()]
    with Pool(3) as pool:
        for line in pool.imap(job, jobs):
            print(line)
