"""Logo ve uygulama simgesi (Blender Cycles).
/opt/blender/bin/python art/logo.py icon|shield|sword_l|sword_r|text CIKTI.png [ornek]
Fikir: sovalye armasi. Capraz kilic, mavi kalkan, tepesinde fener yanan altin kule.
Katmanlari birlestirmek icin: art/logo_join.py. Yazi: Cinzel (SIL OFL 1.1)."""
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


GOLD = mat("ffbe35", .4, .3, coat=.4)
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


OUTLINE = [(-1.75, 2.1), (1.75, 2.1), (1.78, .5), (1.62, -.35), (1.2, -1.2), (.62, -1.85), (0, -2.3), (-.62, -1.85), (-1.2, -1.2), (-1.62, -.35), (-1.78, .5)]


def flat(pts, m, depth, y, bev=.03, off=0.0, smooth=0, z=0.0, holes=()):
    """Cizilen sekli kalinlastirir (one bakar)."""
    cu = bpy.data.curves.new("f", "CURVE")
    cu.dimensions, cu.fill_mode, cu.extrude, cu.offset = "2D", "BOTH", depth / 2, off
    cu.bevel_depth, cu.bevel_resolution = bev, 4
    for ring in (pts, *holes):
        sp = cu.splines.new("BEZIER" if smooth else "POLY")
        if smooth:
            sp.bezier_points.add(len(ring) - 1)
            for p, (x, zz) in zip(sp.bezier_points, ring):
                p.co = (x, zz, 0)
                p.handle_left_type = p.handle_right_type = "VECTOR" if (zz > 2 or (abs(x) < .01 and zz < 0)) else "AUTO"
        else:
            sp.points.add(len(ring) - 1)
            for p, (x, zz) in zip(sp.points, ring):
                p.co = (x, zz, 0, 1)
        sp.use_cyclic_u = True
    o = bpy.data.objects.new("f", cu)
    o.data.materials.append(m)
    o.rotation_euler.x = math.pi / 2
    o.location = (0, y, z)
    sc.collection.objects.link(o)
    return o


def field():
    """Kalkan zemini: iki ton mavi, hafif boya dokusu."""
    m = mat("2f62b8", 0, .42, coat=.35)
    nt = m.node_tree
    co, sp, mt, mx, ns = (nt.nodes.new("ShaderNode" + n) for n in ("TexCoord", "SeparateXYZ", "Math", "Mix", "TexNoise"))
    mt.operation, mt.inputs[1].default_value = "GREATER_THAN", 0
    mx.data_type = "RGBA"
    mx.inputs[6].default_value, mx.inputs[7].default_value = lin("3f7fd6"), lin("26509f")
    nt.links.new(co.outputs["Object"], sp.inputs[0])
    nt.links.new(sp.outputs[0], mt.inputs[0])
    nt.links.new(mt.outputs[0], mx.inputs[0])
    nt.links.new(mx.outputs[2], nt.nodes["Principled BSDF"].inputs["Base Color"])
    ns.inputs["Scale"].default_value = 5
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = .16
    nt.links.new(ns.outputs[0], bp.inputs["Height"])
    nt.links.new(bp.outputs[0], nt.nodes["Principled BSDF"].inputs["Normal"])
    return m


def shield(z):
    """Altin cerceveli mavi kalkan; ustunde mazgalli kule ve tepesinde yanan fener."""
    flat(OUTLINE, INK, .5, .1, .05, .16, 1, z)
    flat(OUTLINE, GOLD, .5, -.05, .1, .02, 1, z)
    flat(OUTLINE, GOLD_D, .5, -.13, .03, -.17, 1, z)
    flat(OUTLINE, field(), .5, -.17, .03, -.25, 1, z)
    keep = [(-.86, .62), (-.52, .62), (-.52, .36), (-.2, .36), (-.2, .62), (.2, .62), (.2, .36), (.52, .36), (.52, .62), (.86, .62), (.86, -.06), (.62, -.28), (.62, -.98), (.86, -1.2), (-.86, -1.2), (-.62, -.98), (-.62, -.28), (-.86, -.06)]
    door = [(-.24, -1.13), (.24, -1.13), (.24, -.72), (.17, -.55), (0, -.46), (-.17, -.55), (-.24, -.72)]
    flat(keep, INK, .3, -.38, .03, .07, 0, z + .18)
    flat(keep, GOLD, .3, -.52, .05, 0, 0, z + .18)
    flat(door, INK, .3, -.6, .01, 0, 0, z + .18)
    flame(z + .72, 1.05, .34, mat("ff5a14", emit=1.5), .4).location.y = -.75
    flame(z + .74, .7, .22, mat("ffb52a", emit=2.4), 1.3).location.y = -1.0
    flame(z + .76, .42, .12, mat("fff2b0", emit=3.4), 2.2).location.y = -1.2


