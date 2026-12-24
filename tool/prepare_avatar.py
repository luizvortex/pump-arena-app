#!/usr/bin/env python3
"""Separa as artes do avatar em camadas que o app pinta e combina.

Entrada: assets/avatar, com as imagens geradas sobre fundo verde, todas no mesmo
enquadramento. Saída: assets/game/avatar.

As camadas pintáveis guardam luz, não cor: vermelho é a sombra (até a cor
cheia), verde é o brilho (até o branco) e azul é o calor da meia sombra. O app
aplica a cor escolhida com uma matriz (veja avatar_layers.dart).

Uso: pip install numpy pillow scipy
     python3 tool/prepare_avatar.py
"""
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ASSETS = Path(__file__).resolve().parent.parent / "assets"
SRC = ASSETS / "avatar"
OUT = ASSETS / "game/avatar"
N = 1024
YY, XX = np.mgrid[:N, :N]

# Luz da pele e do cabelo cinza que vale como "cor cheia".
SKIN_REF, HAIR_REF, IRIS_REF = 0.596, 0.42, 0.24

FACES = {"oval": "avatar-base", "square": "rosto-a", "sharp": "rosto-b", "round": "rosto-c"}
EYES = {"steady": "avatar-base", "calm": "rosto-a", "narrow": "rosto-b", "bright": "rosto-c"}
MOUTHS = {"serious": "avatar-base", "neutral": "rosto-a", "smile": "rosto-b", "full": "rosto-c"}
HAIRS = {
    "spiky": "cabelo-repicado", "swept": "cabelo-de-lado", "undercut": "cabelo-topete",
    "buzz": "cabelo-raspado", "curly": "cabelo-cacheado", "afro": "cabelo-black-power",
    "bob": "cabelo-chanel", "long": "cabelo-longo", "ponytail": "cabelo-rabo-de-cavalo",
}
OUTFITS = {
    "jacket": "avatar-careca", "hoodie": "roupa-moletom",
    "armor": "roupa-armadura", "cloak": "roupa-manto", "tank": "corpo-regata",
}
BODIES = {
    "jacket": "corpo-base", "hoodie": "corpo-moletom",
    "armor": "corpo-armadura", "cloak": "corpo-manto", "tank": "corpo-regata",
}

# Versão feminina: mesmas posições, com nomes que começam por "f-".
F = "f-"
FACES |= {F + "oval": "fem-base", F + "square": "fem-rosto-a", F + "sharp": "fem-rosto-b", F + "round": "fem-rosto-c"}
EYES |= {F + "steady": "fem-base", F + "calm": "fem-rosto-a", F + "narrow": "fem-rosto-b", F + "bright": "fem-rosto-c"}
MOUTHS |= {F + "serious": "fem-base", F + "neutral": "fem-rosto-a", F + "smile": "fem-rosto-b", F + "full": "fem-rosto-c"}
HAIRS |= {"braid": "cabelo-tranca", "bun": "cabelo-coque", "wavy": "cabelo-ondulado"}
OUTFITS |= {
    F + "jacket": "fem-base", F + "hoodie": "fem-roupa-moletom",
    F + "armor": "fem-roupa-armadura", F + "cloak": "fem-roupa-manto", F + "tank": "fem-roupa-regata",
}
BODIES |= {
    F + "jacket": "fem-corpo-base", F + "hoodie": "fem-corpo-moletom",
    F + "armor": "fem-corpo-armadura", F + "cloak": "fem-corpo-manto", F + "tank": "fem-corpo-regata",
}

# Recortes, iguais aos de avatar_layers.dart.
FULL = (0, 0, N, N)
HEAD = (292, 80, 732, 720)
EYE_BOX = (340, 324, 684, 460)
MOUTH_BOX = (404, 516, 620, 632)
BEARD_BOX = (320, 380, 704, 740)
GLASSES_BOX = (320, 352, 704, 484)

EYE_CENTERS = [(434, 409), (590, 409)]
CHIN_Y = 520
OUTLINE = 7


def lum(c):
    return c @ np.array([0.3, 0.59, 0.11])


