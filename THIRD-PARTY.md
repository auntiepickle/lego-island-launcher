# Other people's work in this repository

## The game program

`bin/linux-x64` and `bin/windows-x64` hold isle-portable, by the isledecomp contributors, under the
GNU Lesser General Public License 3.0 (`licences/LGPL-3.0.txt`, which adds to `licences/GPL-3.0.txt`).

- Built by the project itself on 27 December 2026 from commit
  [76c622a5b4313fda0e97778173f8de610eaba5ff](https://github.com/isledecomp/isle-portable/tree/76c622a5b4313fda0e97778173f8de610eaba5ff).
  The files are unchanged. The settings program and Qt are left out.
- Its source is at that address, and a copy is attached to
  [release v1.0 of this repository](https://github.com/auntiepickle/lego-island-launcher/releases/tag/v1.0).
- Taken from these downloads:
  `isle-0.1-Linux-x64.tar.gz`, sha256 `0a2e3b6d50707f300c68877e7673fbdad2590fc28599f32c9cb6f1e4829e1a64`;
  `isle-0.1-Windows-x64.zip`, sha256 `7cc06cd1271f1fe05e4ad4cc690ead4073a966d839194b41b00dd398ce1dfc54`.

You may replace the program with your own build: put your files in the same places.

It uses SDL 3 (zlib licence; `libSDL3.so.0`, `SDL3.dll`) and the libraries listed in the `3rdparty`
folder and the build files of its source, among them libsmacker and miniaudio.

`dxcompiler.dll` and `dxil.dll` are Microsoft's DirectX Shader Compiler
(https://github.com/microsoft/DirectXShaderCompiler), which isle-portable ships with its Windows build.

## The CD reader

| What | Where | Licence |
|---|---|---|
| miniz 3.1.2 (zip reading), Rich Geldreich and others | `src/third_party/miniz.*` | MIT, `src/third_party/miniz-LICENSE` |
