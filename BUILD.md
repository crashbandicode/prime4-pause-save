# Build

Use Python 3.10+, Clang with AArch64 support, GNU nm and ld.lld on Linux. Set `LLD` to the linker path if needed.

Use your own **1.1.0** main NSO from Eden's decompressed NSO dump. The build checks ID `8275FBE1EC5191C279F3A943AD8524F4BAB087A3` and the final patch hash.

```sh
python3 build.py /path/to/main.nso
```

The Switch and Eden ZIPs are in `dist/`.

## Hold L at launch

After building, run

```sh
python3 hold_l.py /path/to/main.nso
```

Copy the generated `hold-L/010019A01E2F2000` folder into `atmosphere/contents/`. Back up any existing per-game configuration first. Remove any global Pause Save IPS. Hold **L** through profile selection to enable the mod. A normal launch leaves it off.

Remove the generated override before updating the game. Keep the generated executable private.