def soft(mask, sigma):
    return np.clip(nd.gaussian_filter(mask.astype(float), sigma), 0, 1)


def load(name):
    """Cor sem o vazamento do verde, e transparência."""
    im = Image.open(SRC / f"{name}.jpg").convert("RGB")
    return cut(im.resize((N, N), Image.LANCZOS))


def cut(im):
    a = np.asarray(im).astype(float) / 255
    spill = np.clip(a[..., 1] - np.maximum(a[..., 0], a[..., 2]), 0, 1)
    alpha = 1 - np.clip(spill / 0.92, 0, 1)
    alpha[alpha < 0.06], alpha[alpha > 0.93] = 0, 1
    c = (a - (1 - alpha[..., None]) * np.array([0, 1, 0])) / np.maximum(alpha, 0.05)[..., None]
    c = np.clip(c, 0, 1)
    # Na borda, tirar o verde deixa um tom arroxeado.
    purple = np.clip(np.minimum(c[..., 0], c[..., 2]) - c[..., 1], 0, 1) * (alpha < 1)
    c[..., 0] -= purple
    c[..., 2] -= purple
    c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) + 0.02)
    return c, alpha


def light(c, ref, shine=1.0):
    q = lum(c) / ref
    shade = np.clip(q, 0, 1)
    return np.dstack([shade, np.clip((q - 1) * shine, 0, 1), np.clip((shade**0.72 - shade) * 6, 0, 1)])


def save(name, c, alpha, box=FULL):
    x0, y0, x1, y1 = box
    rgba = np.dstack([c, alpha])[y0:y1, x0:x1]
    im = Image.fromarray((rgba.clip(0, 1) * 255 + 0.5).astype("uint8"), "RGBA")
    path = OUT / f"{name}.webp"
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, quality=88, method=6, alpha_quality=95)


def head_mask(c, alpha, grow=OUTLINE):
    """Cabeça até o queixo, seguindo o traço preto da mandíbula."""
    dark = nd.gaussian_filter(lum(c), 0.8)
    angles, radii = np.radians(np.arange(-8, 189, 1.0)), []
    for a in angles:
        # No meio, começa abaixo da sombra do lábio.
        r = np.arange(128 if 65 < np.degrees(a) < 115 else 95, 260)
        x, y = (512 + r * np.cos(a)).astype(int), (CHIN_Y + r * np.sin(a)).astype(int)
        hit = np.where((dark[y, x] < 0.2) | (alpha[y, x] < 0.5))[0]
        radii.append(r[hit[0]] if len(hit) else np.nan)
    radii = np.array(radii, float)
    ok = ~np.isnan(radii)
    middle = nd.median_filter(np.where(ok, radii, np.nanmedian(radii)), 9)
    radii = np.where(ok & (np.abs(radii - middle) < 8), radii, middle)
    radii = nd.gaussian_filter1d(radii, 1.5) + grow
    angle = np.arctan2(YY - CHIN_Y, XX - 512)
    angle = np.where(YY < CHIN_Y, np.where(XX < 512, np.pi, 0), angle)
    limit = np.interp(angle, angles, radii)
    return np.where(YY < 512, alpha > 0.5, np.hypot(XX - 512, YY - CHIN_Y) < limit)


def skin_mask(c, alpha):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    top, low = c.max(-1), c.min(-1)
    hue = np.degrees(np.arctan2(1.732 * (g - b), 2 * r - g - b))
    return (r > 0.3) & ((top - low) / np.maximum(top, 0.01) > 0.28) & (hue > 5) & (hue < 40) & (alpha > 0.5)


def big_parts(mask, least):
    labels, n = nd.label(mask)
    return np.isin(labels, 1 + np.where(nd.sum(mask, labels, range(1, n + 1)) > least)[0])


def face(item):
    name, src = item
    c, alpha = load(src)
    save(f"face/{name}", light(c, SKIN_REF), soft(head_mask(c, alpha), 0.7) * alpha, HEAD)


def patch(box, margin, sigma):
    x0, y0, x1, y1 = box
    m = margin
    return soft((XX > x0 + m) & (XX < x1 - m) & (YY > y0 + m) & (YY < y1 - m), sigma)


