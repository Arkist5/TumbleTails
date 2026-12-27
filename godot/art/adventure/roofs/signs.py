"""Shopfront painting, drawn by hand so it has no font or texture dependency."""
from brick import *  # noqa: F403

# A sign painter's strokes. Separate paths with a space.
LETTER = {
    "A": "062046 1333", "B": "06003041423303 3344453606", "C": "401001051646",
    "D": "06002041452506", "E": "40000646 0323", "F": "060040 0323",
    "H": "0006 0343 4046", "I": "0020 1016 0626", "L": "000646", "M": "0600234046",
    "N": "06004640", "O": "100104163645413010", "P": "06003041423303", "R": "06003041423303 2346",
    "S": "40100102133344453606", "T": "0040 2026", "U": "000516364540",
    "V": "002640", "É": "40000646 0323",
}
NAMES = ("MIEL", "ROSE", "CAFÉ", "PAIN", "THÉ", "SUCRE", "LUNE", "CHOU")


def lettering(word, pos, h, ink=HONEY):
    # Square stroke ends are part of the painted alphabet.
    advance = .886
    with at(pos, scale=h):
        for i, ch in enumerate(word):
            for path in LETTER[ch].split():
                pts = np.array([[int(path[j]) / 6., .5 - int(path[j + 1]) / 6., .0]
                                for j in range(0, len(path), 2)])
                if ch == "I":
                    pts[:, 0] += 1. / 6.
                pts[:, 0] += (i - (len(word) - 1) * .5) * advance - 1. / 3.
                for a, b in zip(pts[:-1], pts[1:]):
                    line(a, b, .135, ink)
            if ch == "É":
                u = (i - (len(word) - 1) * .5) * advance
                line((u, .68, 0.), (u + .206, .84, 0.), .125, ink)


def line(a, b, width, ink):
    direction = unit(np.asarray(b) - a)
    u = np.cross(Z, direction) * width * .5
    p, q = a - direction * width * .42, b + direction * width * .42
    quad([p - u, q - u, q + u, p + u], ink, WARM)


def icon(index, pos, radius):
    with at(pos, scale=radius):
        if index % 4 == 0:
            # Honey bee.
            for s in (-1, 1):
                disk((s * .337, .278, .0), (.339, .437), MILK, WARM, 9)
            disk((0., -.13, .032), (.79, .484), GOLD, WARM, 13)
            for x in (-.28, .144):
                panel((x, -.138, .061), .184, .833, MAHOGANY)
            disk((-.541, -.106, .094), .073, IRON, STONE, 6)
        elif index % 4 == 1:
            # Strawberry.
            face(ZERO, [(-.589, .072), (-.422, .331), (.414, .345), (.63, .127),
                        (.543, -.211), (.039, -.735), (-.182, -.677), (-.527, -.294)], BERRY, WARM)
            for x in (-.327, 0., .327):
                disk((x, .434 - abs(x) * .31, .034), (.245, .202), LEAF, FLOWER, 8)
            for x, y in ((0., -.349), (-.281, -.02), (.226, .038)):
                disk((x, y, .048), (.054, .085), HONEY, WARM, 5)
        elif index % 4 == 2:
            # Tea bowl with steam.
            disk((.518, -.049, .0), .286, MILK, WARM, 9)
            disk((.518, -.049, .029), .187, BRONZE, SHINE, 9)
            face(Z * .055, [(-.682, .157), (.57, .157), (.535, -.235), (.283, -.499),
                            (-.376, -.499), (-.613, -.239)], MILK, WARM)
            panel((-.046, -.607, .0), 1.37, .115, HONEY, WARM)
            for x in (-.286, .119):
                for a, b in zip(((x, .286, .0), (x + .096, .496, .0)),
                                ((x + .096, .496, .0), (x - .043, .69, .0))):
                    line(a, b, .09, MILK)
        else:
            # A scored loaf.
            with at(rotation=turn(roll=.47)):
                disk(ZERO, (.928, .354), GOLD, WARM, 16)
                for x in (-.379, -.005, .35):
                    line((x - .07, .17, .044), (x + .116, -.037, .044), .114, MILK)


def sign(index, pos, width, color, label=None):
    with at(pos, scale=width):
        tile(ZERO, (1., .292, .072), GOLD, SHINE, underside=True)
        panel((0., 0., .042), .951, .246, color)
        lettering(label or NAMES[index % len(NAMES)], (0., -.008, .053), .155)
        for s in (-1., 1.):
            star((s * .406, .0, .061), .044, HONEY, 4, WARM)


def awning(pos, width, reach, color, pieces=9):
    """Curved candy stripe panels and a hand-cut scalloped valance."""
    d = width / pieces
    with at(pos):
        for i in range(pieces):
            left = width * -.5 + i * d
            right = left + d
            tint = MILK if i % 2 else color
            rows = []
            for z, y in ((0., .0), (.44, -.05), (.807, -.24), (1., -.493)):
                rows.append([[left, y * reach, z * reach], [right, y * reach, z * reach]])
            sheet(rows, tint, STONE, close=False, flip=True)
            a = np.linspace(0., pi, 6)
            edge = np.column_stack([d * .5 * np.cos(a), -.182 * np.sin(a) - .133])
            face((left + .5 * d, -.492 * reach, reach), np.vstack([[-.5 * d, 0.], [.5 * d, 0.], edge]), tint)
        for s in (-1., 1.):
            x = s * width * .491
            beam((x, -.83 * reach, .0), (x, -.51 * reach, reach), .058, GOLD)
