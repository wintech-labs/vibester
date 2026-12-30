#!/usr/bin/env python3
"""Gera a fonte de ícones da navbar.

    pip install fonttools
    python3 tool/navbar_icons.py

Sai em assets/fonts/NavbarIcons/NavbarIcons.ttf, e o resultado é sempre o mesmo
arquivo, byte a byte.

Os desenhos são da Phosphor (phosphoricons.com, licença MIT ao lado da fonte):
o traço `bold` no destino em repouso e o `fill` no atual. Só entram os que a
barra usa. O pacote da Phosphor traz uma fonte de mais de mil ícones por
espessura, e o app precisa de oito.

Ícone novo: acrescente no fim de ICONES o `d` do SVG (viewBox de 256), rode de
novo e declare o código em lib/widgets/navigation/navbar_icons.dart. A ordem é
o código: o primeiro é 0xe000.
"""

from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path

SAIDA = Path(__file__).resolve().parent.parent / 'assets/fonts/NavbarIcons/NavbarIcons.ttf'
VIEWBOX = 256
EM = 2048
# Data fixa (1/1/2026, contada de 1904, como o formato pede): sem ela, cada
# geração mudaria o arquivo sem mudar nenhum desenho.
DATA = 3850070400

ICONES = [
    ('home', 'm222.14 105.85l-80-80a20 20 0 0 0-28.28 0l-80 80A19.86 19.86 0 0 0 28 120v96a12 12 0 0 0 12 12h176a12 12 0 0 0 12-12v-96a19.86 19.86 0 0 0-5.86-14.15M204 204H52v-82.35l76-76l76 76Z'),
    ('homeFill', 'M224 120v96a8 8 0 0 1-8 8H40a8 8 0 0 1-8-8v-96a15.87 15.87 0 0 1 4.69-11.32l80-80a16 16 0 0 1 22.62 0l80 80A15.87 15.87 0 0 1 224 120'),
    ('search', 'M232.49 215.51L185 168a92.12 92.12 0 1 0-17 17l47.53 47.54a12 12 0 0 0 17-17ZM44 112a68 68 0 1 1 68 68a68.07 68.07 0 0 1-68-68'),
    ('flame', 'M145.93 14.77A12 12 0 0 0 127 19.89L107.07 74.5L87.38 55.39a12 12 0 0 0-17.9 1.33C47.27 85.82 36 115.19 36 144a92 92 0 0 0 184 0c0-61.15-51.8-110.75-74.07-129.23M128 212a68.07 68.07 0 0 1-68-68c0-19.94 7-40.62 20.71-61.64l22.93 22.25a12 12 0 0 0 19.63-4.5l20.21-55.4C165.39 65.61 196 102.29 196 144a68.07 68.07 0 0 1-68 68'),
    ('flameFill', 'M143.38 17.85a8 8 0 0 0-12.63 3.41l-22 60.41l-24.16-23.41a8 8 0 0 0-11.93.89C51 87.53 40 116.08 40 144a88 88 0 0 0 176 0c0-59.45-50.79-108-72.62-126.15'),
    ('user', 'M234.38 210a123.36 123.36 0 0 0-60.78-53.23a76 76 0 1 0-91.2 0A123.36 123.36 0 0 0 21.62 210a12 12 0 1 0 20.77 12c18.12-31.32 50.12-50 85.61-50s67.49 18.69 85.61 50a12 12 0 0 0 20.77-12M76 96a52 52 0 1 1 52 52a52.06 52.06 0 0 1-52-52'),
    ('userFill', 'M230.93 220a8 8 0 0 1-6.93 4H32a8 8 0 0 1-6.92-12c15.23-26.33 38.7-45.21 66.09-54.16a72 72 0 1 1 73.66 0c27.39 8.95 50.86 27.83 66.09 54.16a8 8 0 0 1 .01 8'),
    ('plus', 'M228 128a12 12 0 0 1-12 12h-76v76a12 12 0 0 1-24 0v-76H40a12 12 0 0 1 0-24h76V40a12 12 0 0 1 24 0v76h76a12 12 0 0 1 12 12'),
]


def desenhar(d):
    """O SVG cresce para baixo e a fonte para cima, por isso o eixo Y inverte."""
    caneta = TTGlyphPen(None)
    escala = EM / VIEWBOX
    parse_path(d, TransformPen(Cu2QuPen(caneta, 0.6), (escala, 0, 0, -escala, 0, EM)))
    return caneta.glyph()


def main():
    glifos = {'.notdef': TTGlyphPen(None).glyph(), **{n: desenhar(d) for n, d in ICONES}}

    fonte = FontBuilder(EM, isTTF=True)
    fonte.font.recalcTimestamp = False
    fonte.updateHead(created=DATA, modified=DATA)
    fonte.setupGlyphOrder(list(glifos))
    fonte.setupCharacterMap({0xE000 + i: nome for i, (nome, _) in enumerate(ICONES)})
    fonte.setupGlyf(glifos)
    fonte.setupHorizontalMetrics({n: (EM, getattr(g, 'xMin', 0) or 0) for n, g in glifos.items()})
    # Sem descida: a caixa do glifo é o quadrado do viewBox, e o `Icon` do
    # Flutter desenha no tamanho pedido sem sobra em cima ou embaixo.
    fonte.setupHorizontalHeader(ascent=EM, descent=0, lineGap=0)
    fonte.setupNameTable({
        'copyright': 'Phosphor Icons, MIT License',
        'familyName': 'NavbarIcons',
        'styleName': 'Regular',
        'uniqueFontIdentifier': 'NavbarIcons-Regular',
        'fullName': 'NavbarIcons',
        'psName': 'NavbarIcons-Regular',
        'version': 'Version 1.0',
    })
    fonte.setupOS2(sTypoAscender=EM, sTypoDescender=0, sTypoLineGap=0,
                   usWinAscent=EM, usWinDescent=0, fsType=0)
    fonte.setupPost()

    SAIDA.parent.mkdir(parents=True, exist_ok=True)
    fonte.save(SAIDA)
    print(f'{SAIDA.name}: {len(ICONES)} ícones, {SAIDA.stat().st_size} bytes')


if __name__ == '__main__':
    main()
