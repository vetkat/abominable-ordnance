"""Icon options for the 1.0.0 art brief: monster chow, spitter chow and the larva targeting remote.
Same materials, lighting and camera as the v1 icons.
Usage: python blender_brief.py <item> biter <out.png>
items: chow-pile, chow-brick, chow-trough, spitter-pile, spitter-brick, spitter-trough,
       remote-gun, remote-baton, remote-puck"""
import math, random
import bpy
import blender_icons as B
from blender_icons import grime_material, ellipsoid, lumpy, ITEM, OUT
from blender_items2 import cyl, torus, emission

ORANGE = (0.78, 0.36, 0.10)


def chow_mats(spitter):
    if spitter:  # chow soaked in sulfuric acid: sickly yellow-green and wet
        body = grime_material('chow', (0.42, 0.46, 0.10), rough=0.18, grime=0.9, sss=0.15, coat=0.9,
                              veins=(3.0, (0.20, 0.24, 0.03), 0.02))
    else:  # coal, sulfur and water pressed into feed: brown, lumpy, organic
        body = grime_material('chow', (0.26, 0.15, 0.07), rough=0.9, grime=1.0, sss=0.05, coat=0.0,
                              veins=(3.0, (0.12, 0.06, 0.03), 0.02))
    coal = grime_material('coal', (0.035, 0.033, 0.032), rough=0.35, grime=0.4, coat=0.5)
    sulfur = grime_material('sulfur', (0.85, 0.72, 0.12), rough=0.4, grime=0.5, coat=0.2)
    return body, coal, sulfur


def nugget(loc, s, body, rnd):
    o = ellipsoid(loc, (s * rnd.uniform(0.8, 1.25), s * rnd.uniform(0.8, 1.2), s * rnd.uniform(0.6, 0.9)), body,
                  rot=(rnd.uniform(0, 3), rnd.uniform(0, 3), rnd.uniform(0, 3)), seg=24)
    lumpy(o, s * 0.5, 0.3)
    return o


def specks(n, radius, zfun, mats, rnd, size=0.07):
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi); r = radius * math.sqrt(rnd.random())
        x, y = math.cos(a) * r, math.sin(a) * r
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=size * rnd.uniform(0.6, 1.3),
                                              location=(x, y, zfun(x, y)))
        o = bpy.context.active_object; o.data.materials.append(rnd.choice(mats))
        o.rotation_euler = (rnd.uniform(0, 3), rnd.uniform(0, 3), 0)


def pile(body, coal, sulfur, rnd, cx=0.0, cy=0.0, R=1.5, H=1.0, n=150, s=0.24):
    core = ellipsoid((cx, cy, H * 0.3), (R * 0.85, R * 0.85, H * 0.75), body, seg=32)
    lumpy(core, 0.15, 0.4)
    for i in range(n):
        a = rnd.uniform(0, 2 * math.pi); r = R * math.sqrt(rnd.random())
        z = H * max(0.0, 1 - (r / R) ** 1.6) * rnd.uniform(0.75, 1.0)
        nugget((cx + math.cos(a) * r, cy + math.sin(a) * r, z + s * 0.4), s * rnd.uniform(0.75, 1.2), body, rnd)
    specks(60, R * 0.9, lambda x, y: H * max(0.0, 1 - (math.hypot(x - cx, y - cy) / R) ** 1.6) + s * 0.8,
           [coal, coal, sulfur], rnd)


def drips(spitter, rnd, n=5, z=0.03):
    if not spitter:
        return
    acid = grime_material('acid', (0.55, 0.62, 0.08), rough=0.05, grime=0.2, coat=1.0, transmission=0.4)
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(1.2, 1.7)
        o = ellipsoid((math.cos(a) * r, math.sin(a) * r, z), (rnd.uniform(0.2, 0.4), rnd.uniform(0.15, 0.3), 0.04),
                      acid, seg=24)
        lumpy(o, 0.03, 0.6)


