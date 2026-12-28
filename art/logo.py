"""Logo ve uygulama simgesi (Blender Cycles).
/opt/blender/bin/python art/logo.py icon|tr|en|emblem CIKTI.png [ornek]
Fikir: kale burcu bicimli altin fener. Icindeki alev oyunun adidir."""
import math, os, sys
import bpy
from mathutils import Vector

WHAT, OUT = sys.argv[1], os.path.abspath(sys.argv[2])
SPP = int(sys.argv[3]) if len(sys.argv) > 3 else 96
HERE = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def lin(h):
    return tuple((c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))) + (1,)


def mat(h, metal=0.0, rough=.4, emit=0.0, coat=0.0):
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(h)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    if emit:
        b.inputs["Emission Color"].default_value = lin(h)
        b.inputs["Emission Strength"].default_value = emit
    return m


GOLD = mat("ffb52a", .55, .28, coat=.4)
GOLD_D = mat("d97a14", .5, .35)
STONE = mat("b9bdd6", 0, .6)
STONE_D = mat("7a7da6", 0, .7)
ROOF = mat("2f6fe0", 0, .35, coat=.5)
ROOF_D = mat("1f49a8", 0, .4)
INK = mat("2a1638", 0, .8)


def finish(o, m, bev=.03, smooth=True):
    o.data.materials.append(m)
    if bev:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bev, 3, "ANGLE"
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = True
        o.modifiers.new("n", "WEIGHTED_NORMAL").keep_sharp = True
    return o


def lathe(prof, m, seg=8, bev=.03, turn=0.0, smooth=False):
    v, f = [], []
    for r, z in prof:
        for i in range(seg):
            a = math.tau * (i + .5) / seg + turn
            v.append((math.cos(a) * r, math.sin(a) * r, z))
    n = len(prof)
    for k in range(n - 1):
        for i in range(seg):
            j = (i + 1) % seg
            f.append((k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i))
    f += [tuple(reversed(range(seg))), tuple(range((n - 1) * seg, n * seg))]
    me = bpy.data.meshes.new("l")
    me.from_pydata(v, [], f)
    o = bpy.data.objects.new("l", me)
    sc.collection.objects.link(o)
    return finish(o, m, bev, smooth)


def cube(loc, size, m, rz=0.0, bev=.03):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(0, 0, rz))
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, m, bev)


def flame(z, h, r, m, seed, lean=0.0):
    prof = [(0.02, 0), (.62, .08), (.95, .24), (1, .36), (.82, .54), (.5, .72), (.24, .87), (.02, 1)]
    o = lathe([(a * r, z + b * h) for a, b in prof], m, 24, 0, smooth=True)
    for v in o.data.vertices:
        t = (v.co.z - z) / h
        v.co.x += math.sin(t * 5.2 + seed) * .16 * r * t + lean * t * t
        v.co.y *= .8
    s = o.modifiers.new("s", "SUBSURF")
    s.levels = s.render_levels = 2
    return o


def lantern():
    """Yukseklik yaklasik 4.6, merkez x=y=0."""
    lathe([(1.42, 0), (1.5, .1), (1.5, .3), (1.3, .42)], STONE_D, bev=.05)
    lathe([(1.3, .4), (1.36, .48), (1.36, .66), (1.2, .74)], GOLD, bev=.04)
    for i in range(8):                                  # altin direkler
        a = math.tau * (i + .5) / 8
        cube((math.cos(a) * 1.12, math.sin(a) * 1.12, 1.62), (.17, .17, 1.9), GOLD, a, .04)
    lathe([(1.2, 2.5), (1.36, 2.56), (1.36, 2.72), (1.5, 2.86)], GOLD, bev=.04)
    lathe([(1.5, 2.84), (1.62, 2.92), (1.62, 3.12), (1.3, 3.13)], STONE, bev=.05)
    for i in range(8):                                  # burc disleri
        a = math.tau * i / 8
        r = 1.42
        cube((math.cos(a) * r, math.sin(a) * r, 3.3), (.3, .56, .5), STONE, a, .05)
    lathe([(1.12, 3.1), (1.16, 3.3), (.66, 4.05), (.2, 4.62), (.1, 4.7)], ROOF, bev=.04)
    lathe([(1.2, 3.28), (1.24, 3.36), (1.12, 3.46), (1.0, 3.42)], GOLD_D, bev=.02)
    lathe([(.16, 4.6), (.24, 4.7), (.16, 4.84), (.05, 4.9)], GOLD, 16, .02, smooth=True)
    bpy.ops.mesh.primitive_torus_add(major_radius=.34, minor_radius=.09, major_segments=40, minor_segments=14, location=(0, 0, 5.18), rotation=(math.pi / 2, 0, 0))
    finish(bpy.context.object, GOLD, 0)
    flame(.74, 1.86, .84, mat("ff5312", emit=1.6), .4)
    o = flame(.76, 1.38, .6, mat("ff9d1c", emit=2.6), 1.3)
    o.location.y = -.42
    o = flame(.8, .88, .36, mat("fff0a0", emit=4.0), 2.2)
    o.location.y = -.75