def sword(s, z, a=50):
    """s: -1 sol, 1 sag. Ucu yukari ve disari bakar."""
    parts = []
    blade = [(-.24, 0), (.24, 0), (.18, 4.6), (0, 5.2), (-.18, 4.6)]
    parts.append(flat(blade, INK, .16, .1, .02, .1))
    parts.append(flat(blade, mat("c9d2de", .75, .26), .12, 0, .06))
    parts.append(flat([(-.035, .1), (.035, .1), (.03, 4.1), (-.03, 4.1)], mat("7f8b9c", .7, .35), .1, -.1, .01))
    parts.append(flat([(-.66, -.24), (.66, -.24), (.74, .05), (.5, 0), (-.5, 0), (-.74, .05)], INK, .3, .05, .02, .08))
    parts.append(flat([(-.66, -.24), (.66, -.24), (.74, .05), (.5, 0), (-.5, 0), (-.74, .05)], GOLD, .26, -.05, .05))
    parts.append(flat([(-.12, -.24), (.12, -.24), (.12, -1.1), (-.12, -1.1)], mat("6b3a20", 0, .6), .24, 0, .05))
    ball = [(math.cos(i * math.tau / 20) * .22, math.sin(i * math.tau / 20) * .22 - 1.26) for i in range(20)]
    parts.append(flat(ball, INK, .3, .08, .02, .08))
    parts.append(flat(ball, GOLD, .3, -.04, .06))
    from mathutils import Matrix
    r = Matrix.Translation((0, .75 + .2 * s, z)) @ Matrix.Rotation(math.radians(a) * s, 4, "Y") @ Matrix.Translation((0, 0, -1.0))
    bpy.context.view_layer.update()
    for o in parts:
        o.matrix_world = r @ o.matrix_world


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
    cu.font = bpy.data.fonts.load(os.path.join(HERE, "cinzel-900.ttf"))
    cu.align_x, cu.extrude, cu.bevel_depth, cu.bevel_resolution = "CENTER", ext, .035 if size > 2 else .006, 3   # kucuk yazida genis pah harfi bozar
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
    e[0].position, e[0].color = .12, lin("e88a1c")
    e[1].position, e[1].color = .8, lin("fff4c4")
    x = e.new(.48)
    x.color = lin("ffcf52")
    nt.links.new(co.outputs["Generated"], sp.inputs[0])
    nt.links.new(sp.outputs[1], rp.inputs[0])
    nt.links.new(rp.outputs[0], b.inputs["Base Color"])
    nt.links.new(rp.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = .5
    return m


def name(title, sub):
    me = word(title, 2.7, 0, 0, None)
    xs = [v.co.x for v in me.vertices]
    k = 10.6 / (max(xs) - min(xs))
    for v in me.vertices:
        v.co.x *= k
        v.co.y *= max(k, .86) if k < 1 else k
    put(me, gold_letters(), 1.12, -2.35, .008)
    put(me, mat("8a3d12", 0, .5), 1.03, -2.15, .008, .06)
    put(me, INK, 1.0, -1.85, .008, .22)
    st = word(sub, .92, 0, 0, None, ext=.05)
    xs = [v.co.x for v in st.vertices]
    k = 6.6 / (max(xs) - min(xs))
    for v in st.vertices:
        v.co.x *= k
        v.co.y *= min(k, 1.05)
    put(st, mat("fff3d2", 0, .4, emit=.3), .02, -2.8, 0)
    put(st, INK, -.02, -2.4, 0, .16)
    for s in (-1, 1):      # iki yanda ince altin cizgi
        d = [(s * 3.72, .3), (s * 4.0, .42), (s * 5.25, .33), (s * 5.25, .27), (s * 4.0, .18)]
        flat(d, INK, .1, -2.4, .02, .1)
        flat(d, GOLD, .1, -2.7, .02)


def lights():
    light("AREA", (-5, -9, 10), 900, 5, "fff2dc")
    light("AREA", (7, -7, 3), 260, 5, "c8d4ff")
    light("AREA", (0, 5, 9), 400, 4, "ffd9a0")


def layer(part):
    """Logonun tek katmani; acilis animasyonu bunlari ayri ayri oynatir."""
    if part == "shield":
        shield(4.3)
    elif part in ("sword_l", "sword_r"):
        sword(-1 if part[-1] == "l" else 1, 3.75)
    else:
        name("LAST LANTERN", "TOWER DEFENSE")
    lights()
    camera((0, -26, 4.0), (0, 0, 2.98), 12.2, 1100, 676)
    sc.render.film_transparent = True


def icon():
    shield(2.72)
    for s in (-1, 1):
        sword(s, 2.2, 45)
    m = bpy.data.materials.new("bg")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out, em = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeEmission")
    co, mp, gr, rp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeMapping"), nt.nodes.new("ShaderNodeTexGradient"), nt.nodes.new("ShaderNodeValToRGB")
    gr.gradient_type = "SPHERICAL"
    mp.inputs["Scale"].default_value = (1.35, 1.35, 1.35)
    e = rp.color_ramp.elements
    e[0].position, e[0].color = 0, lin("5b1712")
    e[1].position, e[1].color = .95, lin("ffd27a")
    for p, c in ((.3, "a32a1c"), (.6, "e2692a")):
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
    lights()
    camera((0, -17, 3.0), (0, 0, 2.72), 6.5, 1024, 1024)


if WHAT == "icon":
    icon()
else:
    layer(WHAT)
w = sc.world = bpy.data.worlds.new("w")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = lin("a9b2c8")
w.node_tree.nodes["Background"].inputs[1].default_value = .55
sc.render.engine = "CYCLES"
sc.cycles.samples = SPP
sc.cycles.use_denoising = True
sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA" if sc.render.film_transparent else "RGB"
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