def chow(kind, spitter):
    rnd = random.Random(7)
    body, coal, sulfur = chow_mats(spitter)
    if kind == 'pile':
        pile(body, coal, sulfur, rnd)
        drips(spitter, rnd)
    elif kind == 'brick':  # a pressed block of feed with a few loose crumbs
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0.1, 0.62))
        o = bpy.context.active_object; o.scale = (2.2, 1.5, 1.2); o.rotation_euler = (0, 0, math.radians(18))
        bev = o.modifiers.new('bev', 'BEVEL'); bev.width = 0.18; bev.segments = 4
        o.data.materials.append(body); lumpy(o, 0.16, 0.35)
        specks(30, 1.0, lambda x, y: 1.25, [coal, coal, sulfur], rnd, size=0.08)
        for _ in range(6):
            a = rnd.uniform(0, 2 * math.pi)
            nugget((math.cos(a) * 1.55, math.sin(a) * 1.2 - 0.2, 0.12), 0.2, body, rnd)
        drips(spitter, rnd)
    else:  # trough: a rusty feed trough heaped with chow
        metal = grime_material('metal', (0.30, 0.29, 0.27), rough=0.6, grime=1.0, metallic=0.85, rust=(0.30, 0.12, 0.04), coat=0.05)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.45))
        t = bpy.context.active_object; t.scale = (3.3, 1.8, 0.9); t.rotation_euler = (0, 0, math.radians(-12))
        sol = t.modifiers.new('sol', 'SOLIDIFY'); sol.thickness = 0.1
        bev = t.modifiers.new('bev', 'BEVEL'); bev.width = 0.05; bev.segments = 2
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
        for f in t.data.polygons:
            f.select = f.normal.z > 0.9
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.delete(type='FACE'); bpy.ops.object.mode_set(mode='OBJECT')
        t.data.materials.append(metal)
        for k in (-1, 1):
            cyl(0.06, 0.95, (k * 1.55, 0, 0.45), metal, verts=16, rot=(0, 0, 0), bevel=0)
        # heap inside the trough, squashed to fit
        pile(body, coal, sulfur, rnd, R=1.15, H=0.85, n=75, s=0.32)
        for o in list(bpy.data.objects):
            if o.type == 'MESH' and o.material_slots and o.material_slots[0].material in (body, coal, sulfur):
                x, y, z = o.location
                o.location = (x * 1.35, y * 0.72, z + 0.55)
                ca, sa = math.cos(math.radians(-12)), math.sin(math.radians(-12))
                o.location = (o.location.x * ca - o.location.y * sa, o.location.x * sa + o.location.y * ca, o.location.z)
        drips(spitter, rnd, n=3)


def remote(kind):
    gun = grime_material('gunmetal', (0.22, 0.225, 0.23), rough=0.45, metallic=0.9, rust=(0.22, 0.09, 0.04), coat=0.2)
    dark = grime_material('darkmetal', (0.08, 0.08, 0.08), rough=0.6, metallic=0.6, rust=(0.15, 0.07, 0.03), coat=0.1)
    band = grime_material('band', ORANGE, rough=0.55, grime=0.9, metallic=0.2, coat=0.2)
    glass = grime_material('glass', (0.96, 0.98, 0.95), rough=0.05, grime=0.3, transmission=1.0, coat=0.3, ior=1.05, bumpk=0.1)
    glow = emission('glow', (1.0, 0.45, 0.08), 8.0)
    if kind == 'gun':  # a stubby flare pistol with a wide orange band
        r = (0, math.radians(90), math.radians(-30))
        cyl(0.42, 2.5, (0.15, 0.05, 1.05), gun, rot=r)
        cyl(0.47, 0.55, (0.05, 0.1, 1.05), band, rot=r)
        cyl(0.33, 0.12, (1.25, -0.6, 1.05), dark, rot=r)  # muzzle
        bpy.ops.mesh.primitive_cube_add(size=1, location=(-0.75, 0.45, 0.45))
        g = bpy.context.active_object; g.scale = (0.45, 0.55, 1.2); g.rotation_euler = (0, math.radians(-15), math.radians(-30))
        b = g.modifiers.new('bev', 'BEVEL'); b.width = 0.12; b.segments = 3; g.data.materials.append(dark)
        ellipsoid((-0.55, 0.35, 1.5), (0.16, 0.16, 0.12), glow, seg=24)  # signal lamp
        ellipsoid((-0.55, 0.35, 1.5), (0.22, 0.22, 0.17), glass, seg=24)
    elif kind == 'laser':  # a cat's laser pointer: a slim pen with an orange band, a button and a beam
        gunw = grime_material('gunmetal-worn', (0.21, 0.215, 0.22), rough=0.5, grime=1.0, metallic=0.9,
                              rust=(0.22, 0.09, 0.04), coat=0.2)
        red = emission('laser', (1.0, 0.04, 0.02), 3.0)
        dot = emission('laser-dot', (1.0, 0.06, 0.03), 5.0)
        parts = []
        parts.append(cyl(0.27, 3.2, (0, 0, 0), gunw))
        bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=0.27, radius2=0.15, depth=0.45, location=(0, 0, 1.82))
        tip = bpy.context.active_object; tip.data.materials.append(gunw); parts.append(tip)
        parts.append(cyl(0.16, 0.08, (0, 0, 2.07), dark, bevel=0.01))
        parts.append(ellipsoid((0, 0, 2.11), (0.09, 0.09, 0.05), red, seg=16))
        parts.append(cyl(0.29, 0.5, (0, 0, 0.35), band, bevel=0.02))
        parts.append(cyl(0.285, 0.14, (0, 0, -1.62), dark, bevel=0.03))
        for k in range(6):  # knurled grip
            parts.append(torus(0.275, 0.025, (0, 0, -1.25 + k * 0.13), dark))
        parts.append(ellipsoid((0, 0.27, 0.95), (0.11, 0.06, 0.2), band, seg=16))  # push button
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -0.33, -0.75))  # pocket clip
        clip = bpy.context.active_object; clip.scale = (0.13, 0.04, 1.3)
        cb = clip.modifiers.new('bev', 'BEVEL'); cb.width = 0.02; cb.segments = 2
        clip.data.materials.append(dark); parts.append(clip)
        beam = cyl(0.055, 2.0, (0, 0, 3.1), red, verts=16, bevel=0)
        parts.append(beam)
        parts.append(ellipsoid((0, 0, 2.15), (0.16, 0.16, 0.16), grime_material('flare', (1.0, 0.4, 0.3), rough=0.1,
                                grime=0.0, transmission=1.0, ior=1.0), seg=16))
        bpy.ops.object.empty_add(location=(0, 0, 0)); e = bpy.context.active_object
        for o in parts:
            o.location.z -= 1.2
            o.parent = e
        e.scale = (0.78, 0.78, 0.62)
        e.rotation_euler = (math.radians(68), 0, math.radians(-128)); e.location = (0, 0, 0.9)
    elif kind == 'baton':  # a hand-held tube with a lens, like a signal flare launcher
        r = (math.radians(55), 0, math.radians(35))
        cyl(0.36, 3.3, (0, 0, 1.0), gun, rot=r)
        for off in (-0.55, 0.05):
            cyl(0.4, 0.38, (off * 0.47, off * -0.67, 1.0 + off * 0.82), band, rot=r)
        cyl(0.42, 0.25, (0.78, -1.1, 1.95), dark, rot=r)
        ellipsoid((0.86, -1.22, 2.05), (0.26, 0.26, 0.26), glow, seg=24)
        ellipsoid((0.86, -1.22, 2.05), (0.32, 0.32, 0.32), glass, seg=32)
        for k in range(5):  # grip rings
            t = -0.9 - k * 0.14
            torus(0.37, 0.04, (t * -0.47 + 0.0, t * 0.67, 1.0 + t * 0.82 * -1), dark, rot=r)
    else:  # puck: a squat round transmitter with a glass dome, a dial and an antenna stub
        cyl(1.25, 0.55, (0, 0, 0.3), gun, bevel=0.1)
        cyl(1.28, 0.22, (0, 0, 0.3), band, bevel=0.03)
        cyl(0.55, 0.12, (0, 0, 0.62), dark, bevel=0.03)
        ellipsoid((0, 0, 0.7), (0.32, 0.32, 0.28), glow, seg=24)
        dome = ellipsoid((0, 0, 0.68), (0.5, 0.5, 0.42), glass, seg=48)
        for k in range(8):
            a = k / 8 * 2 * math.pi
            ellipsoid((math.cos(a) * 1.0, math.sin(a) * 1.0, 0.6), (0.07, 0.07, 0.05), dark, seg=12)
        cyl(0.07, 0.9, (0.75, 0.55, 0.95), dark, verts=16, bevel=0)
        ellipsoid((0.75, 0.55, 1.42), (0.11, 0.11, 0.11), dark, seg=16)