def light(kind, loc, power, size, col, target=(0, 0, 2)):
    d = bpy.data.lights.new("l", kind)
    d.energy, d.color = power, lin(col)[:3]
    if kind == "AREA":
        d.size = size
    else:
        d.shadow_soft_size = size
    o = bpy.data.objects.new("l", d)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o)


def camera(loc, target, width, x, y):
    c = bpy.data.cameras.new("c")
    o = bpy.data.objects.new("c", c)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    d = (Vector(target) - Vector(loc)).length
    c.lens, c.sensor_width = 36 * d / width, 36
    sc.collection.objects.link(o)
    sc.camera = o
    sc.render.resolution_x, sc.render.resolution_y = x, y


def word(t, size, z, y, m, arc=0.0, ext=.16):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size = t, size
    cu.font = bpy.data.fonts.load(os.environ["FONT"])
    cu.align_x, cu.extrude, cu.bevel_depth, cu.bevel_resolution = "CENTER", ext, .035, 3
    cu.space_character = 1.04
    o = bpy.data.objects.new("t", cu)
    sc.collection.objects.link(o)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o)
    return me


def put(me, m, z, y, arc, grow=0.0):
    o = bpy.data.objects.new("w", me.copy())
    o.data.materials.clear()
    o.data.materials.append(m)
    if grow:
        import bmesh
        # Kalin dis hat: harfin cevresine esit kalinlikta kabuk.
        r = o.modifiers.new("r", "REMESH")
        r.mode, r.voxel_size = "VOXEL", .035
        d = o.modifiers.new("d", "DISPLACE")
        d.strength, d.mid_level = grow, 0
        s = o.modifiers.new("s", "CORRECTIVE_SMOOTH")
        s.iterations, s.use_only_smooth = 6, True
        r2 = o.modifiers.new("r2", "REMESH")
        r2.mode, r2.voxel_size, r2.use_smooth_shade = "VOXEL", .035, True
    o.rotation_euler.x = math.pi / 2
    o.location = (0, y, z)
    sc.collection.objects.link(o)
    if arc:
        for v in o.data.vertices:
            k = v.co.x
            v.co.y -= arc * k * k
    return o


