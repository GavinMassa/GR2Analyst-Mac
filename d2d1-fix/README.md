# Scribble fix: patched Wine Direct2D

GR2Analyst draws scribbles and outlines with Direct2D and asks for rounded line
joins. Wine's Direct2D ignores line styles, and its default joins have two bugs
that show up on freehand lines:

- On sharp turns the pointed corner has no length limit, so it becomes a spike.
- On three points in a straight row it adds a strip 25 units long, which shows
  up as a long straight shard.

`d2d1-round-joins.patch` changes `d2d_geometry_outline_add_join` in
`dlls/d2d1/geometry.c` so that:

- sharp turns (more than 45°) get a round join
- gentle turns keep a short pointed corner
- straight runs get no join at all

`install.sh` copies the prebuilt 32-bit `d2d1.dll` into the Wine engine after
checking its SHA-256.

## Rebuilding it

You need the [Wine 9.0 source](https://dl.winehq.org/wine/source/9.0/wine-9.0.tar.xz),
[llvm-mingw](https://github.com/mstorsjo/llvm-mingw) and a recent bison.

```bash
tar xf wine-9.0.tar.xz
cd wine-9.0 && patch -p1 < /path/to/d2d1-round-joins.patch && cd ..
mkdir build && cd build
export PATH=/path/to/llvm-mingw/bin:/path/to/bison/bin:$PATH
../wine-9.0/configure --enable-archs=i386 --without-x --without-freetype
make __tooldeps__
make dlls/d2d1/i386-windows/d2d1.dll
llvm-strip -o d2d1.dll dlls/d2d1/i386-windows/d2d1.dll
```

On Apple Silicon you may hit two problems:

- **An Intel copy of bison fails** with an `xcrun` error. Set
  `M4` to a script that runs `arch -arm64 /usr/bin/m4 "$@"`.
- **Linking fails** with `libgcc.a: no such file`. Symlink `libgcc.a` in the
  build folder to llvm-mingw's
  `lib/clang/*/lib/windows/libclang_rt.builtins-i386.a`.

## License

Wine is licensed under the GNU LGPL 2.1 or later, and so is this modified
`d2d1.dll`. Its full source is Wine 9.0 plus `d2d1-round-joins.patch`.
