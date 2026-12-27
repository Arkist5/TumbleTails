"""A baggage rack with a working wind-up semaphore.

The post foot sits at zero. Swing the arm around Y at y=.67 m. The two
small bags have their pivots at the middle of the load for Jolt.

blender -b -t 2 --factory-startup -P godot/art/adventure/freight/build_platform.py
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "rail")]
from works import (  # noqa: E402
    BRASS, COCOA, CORAL, CREAM, ENAMEL, GILT,
    GODOT, GOLD, INK, MILK, NIGHT, PALE, PORT, RED, SATIN, TEAL,
    TAU, TWINS, X, Z, Rail, clean, finish, materials, turn,
)
from luggage import hat_box, suitcase  # noqa: E402


OUT = GODOT / "adventure/express/platform.glb"


def post():
    g = Rail()
    g.turned((0, 0, 0),
             [(0, 0), (.43, 0), (.50, .04), (.5, .16), (.43, .19),
              (.34, .24), (.34, .38), (.29, .42), (.29, .95), (0, .95)],
             INK, ENAMEL, 28)
    for h, r, d in ((.12,.51,.071), (.34,.37,.043), (.97,.42,.088), (1.24,.35,.093)):
        g.drum((0,h,0), r, d, BRASS, .016, GILT, 28)
    for a in np.arange(10) * TAU / 10:
        g.drum((.4*math.sin(a), .198, .4*math.cos(a)), .046, .047, GOLD, .012, GILT, 6)
    g.drum((0,1.094,0),.34,.197,RED,.014,ENAMEL,26)
    # Grille and protecting peaked roof. The light itself is a separate lens.
    g.drum((0,1.342,0),.414,.103,NIGHT,.04,ENAMEL,28)
    for i in range(4):
        r = turn(TAU*(i+.5)/4)
        g.rod(r @ (0,1.38,.31),r @ (0,1.95,.31),.035,BRASS,GILT,7)
    g.turned((0,0,0),[(0,1.91),(.471,1.91),(.47,1.98),(.371,2.021),(.148,2.18),(0,2.18)],
             NIGHT,ENAMEL,28)
    g.drum((0,1.963,0),.485,.07,GOLD,.019,GILT,28)
    g.orb((0,2.18,0),(.097,.107,.097),GOLD,GILT,14)
    # Two tiny brass crossed flags. They also help read the top from above.
    for d in TWINS:
        g.rod((0,2.19,0),(d*.25,2.365,0),.039,BRASS,GILT)
        g.rod((d*.25,2.365,0),(d*.25,2.445,0),.053,GOLD,GILT)
        g.plaque((d*.345,2.449,0),[(-d*.09,-.096), (d*.14,0),(-d*.09,.104)],
                 .059,CORAL,.012)
    return g


def lantern():
    g = Rail()
    g.turned((0,0,0),[(0,1.378),(.247,1.378),(.299,1.46),(.299,1.842),(.238,1.93),(0,1.93)],
             MILK,SATIN,24)
    return g


def boom():
    """A thick striped safety cushion over a brass boom, four metres to the end."""
    g = Rail()
    g.drum((0,0,0), .389,.529,BRASS,.045,GILT,24)
    g.drum((0,0,0), .413,.337,COCOA,.036,SATIN,24)
    g.drum((2.08,0,0), .131,3.75,NIGHT,.028,ENAMEL,14,X)
    for i in range(8):
        x = .543 + i*.44
        g.drum((x,0,0), .231 if i%2 else .244, .453,
               CORAL if i%2 else CREAM,.046,SATIN,18,X)
        g.drum((x-.057,0,0), .242 if i%2 else .255, .027,
               RED if i%2 else PALE,.008,SATIN,18,X)
    for x in (.35, 3.86):
        g.drum((x,0,0),.287,.115,BRASS,.021,GILT,22,X)
    # A broad red padded stop sewn over the end with a star on each cheek.
    g.orb((4.005,0,0),(.408,.349,.364),PORT,SATIN,22,12)
    g.orb((4.026,0,0),(.397,.308,.392),CORAL,SATIN,22,12)
    for d in TWINS:
        g.drum((4.021,0,d*.361),.211,.047,NIGHT,.013,ENAMEL,20,Z)
        g.hoop((4.021,0,d*.387),.20,.012,BRASS,GILT,18,Z)
        g.star((4.021,0,d*.394),.16,PALE,GILT,turn(0 if d>0 else math.pi))
    return g


def case():
    g = Rail()
    # A saturated turquoise shell separates throwable cases from the piles.
    g.place(suitcase(1.36,.49,.824,TEAL,NIGHT,GOLD),spin=turn(math.pi))
    return g


def hat():
    g = Rail()
    g.place(hat_box(),(0,-.274,0))
    return g


def main():
    parts = {"roost": post, "signal": lantern, "boom": boom, "case": case, "hatbox": hat}
    checking = "--check" in sys.argv
    if not checking:
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        palette = materials()
    for title, sculpt in parts.items():
        model = clean(sculpt())
        v, f, c, uv = model.arrays()
        low, high = v.min(0), v.max(0)
        print(f"{title} {len(f)} faces, {low.round(3)} to {high.round(3)}")
        assert len(f) < 10000 and np.isfinite(v).all()
        if title == "boom":
            assert high[0] < 4.46 and abs(low[1]) < .39
        if not checking:
            finish(title,model,palette,28)
    if not checking:
        bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True,
                                  export_materials="EXPORT", export_animations=False,
                                  export_cameras=False, export_lights=False, export_texcoords=False,
                                  export_tangents=False, export_apply=False, export_extras=False,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False)


if __name__ == "__main__":
    main()
