"""Faz brilhar o que é verde-água vivo na textura (runas, cristais, visores)."""
import bpy
import numpy as np


def acender(material, forca=2.0, sat_min=0.5):
    nos = material.node_tree.nodes
    bsdf = next(n for n in nos if n.type == 'BSDF_PRINCIPLED')
    pilha, img = [bsdf.inputs['Base Color']], None
    while pilha and img is None:
        for l in pilha.pop().links:
            if l.from_node.type == 'TEX_IMAGE':
                img = l.from_node.image
            else:
                pilha += list(l.from_node.inputs)
    w, h = img.size
    p = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(p)
    p = p.reshape(-1, 4)
    c = p[:, :3]
    mx, mn = c.max(1), c.min(1)
    sat = (mx - mn) / np.maximum(mx, 1e-4)
    agua = (c[:, 1] > c[:, 0] * 1.5) & (c[:, 2] > c[:, 0] * 1.4)
    vermelho = (c[:, 0] > c[:, 1] * 2.6) & (c[:, 0] > c[:, 2] * 2.2)
    agua = vermelho if vermelho.sum() > 4 * agua.sum() else agua
    m = np.clip((sat - sat_min) / .2, 0, 1) * np.clip((mx - .35) / .25, 0, 1) * agua
    e = p.copy()
    e[:, :3] = c * m[:, None]
    e[:, 3] = 1
    nova = bpy.data.images.new(img.name + '_luz', w, h)
    nova.pixels.foreach_set(e.ravel())
    nova.scale(w // 2, h // 2)
    nova.pack()
    t = nos.new('ShaderNodeTexImage')
    t.image = nova
    material.node_tree.links.new(t.outputs['Color'], bsdf.inputs['Emission Color'])
    bsdf.inputs['Emission Strength'].default_value = forca