def mouth(item):
    name, src = item
    c, _ = load(src)
    save(f"mouth/{name}", light(c, SKIN_REF), patch(MOUTH_BOX, 20, 6), MOUTH_BOX)


def eyes(item):
    name, src = item
    c, _ = load(src)
    save(f"eyes/{name}", light(c, SKIN_REF), patch(EYE_BOX, 12, 4), EYE_BOX)

    bright = lum(c)
    flat = (c.max(-1) - c.min(-1)) / np.maximum(c.max(-1), 0.02)
    white, iris = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for ex, ey in EYE_CENTERS:
        near = ((XX - ex) / 42) ** 2 + ((YY - ey) / 24) ** 2 < 1
        w = big_parts(near & (flat < 0.22) & (bright > 0.45), 25)
        ys, xs = np.where(w)
        x, y, r = iris_circle(w, int((xs.min() + xs.max()) / 2), int(np.median(ys)))
        # A abertura do olho segue a borda do branco.
        cols = np.unique(xs)
        top = np.polyfit(cols, [ys[xs == v].min() for v in cols], 2)
        low = np.polyfit(cols, [ys[xs == v].max() for v in cols], 2)
        opening = (np.abs(XX - ex) < 60) & (YY >= np.polyval(top, XX) - 3) & (YY <= np.polyval(low, XX) + 2)
        iris |= ((XX - x) ** 2 + (YY - y) ** 2 <= r * r) & opening
        white |= w
    save(f"eyes/{name}-white", c, soft(white, 0.7), EYE_BOX)
    save(f"eyes/{name}-iris", light(c, IRIS_REF, 0.5), soft(iris, 0.7), EYE_BOX)

    dark = (YY > 330) & (YY < 396) & (np.abs(np.abs(XX - 512) - 85) < 63) & (bright < 0.33)
    # Solta a sobrancelha do traço da pálpebra.
    core = nd.binary_opening(dark, iterations=3)
    brow = np.zeros((N, N), bool)
    for side in (XX < 512, XX >= 512):
        labels, n = nd.label(core & side)
        areas = nd.sum(core & side, labels, range(1, n + 1))
        tops = [np.where(labels == i + 1)[0].mean() if areas[i] > 150 else 999 for i in range(n)]
        brow |= labels == 1 + int(np.argmin(tops))
    brow = nd.binary_dilation(brow, iterations=4) & dark
    save(f"eyes/{name}-brow", np.dstack([np.clip(bright * 1.6 + 0.5, 0, 1), 0 * bright, 0 * bright]), soft(brow, 0.8) * 0.8, EYE_BOX)


def iris_circle(white, cx, cy):
    best = None
    for r in range(13, 19):
        for x in range(cx - 9, cx + 10):
            for y in range(cy - 9, cy + 7):
                view = np.s_[y - 20 : y + 21, x - 20 : x + 21]
                d = (XX[view] - x) ** 2 + (YY[view] - y) ** 2
                disk, ring = d <= r * r, (d > r * r) & (d <= (r + 2) ** 2)
                w = white[view]
                score = (w & ring).sum() / ring.sum() - 3 * (w & disk).sum() / disk.sum() + 0.004 * r
                if best is None or score > best[0]:
                    best = score, x, y, r
    return best[1:]


def hair(item):
    name, src = item
    c, alpha = load(src)
    tone = light(c, HAIR_REF, 0.82)
    if name == "afro":
        tone, alpha = raise_fringe(tone, alpha)
    if name == "braid":
        tone, alpha = close_tip(tone, alpha)
    save(f"hair/{name}", tone, alpha)


def close_tip(tone, alpha):
    """A trança chega cortada na borda de baixo: fecha a ponta em pincel."""
    way = np.clip((YY - 984) / 34, 0, 1)
    half = 32 * (1 - way**1.6) + 2 * np.sin(XX * 0.9)
    inside = np.where(YY < 984, 99.0, half - np.abs(XX - 655 - 5 * way))
    ink = np.clip((inside - 3) / 2, 0, 1)[..., None]
    return tone * ink, alpha * np.clip(inside + 0.5, 0, 1)


