"""Brunnen, Totenschrein, Salzkarren und Glutpfanne für die gewundenen Gänge."""

from math import cos, pi, sin, tau
from pathlib import Path
import sys
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import export
from vault import Module, rotate, disk, SIDES, IRON, OAK, COPPER, BRASS, GOLD, DARK, PALE, STONE

PATINA = "357e79"
SLATE = "515260"
GLASS = "49bcb9"


def tracery():
    """Flaches Maßwerk aus vier gespiegelten Ranken um einen geschliffenen Stein."""
    m = Module()
    m.box((0, .026, 0), (1.97, .057, .88), IRON, "iron", bevel=.027)
    m.box((0, .057, 0), (1.87, .028, .78), "253e41", bevel=.012)
    for sign in SIDES:
        m.box((0, .071, sign*.393), (1.83, .029, .029), BRASS, "brass")
        for side in SIDES:
            path = [(0.01, .31), (.25, .17), (.49, .06), (.68, .06), (.79, .128),
                    (.79, .218), (.7, .268), (.617, .222), (.62, .16)]
            m.tube([(sign*x, .081, side*z) for x, z in path], .024, GOLD, "brass", sides=4)
            for x, z in [(.22, .294), (.419, .204), (.85, .3)]:
                m.box((sign*x, .079, side*z), (.106, .034, .065), BRASS, "brass",
                      rotate(-side*sign*.42), bevel=.007)
    m.box((0, .093, 0), (.424, .056, .424), GOLD, "brass", rotate(pi/4))
    m.box((0, .123, 0), (.31, .038, .31), PATINA, "brass", rotate(pi/4))
    m.box((0, .145, 0), (.177, .047, .177), GLASS, "eye", rotate(pi/4), bevel=.021)
    m.build("Tracery", occlusion=.064)


def fountain():
    m = Module()
    # Behauene, versetzte Keilsteine um das untere Becken.
    m.profile((0, 0, 0), [(0, 1.43), (.14, 1.43), (.21, 1.32), (.25, 1.24)], SLATE)
    for i in range(16):
        a = i * tau / 16
        frame = rotate(a)
        m.arc((0, .35, 0), 1.15, .26, .36, a, .383, STONE if i % 3 else PALE, bevel=.023)
        m.arc((0, .58, 0), 1.16, .33, .13, a + pi/16, .386, PALE, bevel=.016)
        m.box(frame @ Vector((0, .36, 1.29)), (.205, .205, .046), PATINA, "brass",
              frame @ rotate(pi/4, "Z"))
        m.box(frame @ Vector((0, .36, 1.32)), (.123, .123, .04), GOLD, "brass",
              frame @ rotate(pi/4, "Z"))
        m.arc((0, .645, 0), 1.163, .04, .011, a + pi/16, .365, BRASS, "brass")
        seat = rotate(a + pi/16)
        m.box(seat @ Vector((0, .657, 1.162)), (.147, .035, .147), IRON, "iron",
              seat @ rotate(pi/4))
        m.box(seat @ Vector((0, .681, 1.162)), (.092, .021, .092),
              GLASS if i % 2 else GOLD, "eye" if i % 2 else "brass", seat @ rotate(pi/4))
        for sign in SIDES:
            m.tube([seat @ Vector((x*sign, .652, z)) for x, z in
                    [(.064, 1.2), (.14, 1.247), (.178, 1.21), (.15, 1.19)]],
                   .012, BRASS, "brass", sides=4)
        # Kanneluren am Fuß und Treibarbeit auf der Glockenhaube.
        m.beam(frame @ Vector((0, .278, .414)), frame @ Vector((0, .644, .414)),
               .048, BRASS, kind="brass")
        m.tube([frame @ Vector((0, y, z)) for y, z in
                [(1.89, .26), (2.024, .207), (2.154, .145), (2.206, .1)]],
               [.021, .012, .012, .017], GOLD if i % 2 else PATINA, "brass", sides=4)
    m.profile((0, 0, 0), [(.485, 1.294), (.524, 1.305), (.54, 1.24)], BRASS, "brass", caps=False)
    m.profile((0, 0, 0), [(.23, .42), (.67, .42), (.78, .29), (.85, .21), (1.24, .21),
                          (1.35, .39), (1.43, .58), (1.53, .69), (1.61, .69),
                          (1.61, .57), (1.5, .47), (1.42, .24)], PATINA, "brass")
    for height, radius in [(.69, .44), (.85, .26), (1.2, .26), (1.56, .71), (1.645, .68)]:
        m.profile((0, height, 0), [(-.035, radius-.044), (0, radius), (.034, radius-.044)],
                  GOLD, "brass", caps=False)
    m.profile((0, 0, 0), [(1.37, .18), (1.75, .19), (1.82, .31), (1.87, .31), (1.88, .26),
                          (2.15, .15), (2.19, .1), (2.28, .09)], BRASS, "brass")
    m.loop((0, 2.37, 0), .106, .14, .034, GOLD, rotate(pi/4))
    m.profile((0, 1.76, 0), [(-.047, .195), (0, .23), (.049, .195)], DARK, "iron")
    m.oval((0, 2.365, 0), (.063, .091, .063), GLASS, "eye")
    jets = Module()
    for i in range(8):
        frame = rotate(i * pi/4)
        m.beam(frame @ Vector((0, .87, .21)), frame @ Vector((0, 1.22, .21)), .053, GOLD, kind="brass")
        m.tube([frame @ Vector(p) for p in [(0, 1.37, .41), (0, 1.49, .63), (0, 1.49, .751)]],
               [.09, .064, .071], BRASS, "brass")
        m.profile(frame @ Vector((0, 1.49, .742)),
                  [(-.033, .089), (.006, .092), (.027, .062), (.027, .039)],
                  GOLD, "brass", frame=frame @ rotate(pi/2, "X"), caps=False)
        for side in SIDES:
            m.tube([frame @ Vector((side*x, y, z)) for x, y, z in
                    [(.044, 1.45, .716), (.085, 1.58, .685), (.139, 1.644, .659),
                     (.198, 1.693, .624), (.244, 1.728, .602)]],
                   [.032, .027, .022, .018, .009], GOLD, "brass")
        # Gleichförmiger Ausfluss aus jedem Schnabel, danach freier Fall.
        jets.tube([frame @ Vector((0, 1.49 - 1.03*t*t, .765 + .16*t))
                   for t in (j/16 for j in range(17))], [.035 - .013*j/16 for j in range(17)], "99d9dd")
    m.build("Font", occlusion=.18)
    jets.build("Streams")


