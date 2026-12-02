# MintaVM – Copilot Agent Instructions

## Project Overview

MintaVM is a virtual machine for the [Haxe](https://haxe.org) programming language. It can either execute `.hl` bytecode produced by the Haxe compiler (using the `minta` binary), or compile Haxe code to C for standalone native execution (HLC mode, requiring all dependent libraries but not the `minta` binary). This repository contains:

- The Minta VM (`minta` binary) and runtime library (`libminta.so`)
- Optional native extension libraries (cross-platform: `fmt.hdll`, `ssl.hdll`, `openal.hdll`, `uv.hdll`, `mysql.hdll`, `sqlite.hdll`, `nipa.hdll`, `ui.hdll`, plus BAEL's separately `bael.hdll`, `opengl.bael`, and `vulkan.bael`; platform-specific: BAEL's `d3d11.bael`/`d3d12.bael` + `dlss.bael` renderers on Windows)
- Source code of the MintaVM core library (hl/libminta) in `src/` and native extension library implementations in `libs/`
- Test programs in `other/tests/`
- CMake build support alongside the classic `Makefile`

## Building MintaVM on Linux

### Install system dependencies

```bash
sudo apt-get update -y
sudo apt-get install --no-install-recommends -y \
  libmbedtls-dev \
  libopenal-dev \
  libpng-dev \
  libturbojpeg-dev \
  libuv1-dev \
  libvorbis-dev \
  libsqlite3-dev \
  libcurl4-openssl-dev
```

### Build and install

```bash
make
sudo make install
sudo ldconfig
```

This installs the `minta` binary to `/usr/local/bin` and `libminta.so` plus the `.hdll` extension libraries to `/usr/local/lib`.

## Compiling and Running a Haxe Program

Haxe source files are compiled to MintaVM bytecode with the Haxe compiler, then executed with `minta`:

```bash
# Compile a Haxe program to MintaVM bytecode
haxe --hl program.hl -cp <source-dir> -m <MainClass>

# Run the bytecode
minta program.hl
```

Example using the test program included in the repository:

```bash
haxe --hl hello.hl -cp other/tests -m HelloWorld
minta hello.hl
```

## Running Tests

The main test in the build workflow:

```bash
haxe -hl hello.hl -cp other/tests -main HelloWorld -D interp
minta hello.hl
```

To test the C output path:

```bash
haxe -hl src/_main.c -cp other/tests -main HelloWorld
make hlc
./hlc
```

MintaVM is mostly tested as part of the Haxe tests over at https://github.com/HaxeFoundation/haxe/tree/development/tests. There are several test suites:

- `unit/` - General Unit tests
- `misc/hl` - Tests expected to produce failures/warnings or assert specific stdout/stderr output
- `sys/` - Tests specific to the `std/sys` package
- `threads/` - Thread-related tests, generally for `std/sys/thread` package

> **Note:** The latest Haxe nightly generally requires git versions of haxelibs rather than the released ones. For example:
> ```bash
> haxelib git utest https://github.com/haxe-utest/utest.git
> ```

## Key Source Files and Directories

| Path | Description |
|------|-------------|
| `src/` | Source code of the MintaVM core library (hl/libminta): JIT compiler, GC, module loader, debugger |
| `src/hl.h` | Main public header for embedding MintaVM |
| `libs/` | Native extension libraries. Bael is installed separately with `minta bael install` or built independently in its own repository. |
| `include/` | Vendored third-party headers and libraries. |
| `other/tests/` | Haxe test programs |
| `other/haxelib/` | MintaVM haxelib package sources |
| `Makefile` | Legacy MintaVM build file for Linux/macOS; it does not build BAEL |
| `CMakeLists.txt` | Cross-platform MintaVM build file |

## Code Style and Conventions

- MintaVM and generated HLC applications require **C23** mode (`-std=c23`, `-std=c2x`, or MSVC `/std:clatest`).
- Use `${CC}` for C compilation; `${CXX}` for C++ (only in the `nipa` library).
- Follow the existing pattern of adding new native functions via `HL_PRIM` macros defined in `src/hl.h`.
- New native libraries should be placed under `libs/<name>/` and expose a `DEFINE_PRIM` table.