def raise_fringe(tone, alpha, up=205):
    """O volume veio até os olhos: sobe a franja, com a borda original."""
    whole = np.dstack([tone, alpha])
    whole[..., :3] *= alpha[..., None]
    moved = np.roll(whole, -up, axis=0)
    # Em arco e com borda larga no alto, para a sombra não formar um bloco.
    side = np.abs(XX - 512) / 160
    arch = (side < 1) & (YY > 190 + 60 * side**3) & (YY < 492)
    area = np.where(YY < 260, soft(arch, 11), soft(arch, 4))[..., None]
    whole = whole * (1 - area) + moved * area
    a = whole[..., 3]
    return whole[..., :3] / np.maximum(a, 0.01)[..., None], a


def bare_skin(c, alpha):
    """Pele de uma roupa sem mangas: partes grandes e claras."""
    labels, n = nd.label(nd.binary_closing(skin_mask(c, alpha), iterations=2))
    index = range(1, n + 1)
    area, tone = nd.sum(labels > 0, labels, index), nd.mean(lum(c), labels, index)
    found = np.isin(labels, 1 + np.where((area > 900) & (tone > 0.42))[0])
    return nd.binary_dilation(nd.binary_fill_holes(found))


def dress(c, alpha, bare=False):
    """Separa a pele do pescoço e do peito da roupa, prolongando as duas atrás
    do queixo, que muda de forma."""
    head, low = head_mask(c, alpha, OUTLINE + 2), YY > 512
    skin = skin_mask(c, alpha) & low
    # Só o que toca o pescoço: ferrugem e couro têm quase a mesma cor.
    labels, _ = nd.label(nd.binary_closing(skin, iterations=2))
    neck = np.bincount(labels[540:740, 400:624].ravel())
    neck[0] = 0
    neck = np.isin(labels, np.where(neck > 300)[0])
    skin = neck | bare_skin(c, alpha) & low if bare else neck
    skin = nd.binary_fill_holes(nd.binary_closing(skin | head, iterations=4)) & ~head & low
    # As contas acima comem a beirada da imagem.
    skin[-6:], skin[:, :6], skin[:, -6:] = skin[-7], skin[:, 6:7], skin[:, -7:-6]
    cols = np.where((skin & (np.abs(XX - 512) < 205))[600:640].any(0))[0]
    behind = head & low & (XX >= cols.min()) & (XX <= cols.max())
    tone = light(c, SKIN_REF)
    tone[behind] = [0.07, 0, 0]
    a = soft(nd.binary_dilation(skin | behind, iterations=2), 0.7) * np.where(behind, 1, alpha)

    cloth = ~skin & ~head & low & (alpha > 0.02)
    iy, ix = nd.distance_transform_edt(~(cloth & (alpha > 0.9)), return_indices=True)[1]
    extra = head & low & ~behind & (YY > 540) & (nd.distance_transform_edt(head) < 26)
    extra &= np.hypot(iy - YY, ix - XX) < 30
    c = c.copy()
    c[extra] = c[iy[extra], ix[extra]]
    return (tone, a), (c, soft(cloth | extra, 0.7) * np.where(extra, 1, alpha))


def outfit(item):
    name, src = item
    if name.endswith("tank"):
        # Mostra os ombros: sai da arte de corpo inteiro.
        (tone, tone_a), cloth = dress(*close_up(body_art(BODIES[name])[0]), bare=True)
        save(f"outfit/{name}-skin", tone, tone_a)
        return save(f"outfit/{name}", *cloth)
    c, alpha = load(src)
    if alpha[300, 512] > 0.5:
        skin, cloth = dress(c, alpha)
    else:
        # Só a roupa: o pescoço é o da jaqueta.
        skin, cloth = dress(*load(OUTFITS["jacket"]))[0], (c, alpha)
    save(f"outfit/{name}-skin", *skin)
    save(f"outfit/{name}", *cloth)


# O corpo inteiro, no tamanho em que as artes chegam. O rosto ocupa nele a
# grade do retrato, reduzida e deslocada.
BODY = (1659, 2212)
FRAME = (198, 60, 1458, 2160)
FACE_SCALE, FACE_X, FACE_Y = 0.5692, 537.9, 64.6
BODY_WIDTH = 756
WRIST = 1150


