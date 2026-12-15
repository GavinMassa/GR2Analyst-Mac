"""Extract the first RT_GROUP_ICON from a PE file as a .ico. Usage: exe_icon.py in.exe out.ico"""
import struct, sys

data = open(sys.argv[1], 'rb').read()
pe = struct.unpack_from('<I', data, 0x3c)[0]
nsec = struct.unpack_from('<H', data, pe + 6)[0]
optsize = struct.unpack_from('<H', data, pe + 20)[0]
opt = pe + 24
magic = struct.unpack_from('<H', data, opt)[0]
dd = opt + (96 if magic == 0x10b else 112)
rsrc_rva = struct.unpack_from('<I', data, dd + 2 * 8)[0]
sections = []
for i in range(nsec):
    s = opt + optsize + i * 40
    vsize, va, rawsize, rawptr = struct.unpack_from('<IIII', data, s + 8)
    sections.append((va, max(vsize, rawsize), rawptr))

def off(rva):
    for va, size, raw in sections:
        if va <= rva < va + size:
            return rva - va + raw
    raise ValueError(hex(rva))

base = off(rsrc_rva)

def entries(dir_off):
    named, ids = struct.unpack_from('<HH', data, dir_off + 12)
    for i in range(named + ids):
        yield struct.unpack_from('<II', data, dir_off + 16 + i * 8)

def leaf(target):
    while target & 0x80000000:
        target = next(entries(base + (target & 0x7fffffff)))[1]
    rva, size = struct.unpack_from('<II', data, base + target)
    return data[off(rva):off(rva) + size]

types = dict(entries(base))
icons = dict(entries(base + (types[3] & 0x7fffffff)))
group = leaf(next(entries(base + (types[14] & 0x7fffffff)))[1])
count = struct.unpack_from('<H', group, 4)[0]
imgs = []
for i in range(count):
    w, h, cc, r, planes, bpp, size, nid = struct.unpack_from('<BBBBHHIH', group, 6 + i * 14)
    imgs.append(((w, h, cc, r, planes, bpp), leaf(icons[nid])))
out = struct.pack('<HHH', 0, 1, len(imgs))
pos = 6 + 16 * len(imgs)
for hdr, img in imgs:
    out += struct.pack('<BBBBHHII', *hdr, len(img), pos)
    pos += len(img)
out += b''.join(img for _, img in imgs)
open(sys.argv[2], 'wb').write(out)
