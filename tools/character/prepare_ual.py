"""Regenerate the CC0 rig with Python and NumPy. See docs/character/README.md."""
import struct, json, numpy as np, sys, copy, hashlib
from pathlib import Path
raw = Path(sys.argv[1]).read_bytes()
if hashlib.sha256(raw).hexdigest() != '69591853d817488edaa8fd9bf8fc1d821eaeaf789f8627b3cd23b41c4ed67997':
    raise ValueError('Expected UAL1_Standard.glb without root motion')
size = struct.unpack_from('<I', raw, 12)[0]
d = json.loads(raw[20:20 + size])
buf = raw[28 + size:]
out = bytearray()
views = []
acc = []


# Copy aligned accessors, dropping unused clips and redundant tracks.
def put(i, edit=None):
    a = d['accessors'][i].copy()
    v = d['bufferViews'][a['bufferView']].copy()
    start = v.get('byteOffset', 0)
    b = buf[start:start + v['byteLength']]
    if edit:
        values = np.frombuffer(b, dtype='<f4').copy().reshape(a['count'], -1)
        edit(values)
        if 'min' in a:
            a.update(min=values.min(0).tolist(), max=values.max(0).tolist())
        b = values.tobytes()
    v['byteOffset'] = len(out)
    out.extend(b)
    out.extend(bytes(-len(out) % 4))
    a['bufferView'] = len(views)
    views.append(v)
    acc.append(a)
    return len(acc) - 1
for sk in d['skins']:
    sk['inverseBindMatrices'] = put(sk['inverseBindMatrices'])
for m in d['meshes']:
    for p in m['primitives']:
        p['indices'] = put(p['indices'])
        p['attributes'] = {k: put(v) for k, v in p['attributes'].items()}

# Existing names and timing windows are part of the game contract.
clips = {
    'Idle': ('Idle_Loop', 2.5),
    'Walk': ('Walk_Loop', 0.94),
    'Run': ('Sprint_Loop', 0.67),
    'Attack': ('Sword_Attack', 0.64),
    'Attack2': ('Sword_Attack', 0.58),
    'Idle_Attacking': ('Sword_Idle', 1.67),
    'RecieveHit': ('Hit_Chest', 0.34),
    'RecieveHit_Attacking': ('Hit_Head', 0.34),
    'Roll': ('Roll', 0.95),
    'PickUp': ('PickUp_Table', 0.83),
    'Death': ('Death01', 2.4)}
anims = []
for name, (src, length) in clips.items():
    a = copy.deepcopy(next((a for a in d['animations'] if a['name'] == src)))
    a['name'] = name
    ch = []
    sa = []
    times = {}
    for c in a['channels']:
        target = c['target']
        bone = d['nodes'][target['node']]['name']
        if target['path'] == 'scale' or (target['path'] == 'translation' and bone not in ['root', 'pelvis']):
            continue
        s = a['samplers'][c['sampler']]

        def retime(x):
            x[:] *= length / x[-1, 0]
        if s['input'] not in times:
            times[s['input']] = put(s['input'], retime)
        s['input'] = times[s['input']]
        s['output'] = put(s['output'])
        c['sampler'] = len(sa)
        ch.append(c)
        sa.append(s)
    a.update(channels=ch, samplers=sa)
    anims.append(a)
d.update(animations=anims, accessors=acc, bufferViews=views, buffers=[{'byteLength': len(out)}])
j = json.dumps(d, separators=(',', ':')).encode()
j += b' ' * (-len(j) % 4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 28 + len(j) + len(out), len(j), b'JSON') + j + struct.pack('<I4s', len(out), b'BIN\x00') + out)
