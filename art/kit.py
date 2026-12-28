"""Karakter modelleme yardimcilari (Blender / bpy 5.x).
Eksenler: Z yukari, karakter -Y yonune bakar, sag eli -X tarafindadir.
Renkler ham sRGB olarak kose rengine yazilir; oyundaki toon.gdshader bunu bekler.
Alfa: 1.0 normal, 0.8 metal, 0.5 kendinden isikli."""
import math, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler, Quaternion
from mathutils.bvhtree import BVHTree


def hexc(h, a=1.0):
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def lum(c, k):
    return tuple(max(0, min(1, v * k)) for v in c[:3]) + (c[3],)


class Model:
    def __init__(self, name):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name = name
        self.parts = []

    def _add(self, bm, col, weights, smooth=True, grad=0.0, mods=()):
        me = bpy.data.meshes.new("p")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("p", me)
        bpy.context.collection.objects.link(ob)
        for m in mods:
            md = ob.modifiers.new(m[0], m[0])
            for k, v in m[1].items():
                setattr(md, k, v)
        if mods:
            dg = bpy.context.evaluated_depsgraph_get()
            new = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
            ob.modifiers.clear()
            ob.data = me = new
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        zs = [v.co.z for v in me.vertices] or [0]
        lo, hi = min(zs), max(zs)
        for v in me.vertices:
            k = 1 + grad * ((v.co.z - lo) / max(hi - lo, 1e-4) - 0.5) * 2
            c = col(v.co) if callable(col) else col
            ca.data[v.index].color = lum(c, k)
        if isinstance(weights, str):
            w0 = weights
            weights = lambda p: {w0: 1.0}
        for v in me.vertices:
            for b, w in weights(v.co).items():
                if w > 0.001:
                    vg = ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)
                    vg.add([v.index], w, "REPLACE")
        for p in me.polygons:
            p.use_smooth = smooth
        self.parts.append(ob)
        return ob

    # --- sekiller
    def ball(self, loc, r, col, w, scale=(1, 1, 1), rot=(0, 0, 0), seg=16, rings=10, **k):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
        bm.transform(Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), Vector(scale)))
        return self._add(bm, col, w, **k)

    def box(self, loc, size, col, w, rot=(0, 0, 0), bevel=0.03, seg=2, taper=1.0, **k):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            if v.co.z > 0:
                v.co.x *= taper
                v.co.y *= taper
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if bevel:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=seg, profile=0.6, affect="EDGES")
        bm.transform(Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), None))
        return self._add(bm, col, w, **k)

    def lathe(self, loc, prof, col, w, rot=(0, 0, 0), scale=(1, 1, 1), seg=20, wave=None, **k):
        """prof: (yaricap, z). wave(aci, t) -> yaricap carpani (kumas kivrimi)."""
        bm = bmesh.new()
        rows = []
        for i, (r, z) in enumerate(prof):
            t = i / max(len(prof) - 1, 1)
            if r < 1e-4:
                rows.append([bm.verts.new((0, 0, z))])
            else:
                rows.append([bm.verts.new((math.cos(a) * r * (wave(a, t) if wave else 1),
                                           math.sin(a) * r * (wave(a, t) if wave else 1), z))
                             for a in (math.tau * s / seg for s in range(seg))])
        for a, b in zip(rows, rows[1:]):
            for s in range(seg):
                q = [a[s % len(a)], a[(s + 1) % len(a)], b[(s + 1) % len(b)], b[s % len(b)]]
                q = list(dict.fromkeys(q))
                if len(q) > 2:
                    bm.faces.new(q)
        bm.transform(Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), Vector(scale)))
        return self._add(bm, col, w, **k)

    def tube(self, pts, radii, col, w, seg=10, flat=1.0, up=(0, 0, 1), steps=3, **k):
        """Noktalar boyunca kalinligi degisen boru: kol, sac, sakal, yay..."""
        P = [Vector(p) for p in pts]
        R = list(radii)
        fine, fr = [], []
        for i in range(len(P) - 1):
            p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
            for s in range(steps):
                t = s / steps
                fine.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
                fr.append(R[i] + (R[i + 1] - R[i]) * (t * t * (3 - 2 * t)))
        fine.append(P[-1])
        fr.append(R[-1])
        bm = bmesh.new()
        rings = []
        u = Vector(up)
        for i, p in enumerate(fine):
            d = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).normalized()
            x = d.cross(u)
            if x.length < 0.05:
                x = d.cross(Vector((0, 1, 0)))
            x.normalize()
            y = x.cross(d).normalized()
            rings.append([bm.verts.new(p + (x * math.cos(a) + y * math.sin(a) * flat) * max(fr[i], 0.002))
                          for a in (math.tau * s / seg for s in range(seg))])
        for a, b in zip(rings, rings[1:]):
            for s in range(seg):
                bm.faces.new((a[s], a[(s + 1) % seg], b[(s + 1) % seg], b[s]))
        bm.faces.new(rings[0])
        bm.faces.new(rings[-1])
        return self._add(bm, col, w, **k)

    def plate(self, outline, thick, col, w, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0.015, dome=0.0, seg=1, scale=1.0, **k):
        """XZ duzleminde cizilen seklin kalinlastirilmis hali; on yuz -Y."""
        bm = bmesh.new()
        n = len(outline)
        cx = sum(p[0] for p in outline) / n
        cz = sum(p[1] for p in outline) / n
        rm = max(math.hypot(x - cx, z - cz) for x, z in outline)
        sides = []
        for y in (-thick / 2, thick / 2):
            loops = []
            for f in (1.0, 0.6):
                loops.append([bm.verts.new((cx + (x - cx) * f, y - dome * (1 - (math.hypot(x - cx, z - cz) * f / rm) ** 2), cz + (z - cz) * f)) for x, z in outline])
            c = bm.verts.new((cx, y - dome, cz))
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((loops[0][i], loops[0][j], loops[1][j], loops[1][i]))
                bm.faces.new((loops[1][i], loops[1][j], c))
            sides.append(loops[0])
        rim = []
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((sides[0][i], sides[0][j], sides[1][j], sides[1][i]))
            rim += [e for e in sides[0][i].link_edges if e.other_vert(sides[0][i]) == sides[0][j]]
            rim += [e for e in sides[1][i].link_edges if e.other_vert(sides[1][i]) == sides[1][j]]
        if bevel:
            bmesh.ops.bevel(bm, geom=rim, offset=bevel, segments=seg, affect="EDGES")
        bm.transform(Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), Vector((scale,) * 3)))
        return self._add(bm, col, w, **k)

    def sheet(self, fn, nu, nv, thick, col, w, **k):
        """fn(u, v) -> nokta. Pelerin ve etek icin kalin kumas."""
        bm = bmesh.new()
        g = [[bm.verts.new(fn(u / (nu - 1), v / (nv - 1))) for u in range(nu)] for v in range(nv)]
        for v in range(nv - 1):
            for u in range(nu - 1):
                bm.faces.new((g[v][u], g[v][u + 1], g[v + 1][u + 1], g[v + 1][u]))
        return self._add(bm, col, w, mods=[("SOLIDIFY", {"thickness": thick, "offset": 0.0})], **k)

    # --- birlestirme
    def finish(self, bones, clips, out, preview=None, height=2.0):
        me = self._join()
        self._occlusion(me.data)
        arm = self._rig(bones)
        me.parent = arm
        md = me.modifiers.new("Armature", "ARMATURE")
        md.object = arm
        self._material(me)
        for name, (frames, keys) in clips.items():
            self._clip(arm, name, frames, keys)
        print("%s: %d ucgen" % (self.name, sum(len(p.vertices) - 2 for p in me.data.polygons)))
        bpy.context.scene.render.fps = 30
        bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False,
                                  export_animation_mode="ACTIONS", export_vertex_color="ACTIVE", export_all_vertex_colors=True,
                                  export_materials="NONE", export_skins=True, export_normals=True, export_tangents=False,
                                  export_texcoords=False, export_force_sampling=True, export_optimize_animation_size=True)
        self.arm, self.mesh = arm, me

    def _join(self):
        bpy.ops.object.select_all(action="DESELECT")
        for o in self.parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = "Body"
        # Keskin kenarlar duz, geri kalan yumusak.
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(getattr(self, "sharp", 42)))
        for m in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        return ob

    def _occlusion(self, me, rays=56, dist=0.55, power=1.0):
        """Kuytu yerleri koyultur; oyunda bedava derinlik hissi verir."""
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        tree = BVHTree.FromBMesh(bm)
        bm.free()
        rnd = random.Random(3)
        dirs = []
        while len(dirs) < rays:
            d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
            if 0.1 < d.length < 1:
                dirs.append(d.normalized())
        ca = me.color_attributes["Col"]
        for v in me.vertices:
            n = v.normal
            hit = tot = 0.0
            for d in dirs:
                c = d.dot(n)
                if c < 0:
                    d, c = -d, -c
                tot += c
                h = tree.ray_cast(v.co + n * 0.012, d, dist)
                if h[0] is not None:
                    hit += c * (1 - 0.6 * h[3] / dist)
            o = hit / tot * power
            c = ca.data[v.index].color
            if c[3] < 0.6:
                continue
            if c[3] > 0.9 and c[0] > 0.88 and 0.6 < c[1] < 0.8:
                o *= 0.45   # ten rengi kararmasin
            if c[3] < 0.9:
                o *= 0.6    # metal parlak kalsin
            ca.data[v.index].color = (c[0] * (1 - 0.72 * o), c[1] * (1 - 0.78 * o), c[2] * (1 - 0.62 * o), c[3])

    def _rig(self, bones):
        ad = bpy.data.armatures.new("Rig")
        arm = bpy.data.objects.new("Rig", ad)
        bpy.context.collection.objects.link(arm)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for name, (parent, head, tail) in bones.items():
            b = ad.edit_bones.new(name)
            b.head, b.tail = head, tail
            if parent:
                b.parent = ad.edit_bones[parent]
        bpy.ops.object.mode_set(mode="POSE")
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
        return arm

    def _clip(self, arm, name, frames, keys):
        """keys: {kemik: [(kare, (rx, ry, rz) derece, (dx, dy, dz) istege bagli), ...]}
        Donusler model eksenlerindedir, kemik yerel ekseni dusunulmez."""
        for pb in arm.pose.bones:
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        ad = arm.animation_data or arm.animation_data_create()
        ad.action = act
        for pb in arm.pose.bones:
            rest = pb.bone.matrix_local.to_3x3()
            last = None
            for key in keys.get(pb.name, [(0, (0, 0, 0))]):
                q = Euler([math.radians(a) for a in key[1]]).to_matrix()
                quat = (rest.inverted() @ q @ rest).to_quaternion()
                if last and last.dot(quat) < 0:
                    quat.negate()
                last = quat
                pb.rotation_quaternion = quat
                pb.keyframe_insert("rotation_quaternion", frame=key[0])
                if len(key) > 2:
                    pb.location = rest.inverted() @ Vector(key[2])
                    pb.keyframe_insert("location", frame=key[0])
        act.use_frame_range = True
        act.frame_start, act.frame_end = 0, frames

    def _material(self, ob):
        m = bpy.data.materials.new("Toon")
        m.use_nodes = True
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        at = nt.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "Col"
        ga = nt.nodes.new("ShaderNodeGamma")
        ga.inputs[1].default_value = 2.2
        nt.links.new(at.outputs[0], ga.inputs[0])
        nt.links.new(ga.outputs[0], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.6
        lt = nt.nodes.new("ShaderNodeMath")
        lt.operation = "LESS_THAN"
        lt.inputs[1].default_value = 0.6
        nt.links.new(at.outputs[1], lt.inputs[0])
        nt.links.new(ga.outputs[0], bsdf.inputs["Emission Color"])
        nt.links.new(lt.outputs[0], bsdf.inputs["Emission Strength"])
        ob.data.materials.clear()
        ob.data.materials.append(m)


def render(model, path, clip=None, frame=0, yaw=25, pitch=12, size=(420, 520), dist=6.2, target=1.0):
    sc = bpy.context.scene
    if clip:
        model.arm.animation_data.action = bpy.data.actions[clip]
        sc.frame_set(frame)
    if "Cam" not in bpy.data.objects:
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
        cam.data.lens = 70
        sc.collection.objects.link(cam)
        sc.camera = cam
        for n, e, rot, col in (("Key", 3.4, (50, 0, 35), (1, .95, .85)), ("Fill", 1.2, (60, 0, -60), (.7, .8, 1)), ("Back", 2.0, (-50, 0, 20), (.8, .85, 1))):
            l = bpy.data.objects.new(n, bpy.data.lights.new(n, "SUN"))
            l.data.energy, l.data.color, l.data.angle = e, col, .3
            l.rotation_euler = [math.radians(a) for a in rot]
            sc.collection.objects.link(l)
        w = bpy.data.worlds.new("W")
        sc.world = w
        w.use_nodes = True
        bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
        bg.inputs[0].default_value = (.35, .55, .42, 1)
        bg.inputs[1].default_value = .7
        sc.render.engine = "CYCLES"
        sc.cycles.samples = 12
        sc.cycles.use_denoising = False
        sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects["Cam"]
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p)))
    cam.location = Vector((0, 0, target)) + d * dist
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