def gold_letters():
    """Yukaridan asagi sari -> turuncu gecis."""
    m = mat("ffc21f", 0, .4, coat=.25)
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    co = nt.nodes.new("ShaderNodeTexCoord")
    sp = nt.nodes.new("ShaderNodeSeparateXYZ")
    rp = nt.nodes.new("ShaderNodeValToRGB")
    e = rp.color_ramp.elements
    e[0].position, e[0].color = .12, lin("ff7a10")
    e[1].position, e[1].color = .8, lin("fff08a")
    x = e.new(.48)
    x.color = lin("ffc21f")
    nt.links.new(co.outputs["Generated"], sp.inputs[0])
    nt.links.new(sp.outputs[1], rp.inputs[0])
    nt.links.new(rp.outputs[0], b.inputs["Base Color"])
    nt.links.new(rp.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = .5
    return m


def logo(name, sub):
    lantern()
    for o in list(sc.objects):
        o.scale = [v * .86 for v in o.scale]
        o.location = (o.location.x * .86, o.location.y * .86, o.location.z * .86 + 1.45)
    size = 2.7
    me = word(name, size, 0, 0, None)
    w = me.vertices and max(v.co.x for v in me.vertices) - min(v.co.x for v in me.vertices)
    k = 10.4 / w
    for v in me.vertices:
        v.co.x *= k
        v.co.y *= max(k, .8) if k < 1 else k
    top = max(v.co.y for v in me.vertices)
    base = 1.05 if top > 1.7 else 1.25
    arc = .012
    put(me, gold_letters(), base, -2.35, arc)
    put(me, mat("a63a10", 0, .5), base - .1, -2.15, arc, .07)
    put(me, INK, base - .13, -1.85, arc, .24)
    # Alt kurdele
    rb = mat("d8392b", 0, .45, coat=.3)
    rd = mat("8e1f22", 0, .6)
    for s in (-1, 1):
        cube((s * 3.72, -2.1, .12), (1.25, .2, .74), rd, bev=.05)
    cube((0, -2.6, .3), (6.9, .3, .98), rb, bev=.08)
    cube((0, -2.42, .3), (7.1, .3, 1.1), INK, bev=.08)
    st = word(sub, .98, 0, 0, None, ext=.05)
    sw = max(v.co.x for v in st.vertices) - min(v.co.x for v in st.vertices)
    if sw > 6.3:
        for v in st.vertices:
            v.co.x *= 6.3 / sw
    put(st, mat("fff3d2", 0, .4, emit=.25), .06, -2.8, 0)
    light("AREA", (-5, -9, 10), 900, 5, "fff2dc")
    light("AREA", (7, -7, 3), 260, 5, "9fb8ff")
    light("AREA", (0, 5, 9), 500, 4, "ffb060")
    camera((0, -26, 4.0), (0, 0, 2.72), 11.9, 1400, 860)
    sc.render.film_transparent = True


def icon():
    lantern()
    for i, (x, h) in enumerate([(-3.0, 1.9), (-2.12, 2.3), (2.12, 2.3), (3.0, 1.9)]):   # iki yanda sur kazıklari
        lathe([(.46, -1.6), (.46, h - .75), (.03, h)], mat("7a4a2c" if i % 2 else "8a5532", 0, .7), 10, .03).location = (x, .7, -.4)
    cube((0, 1.0, .35), (9, .3, .36), mat("5a331f", 0, .7))
    m = bpy.data.materials.new("bg")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out, em = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeEmission")
    co, mp, gr, rp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeMapping"), nt.nodes.new("ShaderNodeTexGradient"), nt.nodes.new("ShaderNodeValToRGB")
    gr.gradient_type = "SPHERICAL"
    mp.inputs["Location"].default_value = (0, .02, 0)
    mp.inputs["Scale"].default_value = (1.5, 1.5, 1.5)
    e = rp.color_ramp.elements
    e[0].position, e[0].color = 0, lin("2b1a66")
    e[1].position, e[1].color = 1, lin("ffd06a")
    for p, c in ((.3, "4a2a94"), (.58, "a83a8c"), (.8, "ff7a3a")):
        e.new(p).color = lin(c)
    nt.links.new(co.outputs["Object"], mp.inputs[0])
    nt.links.new(mp.outputs[0], gr.inputs[0])
    nt.links.new(gr.outputs[0], rp.inputs[0])
    nt.links.new(rp.outputs[0], em.inputs[0])
    nt.links.new(em.outputs[0], out.inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 5, 2.4), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.object
    o.scale = (13, 13, 1)
    o.data.materials.append(m)
    sp = mat("ffc24a", emit=3)
    for x, z, r in ((-2.2, 3.9, .1), (-1.75, 4.75, .06), (2.15, 4.3, .09), (1.7, 5.0, .05), (-2.45, 3.1, .05), (2.5, 3.5, .06)):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=r, location=(x, -.5, z))
        bpy.context.object.data.materials.append(sp)
    light("AREA", (-4, -8, 9), 900, 4, "fff0da")
    light("AREA", (6, -5, 2), 300, 4, "8aa6ff")
    light("AREA", (0, 4, 7), 700, 3, "ffa050")
    light("POINT", (0, -2.2, 1.7), 90, .5, "ff9a3a")
    camera((0, -17, 4.6), (0, 0, 2.72), 6.15, 1024, 1024)


def emblem():
    lantern()
    light("AREA", (-4, -8, 9), 900, 4, "fff0da")
    light("AREA", (6, -5, 2), 300, 4, "8aa6ff")
    light("AREA", (0, 4, 7), 700, 3, "ffa050")
    camera((0, -17, 4.6), (0, 0, 2.7), 6.0, 512, 512)
    sc.render.film_transparent = True


if WHAT == "icon":
    icon()
elif WHAT == "emblem":
    emblem()
else:
    logo(*{"tr": ("SON FENER", "KALE SAVUNMASI"), "en": ("LAST LANTERN", "CASTLE DEFENSE")}[WHAT])
w = sc.world = bpy.data.worlds.new("w")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = lin("8f86c8")
w.node_tree.nodes["Background"].inputs[1].default_value = .55
sc.render.engine = "CYCLES"
sc.cycles.samples = SPP
sc.cycles.use_denoising = True
sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA" if sc.render.film_transparent else "RGB"
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