def body_art(name):
    im = Image.open(SRC / f"{name}.jpg").convert("RGB").resize(BODY, Image.LANCZOS)
    c, alpha = cut(im)
    return im, c, alpha


def close_up(im):
    """A parte do corpo que o retrato mostra."""
    s = FACE_SCALE
    return cut(im.transform((N, N), Image.AFFINE, (s, 0, FACE_X, 0, s, FACE_Y), Image.BICUBIC))


def save_body(name, c, alpha):
    x0, y0, x1, y1 = FRAME
    # Reduz com a cor já pesada pela transparência.
    rgba = np.dstack([c * alpha[..., None], alpha])[y0:y1, x0:x1].astype("float32")
    size = (BODY_WIDTH, round(BODY_WIDTH * (y1 - y0) / (x1 - x0)))
    small = np.dstack(
        [np.asarray(Image.fromarray(rgba[..., i]).resize(size, Image.LANCZOS)) for i in range(4)]
    )
    a = np.clip(small[..., 3], 0, 1)
    c = small[..., :3] / np.maximum(a, 0.02)[..., None]
    rgba = (np.dstack([c, a]).clip(0, 1) * 255 + 0.5).astype("uint8")
    path = OUT / f"body/{name}.webp"
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgba, "RGBA").save(path, quality=88, method=6, alpha_quality=95)


def to_body(c, alpha):
    """Leva uma camada do retrato para o lugar dela no corpo."""
    k = 1 / FACE_SCALE
    where = (k, 0, -FACE_X * k, 0, k, -FACE_Y * k)
    out = [
        Image.fromarray(v.astype("float32")).transform(BODY, Image.AFFINE, where, Image.BICUBIC)
        for v in [*np.moveaxis(c * alpha[..., None], -1, 0), alpha]
    ]
    out = np.dstack([np.asarray(v) for v in out])
    a = np.clip(out[..., 3], 0, 1)
    return out[..., :3] / np.maximum(a, 0.02)[..., None], a


def hands(c, alpha, x0, x1, y0=1080, y1=1360, least=1200):
    y, x = np.mgrid[: BODY[1], : BODY[0]]
    box = (x > x0) & (x < x1) & (y > y0) & (y < y1)
    skin = nd.binary_closing(skin_mask(c, alpha) & box, iterations=2)
    skin = nd.binary_fill_holes(big_parts(skin, least))
    if not skin.any():
        return skin
    # Leva junto o contorno preto, que não é da manga.
    edge = nd.binary_dilation(skin, iterations=6) & box & (lum(c) < 0.25)
    return skin | (edge & (y > np.where(skin)[0].min() + 24))


def body(item):
    name, src = item
    im, c, alpha = body_art(src)
    s = FACE_SCALE
    (tone, tone_a), (cloth, cloth_a) = [to_body(*layer) for layer in dress(*close_up(im), bare=name.endswith("tank"))]

    y, x = np.mgrid[: BODY[1], : BODY[0]]
    # Em volta do pescoço vale a separação do retrato; no resto, a arte inteira.
    top = np.clip((FACE_Y + 905 * s - y) / 8 + 0.5, 0, 1)
    top *= np.clip((330 * s - np.abs(x - FACE_X - 512 * s)) / 8 + 0.5, 0, 1)
    right, left = hands(c, alpha, 420, 660), hands(c, alpha, 1040, 1240)
    # Tornozelos à mostra.
    left |= hands(c, alpha, 500, 1160, 1925, 2000, 60)
    if name.endswith("tank"):
        # O braço vai até o pulso; a mão direita é a camada comum.
        arms = bare_skin(c, alpha)
        left |= arms & ((x > 600) | (y < WRIST))
        right |= arms
    whole = alpha * (1 - soft(right | left, 0.7))
    cloth_c = cloth * top[..., None] + c * (1 - top[..., None])
    save_body(name, cloth_c, cloth_a * top + whole * (1 - top))
    skin_tone = light(c, SKIN_REF)
    skin_tone = tone * top[..., None] + skin_tone * (1 - top[..., None])
    keep = tone_a * top + soft(left, 0.7) * alpha * (1 - top)
    save_body(f"{name}-skin", skin_tone, keep)
    if name.endswith("jacket"):
        save_body(name.replace("jacket", "hand"), light(c, SKIN_REF), soft(right, 0.7) * alpha)


