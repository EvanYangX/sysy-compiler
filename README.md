# MiniSysY · A SysY compiler for ARM

English · [简体中文](README.zh-CN.md) · [EvanYangX/sysy-compiler](https://github.com/EvanYangX/sysy-compiler)

MiniSysY is a C++17 teaching compiler for a subset of SysY. It translates integer expressions, arrays, branches, loops and function calls into **three-address code (TAC)** or **32-bit ARM assembly**. You can inspect both outputs for the same program.

## From source to ARM

```mermaid
flowchart LR
    src["SysY source"] --> parser["ANTLR4 parser"]
    parser --> visitor["Semantic analysis"]
    visitor --> tac["TAC"]
    tac -->|"-T"| dump["TAC listing"]
    tac --> cfg["Control flow and liveness"]
    cfg -->|"-S"| arm["ARM assembly"]
```

The [visitor](src/frontend/translation/generate_ir.cpp) walks the parse tree produced by the [SysY grammar](src/frontend/parser/SysY.g4) and generates TAC. For each function, the [ARM backend](src/backend/asm/arm_md.cpp) builds a [control-flow graph](src/frontend/tac/flow_graph.cpp). It uses [liveness information](src/frontend/tac/dataflow.cpp) to decide which values to keep in registers and which to save on the stack.

## Build and check

On Ubuntu 22.04, clone the repository and run the example check. The [Make target](tools/sysy.mk) uses the checked-in parser and the system ANTLR4 C++ runtime. This path was tested with GCC 11 and runtime 4.9.

```sh
git clone https://github.com/EvanYangX/sysy-compiler.git
cd sysy-compiler
sudo apt install g++ make libantlr4-runtime-dev
make -f tools/sysy.mk -j4 check
```

This builds `build/SysY` and compiles [`examples/add.sy`](examples/add.sy) twice. The check looks for integer addition and a call in the TAC, then a branch to `add` in the assembly. To try another program, replace the input path in these commands. The [driver](src/main.cpp) expects the arguments in this order and writes to the specified files.

```sh
./build/SysY -T -o build/add.tac examples/add.sy
./build/SysY -S -o build/add.s examples/add.sy
```

## Follow a function call

In the example, `main` calls `add(19, 23)`. The first two arguments arrive in `a1` and `a2`. The callee computes the sum in `v1` and returns it in `a1`. Here are excerpts from the generated files.

| Source | TAC | ARM |
| --- | --- | --- |
| `a + b` | `T2 <- (T0 + T1)` | `add v1, a1, a2` |
| `return a + b;` | `return T2` | `mov a1, v1` |
| `add(19, 23)` | `T6 = CALL add` | `bl add` |

With Clang installed, you can also assemble the output into an ARM object file.

```sh
clang --target=armv7-linux-gnueabihf -c build/add.s -o build/add.o
```

## Scope and limitations

- The check covers code generation for one example. It does not link or run an ARM program. The [original project report](docs/实验总结.md) records 103 passing SysY 2021 functional tests. That suite is absent from the repository.
- The `-T` listing can repeat later functions, including `main` in this example. Both the driver and [`Piece::dump`](src/frontend/tac/tac.cpp) traverse the remaining functions.
- The [SSA implementation](src/optimizer/ssa.cpp) is experimental. The driver accepts a trailing `-O2` argument but does not use it to select an optimization level.

<details>
<summary>Regenerate the parser with the original CMake build</summary>

For changes to `SysY.g4`, use [CMake](CMakeLists.txt) 3.10 or newer, a C++17 compiler, Java and `libgc-dev`. Supply these two dependencies locally under the ignored `third_party/` directory.

- `third_party/antlr-4.8-complete.jar`
- `third_party/antlr4-runtime/` containing the ANTLR 4.8 C++ runtime sources, with `antlr4-runtime.h` and the `atn/` directory directly inside.

```sh
mkdir -p build/cmake
cd build/cmake
cmake ../..
cmake --build . --target update_antlr
cmake --build .
```

Configuration also regenerates files in `src/frontend/parser/`. Review the generated changes before committing.

</details>

[Original project notes (Chinese)](docs/) · [MIT license](LICENSE)