def shrine():
    m = Module()
    for h, width, tint in [(.12, 2.36, SLATE), (.31, 2.19, STONE), (.52, 2.04, PALE)]:
        m.box((0, h, 0), (width, .23, width*.6), tint, bevel=.034)
    m.box((0, 1.26, -.28), (1.81, 1.42, .5), DARK, bevel=.045)
    for side in SIDES:
        x = .88*side
        m.profile((x, 0, -.22), [(.48, .19), (.81, .19), (.9, .12), (1.81, .12),
                                  (1.96, .19), (2.04, .19), (2.5, .016)], PALE)
        for h in [.78, 1.84, 2.05]:
            m.profile((x, h, -.22), [(-.035, .2), (.035, .2)], BRASS, "brass")
        m.beam((.85*side, 1.94, -.28), (0, 2.66, -.28), .158, STONE, .48, bevel=.02)
        m.beam((.8*side, 1.91, .004), (0, 2.57, .004), .041, GOLD, kind="brass")
        for j in range(5):
            stud = side*(.195+.143*j)
            m.box((stud, .311, .668), (.08, .08, .033), BRASS, "brass", rotate(pi/4, "Z"))
        for j in range(4):
            m.profile((x, 2.108+j*.086, -.22),
                      [(0, .182-.031*j), (.037, .172-.031*j)], COPPER, "brass")
    # Rosette, Speichen und halb freigelegter Glockenguss.
    disk(m, (0, 1.85, 0), .58, .34, SLATE, "bone")
    m.loop((0, 1.85, .02), .55, .55, .043, BRASS)
    for i in range(8):
        turn = rotate(i*pi/4, "Z")
        p = Vector((0, 1.85, .04)) + turn @ Vector((0, .354, 0))
        m.loop(p, .117, .177, .019, GOLD, turn)
        m.box(p, (.087, .173, .061), GLASS if i % 2 else "e98930", "eye", turn, bevel=.024)
    disk(m, (0, 1.85, .092), .142, .14, BRASS)
    disk(m, (0, 1.85, .113), .084, .046, GLASS, "eye")
    m.profile((0, .86, .242), [(0, .354), (.077, .354), (.19, .27), (.51, .194),
                              (.58, .124), (.61, .064)], PATINA, "brass")
    m.loop((0, 1.52, .23), .064, .09, .018, BRASS)
    for h, r in [(.872, .363), (.933, .363), (1.278, .227)]:
        m.profile((0, h, .242), [(-.017, r), (.017, r)], GOLD, "brass", caps=False)
    m.oval((0, .81, .242), (.067, .099, .067), BRASS, "brass")
    for x in [-.89, -.73, -.53, .57, .75, .87]:
        y = [.4, .26, .55][round(10*abs(x)) % 3]
        m.profile((x, .61, .38), [(0, .059), (y, .055)], "e7d5ab")
        m.profile((x, .626, .38), [(0, .091), (.024, .093), (.068, .064)], BRASS, "brass")
        m.tube([(x, .61+y, .38), (x, .596+y, .432), (x, .5+y, .445)],
               [.017, .024, .012], "f9e3be")
        m.oval((x, .65+y, .38), (.024, .077, .024), "ffb032", "eye")
    m.build("Votive", occlusion=.16)