def flare_stick():
    """The lure flare: a short gunmetal tube with an orange band, burning at the top. It stands where it landed."""
    import os
    gunw = grime_material('gunmetal-grimy', (0.19, 0.19, 0.19), rough=0.65, grime=1.0, metallic=0.8,
                          rust=(0.34, 0.13, 0.04), coat=0.05)
    dark = grime_material('darkmetal', (0.07, 0.07, 0.07), rough=0.7, metallic=0.6, rust=(0.2, 0.08, 0.03), coat=0.05)
    band = grime_material('band-grimy', (0.62, 0.28, 0.08), rough=0.7, grime=1.0, metallic=0.2, coat=0.05)
    soot = grime_material('soot', (0.025, 0.022, 0.02), rough=0.95, grime=0.6, coat=0.0)
    fire = emission('flare-fire', (1.0, 0.42, 0.08), 6.0)
    tilt = [float(v) for v in os.environ.get('TILT', '14,-8').split(',')]
    parts = [cyl(0.2, 2.4, (0, 0, 0), gunw), cyl(0.22, 0.4, (0, 0, 0.3), band, bevel=0.02),
             cyl(0.23, 0.14, (0, 0, -1.15), dark, bevel=0.02)]
    for k in range(4):  # fins at the foot
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, -0.95))
        f = bpy.context.active_object; f.scale = (0.03, 0.8, 0.45); f.rotation_euler = (0, 0, k * math.pi / 4 * 2)
        f.data.materials.append(dark); parts.append(f)
    parts.append(cyl(0.205, 0.5, (0, 0, 0.98), soot, bevel=0.01))  # soot below the burning end
    parts.append(torus(0.19, 0.035, (0, 0, 1.22), soot))  # charred rim
    parts.append(ellipsoid((0, 0, 1.25), (0.17, 0.17, 0.14), fire, seg=24))
    bpy.ops.object.empty_add(location=(0, 0, 0)); e = bpy.context.active_object
    for o in parts:
        o.parent = e
    e.rotation_euler = (math.radians(tilt[0]), math.radians(tilt[1]), 0); e.location = (0, 0, 1.2)


if __name__ == "__main__":
    B.reset(); B.lights(); B.camera()
    bpy.context.scene.cycles.samples = 64
    base, kind = ITEM.split('-')
    if base == 'remote':
        remote(kind)
    elif base == 'flare':
        flare_stick()
    else:
        chow(kind, base == 'spitter')
    B.render_to(OUT)
