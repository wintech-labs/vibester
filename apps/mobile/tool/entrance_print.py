"""Gera a foto da tela de entrada (`InitialScreen`): a pista em retícula fina,
tinta quente sobre a noite, sumindo em degradê até o fundo da tela. Sai em
assets/img/onboarding/entrance.webp. Só precisa rodar de novo para trocar a
foto: `python3 tool/entrance_print.py [foto]` (pede numpy e pillow).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

APPS = Path(__file__).resolve().parents[2]
PHOTO = sys.argv[1] if len(sys.argv) > 1 else APPS / 'landing-page/public/vibe-story-5.png'
OUT = APPS / 'mobile/assets/img/onboarding/entrance.webp'

W, H = 1170, 1602  # 390 x 534 pt em 3x
PITCH, ANGLE = 10, 30  # distância entre pontos (px) e giro da retícula


def ink(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], 'f4') / 255


NIGHT, AMBER, EMBER, PAPER = map(ink, ('#0C0910', '#F88806', '#FF4D1C', '#F3EDF2'))
Y, X = np.mgrid[0:H, 0:W].astype('f4')
V = Y / H


def mix(a, b, t):
    return a + (b - a) * t[..., None]


# Foto em cinza, cobrindo a folha, com o contraste esticado.
im = Image.open(PHOTO).convert('L')
s = max(W / im.width, H / im.height)
im = im.resize((round(im.width * s), round(im.height * s)), Image.BICUBIC)
x, y = int((im.width - W) * .45), (im.height - H) // 2
im = im.crop((x, y, x + W, y + H)).filter(ImageFilter.GaussianBlur(.6))
light = np.asarray(im, 'f4') / 255
lo, hi = np.percentile(light, 3), np.percentile(light, 98.5)
light = np.clip((light - lo) / (hi - lo), 0, 1)

# Tinta: brasa no alto, âmbar embaixo, papel no que é mais claro na foto.
color = np.stack([np.interp(V, [0, .36, .68], [EMBER[k], (EMBER[k] + AMBER[k]) / 2, AMBER[k]])
                  for k in range(3)], -1)
color = mix(color, PAPER, np.clip((light - .72) / .28, 0, 1) * .75)

# Degradê: a tinta acaba antes da borda, então a foto não tem costura.
t = np.clip((V - .60) / (.925 - .60), 0, 1)
fade = 1 - t * t * (3 - 2 * t)
tone = light * fade

# Retícula com um pouco da foto por baixo dos pontos: rosto não se perde.
a = np.deg2rad(ANGLE)
u = (X * np.cos(a) + Y * np.sin(a)) * np.pi / PITCH
v = (-X * np.sin(a) + Y * np.cos(a)) * np.pi / PITCH
screen = (np.cos(u) * np.cos(v) + 1) / 2
dots = np.clip((tone * 1.24 - .13 - screen) * 4 + .5, 0, 1)
sheet = mix(np.ones_like(color) * NIGHT, color, np.clip(dots * .5 + tone * .6, 0, 1))

Image.fromarray((np.clip(sheet, 0, 1) * 255).round().astype('u1')).save(OUT, quality=80, method=6)
