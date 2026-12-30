from pathlib import Path
import sys

if not __debug__:
    raise RuntimeError("Run without -O for input validation")
import struct, hashlib, zipfile

root = Path(__file__).resolve().parent
title = "010019A01E2F2000"
bid = "8275FBE1EC5191C279F3A943AD8524F4BAB087A3"
dest = root / "hold-L" / title
src = Path(sys.argv[1])
d = src.read_bytes()
assert d[:4] == b"NSO0" and d[64:84].hex().upper() == bid
sha = lambda a: hashlib.sha256(a).digest()
for i in range(3):
    _, v, n = struct.unpack_from("<III", d, 16 + 16 * i)
    assert sha(d[256 + v : 256 + v + n]) == d[160 + 32 * i : 192 + 32 * i]
with zipfile.ZipFile(root / "dist" / "Prime4PauseSave-1.1.0-Switch.zip") as z:
    patch = z.read("atmosphere/exefs_patches/Prime4PauseSave/" + bid + ".ips")
assert (
    sha(patch).hex()
    == "3ce97d3333518909ef34ff3b04a3b265c89fc9a1d7c0c0d9537d6a9a4359b2f8"
)
img = bytearray(d[: 256 + v + n])
j = 5
while j < len(patch) - 4:
    pos, size = struct.unpack_from(">IH", patch, j)
    assert 256 <= pos < pos + size <= 256 + 0x138F000
    img[pos : pos + size] = patch[j + 6 : j + 6 + size]
    j += 6 + size
assert j == len(patch) - 4
struct.pack_into("<I", img, 12, 0x38)
struct.pack_into("<I", img, 24, 0x138F000)
struct.pack_into("<II", img, 28, 0, 0x138F100)
struct.pack_into("<I", img, 44, 0)
for i in range(3):
    _, v, n = struct.unpack_from("<III", img, 16 + 16 * i)
    struct.pack_into("<I", img, 16 + i * 16, 256 + v)
    struct.pack_into("<I", img, 96 + i * 4, n)
    img[160 + i * 32 : 192 + i * 32] = sha(img[256 + v : 256 + v + n])
(dest / "exefs").mkdir(parents=True, exist_ok=True)
(dest / "config.ini").write_bytes(b"[override_config]\noverride_key=L\n")
(dest / "exefs/main").write_bytes(img)
print(len(img), sha(img).hex())
