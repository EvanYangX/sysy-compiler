# MiniSysY · 面向 ARM 的 SysY 编译器

[English](README.md) · 简体中文 · [EvanYangX/sysy-compiler](https://github.com/EvanYangX/sysy-compiler)

MiniSysY 是一个用 C++17 编写的教学编译器，支持 SysY 的整数表达式、数组、条件分支、循环和函数调用。对同一段程序，可以分别查看前端生成的**三地址码（TAC）**和后端生成的 **32 位 ARM 汇编**。

## 从源码到 ARM 汇编

```mermaid
flowchart LR
    src["SysY 源码"] --> parser["ANTLR4 解析"]
    parser --> visitor["语义分析"]
    visitor --> tac["三地址码"]
    tac -->|"-T"| dump["三地址码清单"]
    tac --> cfg["控制流与活跃变量分析"]
    cfg -->|"-S"| arm["ARM 汇编"]
```

ANTLR4 根据 [SysY 语法](src/frontend/parser/SysY.g4)解析源码。[前端](src/frontend/translation/generate_ir.cpp)遍历语法树，完成语义分析并生成三地址码。[ARM 后端](src/backend/asm/arm_md.cpp)为每个函数构建[控制流图](src/frontend/tac/flow_graph.cpp)，再根据[活跃变量分析](src/frontend/tac/dataflow.cpp)的结果，决定哪些值保留在寄存器中、哪些值需要写回栈上。

## 构建与验证

在 Ubuntu 22.04 上，克隆仓库并运行示例检查。[Make 构建脚本](tools/sysy.mk)直接编译仓库中已有的解析器，并链接系统提供的 ANTLR4 C++ 运行库。此路径已在 GCC 11 和运行库 4.9 上验证。

```sh
git clone https://github.com/EvanYangX/sysy-compiler.git
cd sysy-compiler
sudo apt install g++ make libantlr4-runtime-dev
make -f tools/sysy.mk -j4 check
```

该命令构建 `build/SysY`，然后将 [`examples/add.sy`](examples/add.sy) 编译两次，检查三地址码中的整数加法和函数调用，以及汇编中调用 `add` 的指令。要试用其他程序，替换以下命令中的输入文件即可。[命令行入口](src/main.cpp)按固定顺序读取参数，结果写入 `-o` 指定的文件。

```sh
./build/SysY -T -o build/add.tac examples/add.sy
./build/SysY -S -o build/add.s examples/add.sy
```

## 跟踪一次函数调用

示例中的 `main` 调用 `add(19, 23)`，两个参数分别通过寄存器 `a1` 和 `a2` 传入。`add` 把求和结果放入 `v1`，再通过 `a1` 返回。下表节选了两个输出文件中对应的指令。

| 源码 | 三地址码 | ARM 汇编 |
| --- | --- | --- |
| `a + b` | `T2 <- (T0 + T1)` | `add v1, a1, a2` |
| `return a + b;` | `return T2` | `mov a1, v1` |
| `add(19, 23)` | `T6 = CALL add` | `bl add` |

如果已安装 Clang，还可以把汇编代码转换为 ARM 目标文件。

```sh
clang --target=armv7-linux-gnueabihf -c build/add.s -o build/add.o
```

## 已知限制与测试范围

- `check` 仅验证一个示例的代码生成，不会链接或运行 ARM 程序。[原始实验总结](docs/实验总结.md)记录了 103 个通过的 SysY 2021 功能测试，仓库未附带这套测试。
- `-T` 的输出可能重复列出后续函数，例如本例中的 `main`。原因是命令行入口和 [`Piece::dump`](src/frontend/tac/tac.cpp) 都会遍历剩余函数。
- [SSA 实现](src/optimizer/ssa.cpp)仍处于实验阶段。命令行入口接受末尾的 `-O2` 参数，但没有用它来选择优化级别。

<details>
<summary>用原有的 CMake 构建流程重新生成解析器</summary>

如需修改 `SysY.g4`，请准备 [CMake](CMakeLists.txt) 3.10 或更高版本、支持 C++17 的编译器、Java 和 `libgc-dev`。还需要在本地补齐 Git 忽略的 `third_party/` 目录下的两个依赖。

- `third_party/antlr-4.8-complete.jar`
- `third_party/antlr4-runtime/`，放置 ANTLR 4.8 C++ 运行库源码，确保该目录直接包含 `antlr4-runtime.h` 和 `atn/` 等子目录。

```sh
mkdir -p build/cmake
cd build/cmake
cmake ../..
cmake --build . --target update_antlr
cmake --build .
```

CMake 配置阶段也会重新生成 `src/frontend/parser/` 下的文件。提交前请检查这些变化。

</details>

[原始项目笔记](docs/) · [MIT 许可证](LICENSE)