def sword(item):
    """A espada e a mão que a segura, comparadas com o corpo de mão vazia."""
    name, src = item
    _, c, alpha = body_art(src)
    _, base, base_a = body_art(src.replace("espada", "base"))
    y, x = np.mgrid[: BODY[1], : BODY[0]]
    diff = np.abs(c * alpha[..., None] - base * base_a[..., None]).max(-1) + np.abs(alpha - base_a)
    area = (x < 660) & (y > 1020) & ~((x < 545) & (y < 1130))
    changed = nd.binary_closing((nd.gaussian_filter(diff, 1.5) > 0.16) & area, iterations=5)
    changed = nd.binary_fill_holes(big_parts(changed, 4000))
    grip = hands(c, alpha, 420, 640, 1080, 1300)
    # Fica o maior pedaço, sem as lascas de contorno da perna e da bota.
    core = nd.binary_opening(changed, iterations=4)
    labels, n = nd.label(core | grip)
    core = labels == 1 + np.argmax(nd.sum(core | grip, labels, range(1, n + 1)))
    changed &= nd.binary_dilation(core, iterations=6)
    changed |= grip
    # O brilho some aos poucos, fora do recorte e do corpo.
    glow = (y > 1290) & area & (base_a < 0.02)
    keep = np.where(glow, np.clip((alpha - 0.06) * 3, 0, 1), soft(changed, 0.8)) * alpha
    skin = soft(grip, 0.7)
    save_body(name, c, keep * (1 - skin))
    save_body(f"{name}-hand", light(c, SKIN_REF), skin * alpha)


def extras(_):
    c, alpha = load("barba-oculos")
    # A armação é preta e a barba, cinza; a haste encosta na costeleta.
    glasses = alpha * soft(YY < np.where(np.abs(XX - 512) > 150, 408, 476), 0.6)
    beard = alpha * soft(YY >= np.where(np.abs(XX - 512) > 150, 408, 476), 0.6)
    save("extra/glasses", c, glasses, GLASSES_BOX)
    tone = light(c, HAIR_REF, 0.82)
    save("beard/full", tone, beard, BEARD_BOX)
    save("beard/goatee", tone, beard * soft((np.abs(XX - 512) < 64), 5), BEARD_BOX)
    # Por fazer: só a sombra da barba, sem o contorno dos fios.
    inside = np.all([head_mask(*load(f), 0) for f in FACES.values() if not f.startswith("fem")], axis=0)
    base = nd.binary_erosion((beard > 0.5) & inside, iterations=11)
    grain = np.random.default_rng(4).random((N, N))
    fuzz = soft(base, 7) * (0.3 + 0.32 * (nd.gaussian_filter(grain, 0.8) > 0.53))
    save("beard/stubble", np.dstack([0 * grain + 0.5, 0 * grain, 0 * grain]), fuzz, BEARD_BOX)


def run(job):
    kind, item = job
    if isinstance(item, tuple) and not (SRC / f"{item[1]}.jpg").exists():
        return f"falta {item[1]}.jpg"
    globals()[kind](item)


if __name__ == "__main__":
    jobs = [("extras", None), ("sword", ("sword", "corpo-espada")), ("sword", (F + "sword", "fem-corpo-espada"))]
    for kind, table in dict(face=FACES, eyes=EYES, mouth=MOUTHS, hair=HAIRS, outfit=OUTFITS, body=BODIES).items():
        jobs += [(kind, item) for item in table.items()]
    with Pool(4) as pool:
        for message in filter(None, pool.map(run, jobs, chunksize=1)):
            print(message)
    total = sum(p.stat().st_size for p in OUT.rglob("*.webp"))
    print(f"{total / 1e6:.1f} MB em {OUT}")
