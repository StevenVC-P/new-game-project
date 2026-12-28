"""Draws the world atlas's engraved symbols (assets/ui/atlas_stamps.png): mountains, hills, woods, dunes, reeds and grass.

    py -3.14 scripts/dev/make_atlas_stamps.py [OUT.png]

A sheet of 8 x 8 squares of 128 px, one kind of country to a row (WorldArtLayer.ROWS). Paper is white and ink is dark, so the
map can wash each symbol with the colour of the ground it stands on. The light always comes from the upper left. Always
the same sheet: every line comes from a fixed seed.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "assets" / "ui" / "atlas_stamps.png"
CELL = 128
BIG = 4
S = CELL * BIG
INK = (46, 34, 24)
PAPER = (255, 252, 244)


class Pen:
    def __init__(self, seed):
        self.r = random.Random(seed)
        self.image = Image.new("RGBA", (S, S), (*INK, 0))
        self.draw = ImageDraw.Draw(self.image)

    def shape(self, points, color):
        # On its own sheet, so that colour laid over colour stays opaque.
        self.draw.polygon([(x * S, y * S) for x, y in points], fill=(*color, 255))

    def shade(self, points, color, strength):
        layer = Image.new("L", (S, S), 0)
        ImageDraw.Draw(layer).polygon([(x * S, y * S) for x, y in points], fill=int(255 * strength))
        layer = layer.filter(ImageFilter.GaussianBlur(S * 0.006))
        layer = ImageChops.multiply(layer, self.image.getchannel("A"))
        tinted = Image.new("RGBA", (S, S), (*color, 255))
        alpha = self.image.getchannel("A")
        self.image = Image.composite(tinted, self.image, layer)
        self.image.putalpha(alpha)
        self.draw = ImageDraw.Draw(self.image)

    def line(self, points, width, swell=True, color=INK, alpha=255):
        # A pen stroke: thin at both ends, a little unsteady.
        points = walk(points, 0.008)
        n = len(points)
        for i, (x, y) in enumerate(points):
            part = i / max(1, n - 1)
            w = width * ((0.45 + 0.55 * math.sin(math.pi * min(1.0, part * 1.15 + 0.05))) if swell else 1.0)
            w *= S * 0.5
            x = x * S + math.sin(i * 0.9 + self.phase()) * 0.5
            y = y * S
            self.draw.ellipse((x - w, y - w, x + w, y + w), fill=(*color, alpha))

    def phase(self):
        return self.r.random() * 0.6

    def fade_foot(self, start, end):
        a = np.asarray(self.image).copy()
        rows = np.arange(S) / S
        keep = np.clip((end - rows) / (end - start), 0, 1)
        a[..., 3] = (a[..., 3] * keep[:, None]).astype(np.uint8)
        self.image = Image.fromarray(a)
        self.draw = ImageDraw.Draw(self.image)

    def done(self):
        return self.image.resize((CELL, CELL), Image.LANCZOS)


def walk(points, step):
    out = []
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        n = max(1, int(math.hypot(bx - ax, by - ay) / step))
        out += [(ax + (bx - ax) * i / n, ay + (by - ay) * i / n) for i in range(n)]
    out.append(points[-1])
    return out


def rough(r, a, b, amount, depth=4):
    """A broken line from a to b, as rock breaks."""
    points = [a, b]
    for _ in range(depth):
        more = []
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            t = r.uniform(0.38, 0.62)
            push = r.uniform(-1, 1) * amount
            dx, dy = bx - ax, by - ay
            size = math.hypot(dx, dy) or 1
            more += [(ax, ay), (ax + dx * t - dy / size * push, ay + dy * t + dx / size * push)]
        points = more + [points[-1]]
        amount *= 0.5
    return points


def mountain(seed, high=0.10, wide=0.44, snow=False, lean=0.0, flat=0.0):
    pen = Pen(seed)
    r = pen.r
    foot = 0.90
    peak = (0.5 + lean, high)
    left, right = (0.5 - wide, foot), (0.5 + wide, foot)
    lt, rt = (peak[0] - flat, high + r.uniform(0, 0.02)), (peak[0] + flat, high)
    left_edge = rough(r, left, lt, 0.035)
    right_edge = rough(r, rt, right, 0.035)
    crown = [] if flat == 0 else rough(r, lt, rt, 0.012, 2)
    outline = left_edge + crown + right_edge
    pen.shape(outline, PAPER)
    # The crest comes down toward us; everything right of it is in shadow.
    toe = (peak[0] + r.uniform(-0.10, 0.02), foot)
    crest = rough(r, rt, toe, 0.055)
    pen.shade(crest + [right] + right_edge[::-1], (150, 128, 108), 0.92)
    # A lesser spur on each side.
    for side in (-1, 1):
        edge = left_edge if side < 0 else right_edge
        at = edge[int(len(edge) * (0.42 if side < 0 else 0.5))]
        down = (at[0] + r.uniform(0.05, 0.11), min(foot, at[1] + r.uniform(0.28, 0.4)))
        spur = rough(r, at, down, 0.03, 3)
        if side < 0:
            pen.shade(spur + [(down[0] + 0.09, down[1]), (at[0] + 0.05, at[1] + 0.02)], (186, 166, 144), 0.75)
        pen.line(spur, 0.011)
    # Hatching down the shadowed face, along the fall of the slope.
    n = 15
    for i in range(1, n):
        t = i / n
        k = crest[int(t * (len(crest) - 1))]
        reach = (right_edge[int(t * (len(right_edge) - 1))][0] - k[0])
        if reach < 0.03:
            continue
        length = min(0.24, 0.07 + reach * 0.55) * r.uniform(0.7, 1.05)
        slope = (right[1] - peak[1]) / (right[0] - peak[0])
        dx = length * 0.55
        pen.line([(k[0] + 0.012, k[1] + 0.008), (k[0] + dx, k[1] + dx * slope * 0.92)], 0.0085, alpha=225)
    # A few strokes on the lit one.
    for i in range(4):
        t = r.uniform(0.25, 0.8)
        k = left_edge[int((1 - t) * (len(left_edge) - 1))]
        pen.line([(k[0] + 0.035, k[1] + 0.05), (k[0] + 0.02 - 0.05 * t, k[1] + 0.12 + 0.05 * t)], 0.007, alpha=190)
    if snow:
        line = high + (foot - high) * 0.34
        cap = [(x, y) for x, y in outline if y < line]
        teeth = []
        x0, x1 = cap[-1][0], cap[0][0]
        for i in range(8):
            teeth.append((x0 + (x1 - x0) * i / 7, line + (0.05 if i % 2 else -0.045) + r.uniform(-0.015, 0.015)))
        pen.shade(cap + teeth, (255, 255, 255), 0.95)
        pen.shade([p for p in crest if p[1] < line + 0.02] + [(x1 + (x0 - x1) * 0.92, line)] + [p for p in right_edge[::-1] if p[1] < line], (196, 204, 220), 0.8)
    pen.line(crest, 0.012)
    pen.line(left_edge + crown, 0.013)
    pen.line(right_edge, 0.019)
    pen.fade_foot(0.74, 0.91)
    return pen.done()


def hill(seed, high, wide, humps):
    pen = Pen(seed)
    r = pen.r
    foot = 0.84
    for h in range(humps):
        middle = 0.5 + (h - (humps - 1) / 2) * 0.34 + r.uniform(-0.03, 0.03)
        top = high + (0.06 if h % 2 else 0) + r.uniform(0, 0.04)
        w = wide * (0.8 if humps > 1 else 1.0)
        arc = [(middle + w * math.sin(a) * (1.0 + 0.10 * math.sin(a)), foot - (foot - top) * max(0.0, math.cos(a)) ** 0.8) for a in np.linspace(-math.pi / 2, math.pi / 2, 40)]
        pen.shape(arc, PAPER)
        pen.shade([(middle + w * 0.12, top)] + arc[22:] + [(middle + w * 0.45, foot)], (164, 146, 116), 0.8)
        for i in range(9):
            t = 0.12 + i * 0.095
            k = arc[20 + int(t * 19)]
            size = 0.10 + 0.06 * math.sin(t * 3)
            pen.line([(k[0] - 0.012, k[1] + 0.012), (k[0] - 0.02 - 0.03 * t, min(foot, k[1] + size))], 0.0085, alpha=215)
        pen.line(arc[3:-2], 0.015)
    pen.fade_foot(0.70, 0.86)
    return pen.done()


def ball_tree(pen, x, foot, size, trunk=True, leaf=PAPER, dark=(128, 134, 104)):
    r = pen.r
    if trunk:
        pen.line([(x, foot - size * 0.5), (x + 0.004, foot)], 0.024, swell=False)
    cy = foot - size * 0.95
    lobes = [(x + math.cos(a) * size * 0.40, cy + math.sin(a) * size * 0.32, size * r.uniform(0.34, 0.42)) for a in np.linspace(0, 2 * math.pi, 7)[:-1]] + [(x, cy, size * 0.5)]
    # Ink first and paper over it leaves a scalloped outline.
    for lx, ly, lr in lobes:
        k = lr + 0.014
        pen.draw.ellipse(((lx - k) * S, (ly - k) * S, (lx + k) * S, (ly + k) * S), fill=(*INK, 255))
    for lx, ly, lr in lobes:
        pen.draw.ellipse(((lx - lr) * S, (ly - lr) * S, (lx + lr) * S, (ly + lr) * S), fill=(*leaf, 255))
    pen.shade([(x + size * 0.02, cy - size * 0.5), (x + size * 0.9, cy - size * 0.4), (x + size * 0.9, cy + size * 0.8), (x - size * 0.5, cy + size * 0.8), (x - size * 0.1, cy + size * 0.15)], dark, 0.85)
    for _ in range(5):
        a = r.uniform(-0.5, 1.2)
        d = size * r.uniform(0.15, 0.55)
        px, py = x + math.cos(a) * d, cy + math.sin(a) * d
        pen.line([(px - 0.02, py), (px, py + 0.012), (px + 0.02, py)], 0.008, alpha=200)


def broadleaf(seed, count):
    pen = Pen(seed)
    r = pen.r
    places = sorted([(0.5 + (i - (count - 1) / 2) * 0.72 / max(1, count) + r.uniform(-0.03, 0.03), 0.86 - (0.16 if i % 2 else 0) + r.uniform(-0.02, 0.02)) for i in range(count)], key=lambda p: p[1])
    size = {1: 0.40, 2: 0.33, 3: 0.27, 4: 0.23, 5: 0.21}[count]
    for x, foot in places:
        ball_tree(pen, x, foot, size * r.uniform(0.9, 1.1))
    return pen.done()


def conifer(pen, x, foot, tall, wide):
    r = pen.r
    pen.line([(x, foot - tall * 0.2), (x, foot)], 0.02, swell=False)
    left, right = [], []
    tiers = 5
    for i in range(tiers):
        y0 = foot - tall + tall * 0.86 * i / tiers
        y1 = foot - tall + tall * 0.86 * (i + 1) / tiers
        w = wide * (i + 1.2) / tiers
        left += [(x - w * 0.42, y0 + 0.004), (x - w, y1 + 0.012)]
        right += [(x + w * 0.42, y0 + 0.004), (x + w * 0.96, y1 + 0.012)]
    top = (x, foot - tall)
    outline = [top] + right[1:] + left[1:][::-1]
    pen.shape(outline, PAPER)
    pen.shade([top] + right[1:] + [(x + wide * 0.1, right[-1][1])], (112, 124, 104), 0.92)
    for i in range(1, tiers):
        y = right[i * 2 - 1][1]
        w = right[i * 2 - 1][0] - x
        pen.line([(x + w * 0.1, y - 0.014), (x + w * 0.9, y + 0.002)], 0.011, alpha=220)
        pen.line([(x - w * 0.9, y + 0.002), (x - w * 0.45, y - 0.006)], 0.009, alpha=200)
    pen.line([top] + left[1:], 0.012, swell=False)
    pen.line([top] + right[1:], 0.016, swell=False)


def pines(seed, count):
    pen = Pen(seed)
    r = pen.r
    places = sorted([(0.5 + (i - (count - 1) / 2) * 0.74 / max(1, count) + r.uniform(-0.02, 0.02), 0.90 - (0.13 if i % 2 else 0) + r.uniform(-0.02, 0.02)) for i in range(count)], key=lambda p: p[1])
    tall = {1: 0.78, 2: 0.68, 3: 0.60, 4: 0.54, 5: 0.50}[count]
    for x, foot in places:
        conifer(pen, x, foot, tall * r.uniform(0.85, 1.08), tall * 0.25)
    return pen.done()


def palms(seed, count):
    pen = Pen(seed)
    r = pen.r
    for i in range(count):
        x = 0.5 + (i - (count - 1) / 2) * 0.30
        foot = 0.90 - (0.10 if i % 2 else 0)
        tall = r.uniform(0.44, 0.56)
        lean = r.uniform(-0.05, 0.07)
        top = (x + lean, foot - tall)
        pen.line([(x, foot), (x + lean * 0.4, foot - tall * 0.5), top], 0.026, swell=False)
        for a in np.linspace(-0.35, math.pi + 0.35, 8):
            reach = r.uniform(0.17, 0.22)
            tip = (top[0] + math.cos(a) * reach, top[1] - math.sin(a) * reach * 0.62 + 0.07)
            bend = (top[0] + math.cos(a) * reach * 0.55, top[1] - math.sin(a) * reach * 0.75 - 0.012)
            leaf = [top, bend, tip, (bend[0], bend[1] + 0.045)]
            pen.shape(leaf, PAPER if math.cos(a) < 0.1 else (170, 176, 140))
            pen.line([top, bend, tip], 0.015)
            pen.line([tip, (bend[0], bend[1] + 0.045), top], 0.008)
    return pen.done()


def jungle(seed):
    pen = Pen(seed)
    r = pen.r
    for i in range(6):
        ball_tree(pen, 0.225 + i * 0.11 + r.uniform(-0.02, 0.02), 0.72 + (0.13 if i % 2 else 0), r.uniform(0.22, 0.28), trunk=i % 2 == 1)
    return pen.done()


def thorn(seed, count):
    pen = Pen(seed)
    r = pen.r
    for i in range(count):
        x = 0.5 + (i - (count - 1) / 2) * 0.42
        foot = 0.86 - (0.10 if i % 2 else 0)
        tall = r.uniform(0.30, 0.38)
        for side in (-0.10, 0.02, 0.12):
            pen.line([(x, foot), (x + side * 0.3, foot - tall * 0.45), (x + side, foot - tall)], 0.016, swell=False)
        crown = [(x + 0.24 * math.cos(a), foot - tall - 0.03 - 0.085 * max(-0.25, math.sin(a))) for a in np.linspace(0, 2 * math.pi, 30)]
        pen.shape(crown, PAPER)
        pen.shade([(x + 0.02, foot - tall - 0.14), (x + 0.26, foot - tall - 0.1), (x + 0.26, foot - tall + 0.04), (x - 0.12, foot - tall + 0.02)], (140, 138, 98), 0.8)
        pen.line(crown + [crown[0]], 0.013, swell=False)
    return pen.done()


def dunes(seed, count):
    pen = Pen(seed)
    r = pen.r
    for i in range(count):
        x = 0.5 + (i - (count - 1) / 2) * (0.26 if count < 3 else 0.20) + r.uniform(-0.03, 0.03)
        y = 0.46 + i * 0.13
        w = r.uniform(0.24, 0.29)
        back = [(x - w, y + 0.10), (x - w * 0.45, y + 0.005), (x, y - 0.06), (x + w * 0.25, y - 0.05)]
        face = [(x + w * 0.25, y - 0.05), (x + w * 0.42, y + 0.03), (x + w, y + 0.10)]
        smooth = curve(back)
        smooth_face = curve(face)
        pen.shape(smooth + smooth_face, PAPER)
        inner = curve([(x + w * 0.25, y - 0.05), (x + w * 0.12, y + 0.03), (x + w * 0.35, y + 0.10)])
        pen.shade(inner + smooth_face[::-1], (196, 160, 112), 0.85)
        pen.line(smooth, 0.012)
        pen.line(smooth_face, 0.012)
        pen.line(inner, 0.009)
        for k in range(4):
            pen.line([(x - w * (0.55 - k * 0.14), y + 0.075 - k * 0.012), (x - w * (0.40 - k * 0.14), y + 0.055 - k * 0.012)], 0.007, alpha=150)
    pen.fade_foot(0.80, 0.92)
    return pen.done()


def curve(points):
    out = []
    n = len(points)
    for i in range(n - 1):
        p0, p1, p2, p3 = points[max(0, i - 1)], points[i], points[i + 1], points[min(n - 1, i + 2)]
        for s in range(10):
            t = s / 10
            out.append(tuple(0.5 * (2 * p1[k] + (p2[k] - p0[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t + (3 * p1[k] - p0[k] - 3 * p2[k] + p3[k]) * t ** 3) for k in (0, 1)))
    return out + [points[-1]]


def reeds(seed):
    pen = Pen(seed)
    r = pen.r
    for i in range(3):
        y = 0.56 + i * 0.14
        x = 0.5 + r.uniform(-0.12, 0.12)
        for k in range(7):
            a = (k - 3) * 0.20
            tall = 0.24 - abs(k - 3) * 0.035
            pen.line([(x + (k - 3) * 0.022, y), (x + (k - 3) * 0.022 + math.sin(a) * tall * 0.6, y - tall)], 0.014)
        for side in (-1, 1):
            pen.line([(x + side * 0.12, y + 0.012), (x + side * r.uniform(0.26, 0.36), y + 0.012)], 0.012, color=(58, 84, 104))
        pen.line([(x - 0.16, y + 0.035), (x + 0.14, y + 0.035)], 0.010, color=(58, 84, 104))
    return pen.done()


def tufts(seed, count, tall):
    pen = Pen(seed)
    r = pen.r
    for i in range(count):
        x = r.uniform(0.2, 0.8)
        y = 0.40 + i * 0.42 / max(1, count - 1)
        for k in range(5):
            a = (k - 2) * 0.32 + r.uniform(-0.05, 0.05)
            pen.line([(x + (k - 2) * 0.012, y), (x + math.sin(a) * tall * 0.8, y - tall * math.cos(a))], 0.012)
    return pen.done()


def stones(seed):
    pen = Pen(seed)
    r = pen.r
    for i in range(3):
        x, y, w = r.uniform(0.25, 0.75), 0.45 + i * 0.17, r.uniform(0.07, 0.11)
        rock = [(x - w, y), (x - w * 0.6, y - w * 0.9), (x + w * 0.2, y - w * 1.1), (x + w, y - w * 0.2), (x + w * 0.9, y)]
        pen.shape(rock, PAPER)
        pen.shade([(x + w * 0.1, y - w * 1.1), (x + w, y - w * 0.2), (x + w * 0.9, y), (x + w * 0.2, y)], (150, 140, 128), 0.85)
        pen.line(rock + [rock[0]], 0.012)
        pen.line([(x + w * 1.1, y + 0.01), (x + w * 1.9, y + 0.01)], 0.008)
    return pen.done()


def main():
    rows = [
        [mountain(10 + i, high=[0.24, 0.34, 0.30, 0.40, 0.20, 0.32, 0.44, 0.28][i], wide=[0.42, 0.45, 0.36, 0.40, 0.46, 0.38, 0.44, 0.47][i], lean=[0.0, -0.06, 0.04, 0.05, -0.03, 0.07, -0.05, 0.02][i]) for i in range(8)],
        [mountain(30 + i, high=[0.10, 0.18, 0.12, 0.22][i], wide=[0.42, 0.45, 0.38, 0.44][i], lean=[0.02, -0.05, 0.05, -0.02][i], snow=True) for i in range(4)]
        + [mountain(40 + i, high=[0.42, 0.36, 0.46, 0.32][i], wide=[0.40, 0.33, 0.45, 0.30][i], flat=[0.20, 0.14, 0.26, 0.10][i]) for i in range(4)],
        [hill(50 + i, [0.46, 0.52, 0.42, 0.55, 0.50, 0.48, 0.56, 0.44][i], [0.36, 0.42, 0.33, 0.40, 0.27, 0.26, 0.24, 0.30][i], [1, 1, 1, 1, 2, 2, 3, 2][i]) for i in range(8)],
        [broadleaf(60 + i, [3, 4, 5, 3, 4, 5, 2, 1][i]) for i in range(8)],
        [pines(70 + i, [3, 4, 5, 3, 4, 5, 2, 1][i]) for i in range(8)],
        [palms(80, 1), palms(81, 2), jungle(82), jungle(83), thorn(84, 1), thorn(85, 2), thorn(86, 2), thorn(87, 1)],
        [dunes(90 + i, [1, 2, 3, 2][i]) for i in range(4)] + [reeds(94 + i) for i in range(4)],
        [tufts(100 + i, [2, 3, 4, 3][i], 0.17) for i in range(4)] + [tufts(104, 3, 0.10), tufts(105, 2, 0.10), stones(106), stones(107)],
    ]
    sheet = Image.new("RGBA", (CELL * 8, CELL * 8), (*INK, 0))
    for y, row in enumerate(rows):
        for x, stamp in enumerate(row):
            sheet.paste(stamp, (x * CELL, y * CELL))
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    sheet.save(out, optimize=True)
    print(out, sheet.size)


main()
