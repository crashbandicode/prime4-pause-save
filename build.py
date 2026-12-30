from pathlib import Path
import struct, subprocess, tempfile

root = Path(__file__).resolve().parent
import sys, os, hashlib, shutil, zipfile

if not __debug__:
    raise RuntimeError("Run without -O for input validation")
bid = "8275FBE1EC5191C279F3A943AD8524F4BAB087A3"
image = Path(sys.argv[1]).read_bytes()
if image[64:84].hex().upper() != bid:
    raise ValueError("wrong game version")
text = image[256:]
lld = (
    os.environ.get("LLD")
    or shutil.which("ld.lld")
    or next((Path.home() / ".rustup/toolchains").glob("*/lib/rustlib/*/bin/rust-lld"))
)
# Compact a consecutive NVN lookup sequence, retaining every call and its order.
first = 0xA24614
count = 150
end = first + 24 * count - 4


def word(a):
    return struct.unpack_from("<I", text, a)[0]


def page(a, r):
    x = word(a)
    assert x & 0x9F00001F == 0x90000000 | r
    return (a & ~4095) + (((x >> 5 & 524287) * 4 + (x >> 29 & 3)) << 12)


def table():
    rows = []
    for i in range(count):
        a = first + 24 * i
        assert word(a + 4) & 0xFFC003FF == 0x91000021
        assert word(a + 8) & 0xFFC003FF == 0xF9000100
        assert word(a + 12) == 0xAA1403E0 and word(a + 16) == 0xD63F0260
        key = page(a, 1) + (word(a + 4) >> 10 & 4095)
        assert text[key : key + 3] == b"nvn"
        dst = page(a - 4, 8) + (word(a + 8) >> 10 & 4095) * 8
        assert 0x182D000 <= dst < 0x182F000
        rows.append(f" .word {key - first},{dst - first}")
    return "\n".join(rows)


def build():
    with tempfile.TemporaryDirectory() as temp:
        wd = Path(temp)
        (wd / "table.S").write_text(table())
        (wd / "layout.ld").write_text("""scratch = 0x1825060;
resume_pad = 0x182e4c;
resume_tick = 0x24e84;
actor_resume = 0xc3f098;
body_resume = 0xc300e0;
reset = scratch + 64;
save = 0x82ada0;
resume_lookup = 0xa25420;
done_return = 0x24ec4;
nvn = 0x182d000;
SECTIONS { . = 0xa24614; .hud : SUBALIGN(4) { *(.hud) } . = 0x138ee20; .text : { *(.text) } }""")
        subprocess.run(
            ["clang", "--target=aarch64-none-elf", "-c", root / "pause.S", "-o", "p.o"],
            cwd=wd,
            check=True,
        )
        subprocess.run(
            [
                lld,
                "-flavor",
                "gnu",
                "-T",
                "layout.ld",
                "--oformat=binary",
                "p.o",
                "-o",
                "payload",
            ],
            cwd=wd,
            check=True,
        )
        symbols = {
            v[2]: int(v[0], 16)
            for line in subprocess.check_output(
                ["nm", "p.o"], cwd=wd, text=True
            ).splitlines()
            if len(v := line.split()) == 3
        }
        raw = (wd / "payload").read_bytes()
        blob = raw[0x138EE20 - first :]
        hud = raw[: end - first]
        assert (
            len(blob) == 480 and hud[:4].hex() == "f55bbea9" and hud[-12:] == bytes(12)
        )
    if len(blob) > 480 or any(text[0x138EE20:0x138F000]):
        raise ValueError("invalid code padding")
    out = bytearray(b"IPS32")

    def put(addr, data):
        out.extend(struct.pack(">IH", addr + 256, len(data)) + data)

    for addr, old, name in [
        (0x24EC0, "a80a1b39", "save_done"),
        (0xC54D4, "00013fd6", "frame"),
        (0xC3F094, "091040f9", "actor_hook"),
        (0xC300DC, "8087426d", "body_hook"),
        (0x182E48, "f60300aa", "pad"),
        (0x24E80, "800e47f8", "tick"),
        (0x2CB41C, "00013fd6", "reload_hook"),
    ]:
        dest = (first if name in ("save_done", "frame") else 0x138EE20) + symbols[name]
        op = 0x94000000 if name in ("reload_hook", "frame") else 0x14000000
        if text[addr : addr + 4].hex() != old:
            raise ValueError("unexpected instruction")
        put(addr, struct.pack("<I", op | ((dest - addr) // 4 & 0x3FFFFFF)))
    put(first, hud)
    put(0x138EE20, blob)
    patch = bytes(out) + b"EEOF"
    if (
        hashlib.sha256(patch).hexdigest()
        != "3ce97d3333518909ef34ff3b04a3b265c89fc9a1d7c0c0d9537d6a9a4359b2f8"
    ):
        raise ValueError("Patch differs from tested release")
    dist = root / "dist"
    dist.mkdir(exist_ok=True)
    for platform, folder in [
        ("Switch", "atmosphere/exefs_patches/Prime4PauseSave/"),
        ("Eden", "Prime4PauseSave/exefs/"),
    ]:
        with zipfile.ZipFile(dist / f"Prime4PauseSave-1.1.0-{platform}.zip", "w") as z:
            z.writestr(zipfile.ZipInfo(folder + bid + ".ips"), patch)


if __name__ == "__main__":
    build()