def cart():
    m = Module()
    for x in [-.65, .65]:
        m.beam((x, .445, -.6), (x, .445, .6), .138, IRON, kind="iron")
    for side in SIDES:
        z = side*.55
        m.box((0, .075, z), (2.36, .15, .12), IRON, "iron")
        for x in [-.65, .65]:
            p = Vector((x, .445, z))
            m.loop(p, .304, .304, .053, IRON)
            hub = p + Vector((0, 0, side*.092))
            m.profile(hub, [(-.18, .112), (0, .112), (.023, .079), (.04, .057)],
                      BRASS, "brass", frame=rotate(side*pi/2, "X"))
            m.loop(p + Vector((0, 0, side*.05)), .303, .303, .014, COPPER)
            for i in range(8):
                m.beam(p, p + Vector((.3*sin(i*pi/4), .3*cos(i*pi/4), 0)), .04, OAK)
        for j in range(4):
            m.box((0, .756 + j*.14, z*(.77 + .078*j)), (2, .132, .077), OAK if j%2 else "765036")
        for x in [-.87, 0, .87]:
            m.beam((x, .62, side*.43), (x, 1.32, side*.631), .078, IRON, kind="iron")
            for y in [.728, 1.214]:
                m.oval((x, y, side*(.293+y*.292)), (.047, .047, .034), GOLD)
        m.box((side*.956, .96, 0), (.08, .641, 1.046), DARK)
        for x in [-.92, .92]:
            m.box((x, 1.248, side*.57), (.188, .095, .117), COPPER, "brass", bevel=.016)
        for i in range(13):
            u = i/12
            y = 1.214 - .234*sin(pi*u)
            twist = rotate(-.72*cos(pi*u), "Z") @ rotate(pi/2 if i%2 else 0, "X")
            m.loop((.87*u, y, side*.659), .053, .03, .009, BRASS, twist)
    m.box((0, .65, 0), (2.08, .115, 1.02), IRON, "iron")
    for i in range(19):
        x, z = (i%5 - 2)*.34, (i//5 - 1.5)*.216
        h = .46 + .12*((i*7)%6)
        tilt = rotate(x*.46, "Z") @ rotate(z*.6, "X")
        rows = [[Vector((x, 1.09, z)) + tilt @ Vector((r*cos(j*pi/3), y, r*sin(j*pi/3)))
                 for j in range(6)] for y, r in [(0, .1), (h*.76, .163), (h, .018)]]
        m.grid(rows, ["9bd9e7", "669baa", "d3f7e9"][i%3], "eye" if i%5 == 1 else "bone")
        if i%3:
            for j in range(2):
                p = Vector((x, 1.09, z)) + tilt @ Vector((.154, .54*h, (j-.5)*.11))
                m.box(p, (.082, .19+.115*j, .088), "99c9dd", "bone",
                      tilt @ rotate(-.36*j, "Z"), bevel=.016)
    m.build("SaltCart", occlusion=.145)


def crucible():
    m = Module()
    m.box((0, .104, 0), (2.36, .208, 1.48), SLATE, bevel=.04)
    for side in SIDES:
        for sign in SIDES:
            m.beam((side*1.03, .14, sign*.56), (side*.84, 1.25, 0), .162, IRON, kind="iron")
        m.box((side*.91, .29, 0), (.35, .24, 1.37), COPPER, "brass")
        axle = rotate(pi/2, "Z")
        m.profile((side*.82, 1.19, 0), [(-.27, .144), (.27, .144)], BRASS, "brass", frame=axle)
        m.loop((side*1.047, 1.19, 0), .418, .418, .043, COPPER, rotate(pi/2))
        for i in range(6):
            m.beam((side*1.047, 1.19, 0), (side*1.047, 1.19+.41*cos(i*pi/3), .41*sin(i*pi/3)),
                   .058, BRASS, kind="brass")
    m.profile((0, 0, 0), [(.37, .37), (.56, .49), (1.52, .685), (1.58, .67),
                          (1.58, .57), (.54, .31)], IRON, "iron")
    for y, r in [(.55, .52), (.79, .58), (1.37, .7), (1.54, .722)]:
        m.profile((0, y, 0), [(-.054, r-.034), (-.035, r), (.035, r), (.054, r-.026)], COPPER, "brass", caps=False)
    for i in range(16):
        frame = rotate(i*tau/16)
        m.arc((0, 1.08, 0), .609, .055, .408, i*tau/16, .121, "fc6519", "eye")
        for y, r in [(.79, .574), (1.37, .696)]:
            m.oval(frame @ Vector((0, y, r)), (.041, .041, .04), GOLD, "brass")
        m.box(frame @ Vector((0, 1.084, .635)), (.075, .38, .048), IRON, "iron",
              frame @ rotate(.21, "X"))
    m.profile((0, 1.45, 0), [(0, .563), (.03, .561)], "ff7629", "eye")
    for i in range(24):
        frame = rotate(i*2.4)
        p = frame @ Vector((0, 1.483, .105+.018*i))
        m.box(p, (.13, .036, .081), DARK if i%3 else "ffd56c",
              "iron" if i%3 else "eye", frame @ rotate(.19, "X"))
    m.build("Smelter", occlusion=.154)


if __name__ == "__main__":
    fountain()
    shrine()
    cart()
    crucible()
    tracery()
    export("cloister")
