# STM32 × 开源工具链 × VSCode 开发流程

> 面向**华侨大学 AIOT 创新协会**同学的 STM32 开发入门示例

![芯片](https://img.shields.io/badge/MCU-STM32F103C8T6-blue)
![编译器](https://img.shields.io/badge/Toolchain-arm--none--eabi--gcc-green)
![构建](https://img.shields.io/badge/Build-CMake%20%2B%20Ninja-orange)
![调试](https://img.shields.io/badge/Debug-OpenOCD%20%2B%20GDB-red)
![IDE](https://img.shields.io/badge/IDE-VSCode-007ACC)

---

## 目录

- [简介](#简介)
- [演示效果](#演示效果)
- [为什么选开源工具链](#为什么选开源工具链)
- [硬件准备](#硬件准备)
- [软件安装](#软件安装)
- [快速上手](#快速上手)
- [脚本详解](#脚本详解)
- [项目目录结构](#项目目录结构)
- [模块化编程实践](#模块化编程实践)
- [适配其他 STM32 芯片](#适配其他-stm32-芯片)
- [常见问题](#常见问题)
- [参考资料](#参考资料)

---

## 简介

本项目是一个**最小可运行的 STM32 LED 闪烁示例**，核心目的不是 LED 本身，而是演示一套完全基于**免费开源工具**的嵌入式开发完整流程：

```
STM32CubeMX（代码生成）
    → arm-none-eabi-gcc（编译）
        → CMake + Ninja（构建）
            → OpenOCD（烧录 / 调试服务器）
                → VSCode + cortex-debug（断点调试）
```

整个流程**不依赖 Keil MDK、IAR 等商业 IDE**，在 Windows / macOS / Linux 上均可运行。

**目标芯片**：STM32F103C8T6（即 "Blue Pill" 开发板）  
**演示功能**：PC13 引脚 LED 以 500 ms 间隔交替闪烁  
**代码风格**：按模块编程，建立用户区（`User/`），LED 驱动独立成 BSP 模块

---

## 演示效果

板载 LED（接在 PC13，低电平点亮）以 **亮 500ms → 灭 500ms** 的节奏循环闪烁。

> PC13 → 低电平 → LED 亮 → `HAL_Delay(500)` → 高电平 → LED 灭 → `HAL_Delay(500)` → 循环

---

## 为什么选开源工具链

| 对比项 | Keil MDK / IAR | 本方案（开源） |
|--------|---------------|----------------|
| 费用 | 正版数千至数万元 | **完全免费** |
| 平台 | 仅 Windows | **Windows / macOS / Linux** |
| 编辑器 | 内置（功能有限） | **VSCode**（插件生态丰富）|
| 代码补全 | 基础 IntelliSense | **clangd**（精准、快速）|
| 构建系统 | µVision 私有格式 | **CMake**（行业标准）|
| 版本控制集成 | 弱 | **原生 Git 支持** |
| CI/CD | 困难 | **轻松集成 GitHub Actions** |
| 调试 | J-Link / ST-Link | **OpenOCD + GDB**（支持多种调试器）|

对于学习嵌入式、参与竞赛或做毕设的同学，开源工具链能让你把钱省下来买开发板和传感器。

---

## 硬件准备

| 硬件 | 说明 |
|------|------|
| STM32F103C8T6 开发板（Blue Pill）| 淘宝约 ¥8，板载 PC13 LED |
| ST-Link V2 调试器 | 淘宝约 ¥15，用于烧录和调试 |
| 杜邦线（4 根）| 连接 ST-Link 与开发板 |

**接线方式（ST-Link V2 → Blue Pill）**：

```
ST-Link  →  Blue Pill
  3.3V   →  3.3V
  GND    →  GND
  SWDIO  →  DIO（SWDIO）
  SWDCLK →  CLK（SWDCLK）
```

---

## 软件安装

以下工具全部免费，按顺序安装即可。

### 1. arm-none-eabi-gcc（ARM 交叉编译器）

ARM 官方维护的 GCC 工具链，用于将 C 代码编译为 Cortex-M 可执行文件。

- 下载：https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads
- 选择 `arm-none-eabi` → Windows 安装包（`.exe`）
- 安装后记录路径，例：`D:/arm-gnu-toolchain-15.2.rel1-mingw-w64-i686-arm-none-eabi/`

### 2. CMake

跨平台构建系统生成工具，本项目用它配置 Ninja 构建文件。

- 下载：https://cmake.org/download/
- 选择 Windows x64 安装包，安装时勾选"Add CMake to PATH"
- 或单独解压到指定目录，如 `D:/cmake/`

### 3. Ninja

极速构建工具（比 Make 快），CMake 的后端执行器。

- 下载：https://github.com/ninja-build/ninja/releases
- 下载 `ninja-win.zip`，解压 `ninja.exe` 到已加入 PATH 的目录（如 `C:/Windows/`）

### 4. OpenOCD（Open On-Chip Debugger）

负责与调试器（ST-Link）通信，执行烧录和提供 GDB 调试服务器。

- 推荐版本（xPack）：https://github.com/xpack-binaries/xpack-openocd/releases
- 下载 `xpack-openocd-0.12.x-x-win32-x64.zip`，解压到如 `D:/xpack-openocd-0.12.0-7/`

### 5. Python 3（gen_debug.sh 依赖）

`gen_debug.sh` 内嵌 Python 脚本生成 JSON 配置文件。

- 下载：https://www.python.org/downloads/
- 安装时勾选"Add Python to PATH"
- 或使用 MinGW-w64 附带的 Python，记录其路径

### 6. VSCode 及插件

- VSCode：https://code.visualstudio.com/
- 安装以下三个插件（在扩展面板搜索）：

| 插件 | 作用 |
|------|------|
| `ms-vscode.cpptools` | C/C++ 基础支持 |
| `llvm-vs-code-extensions.vscode-clangd` | 精准代码补全（clangd）|
| `marus25.cortex-debug` | 嵌入式断点调试 |

> 安装 clangd 插件后，VSCode 可能提示下载 clangd 二进制，按提示同意即可。

---

## 快速上手

### 第一步：克隆仓库

```bash
git clone https://github.com/你的用户名/test_with_bash.git
cd test_with_bash
```

### 第二步：在 Git Bash 中编译并烧录

打开 **Git Bash**（在项目文件夹右键 → "Git Bash Here"），修改 `build_flash_generic.sh` 顶部的工具路径后执行：

```bash
# 默认 Debug 模式编译 + 烧录
./build_flash_generic.sh

# Release 模式（优化体积）
./build_flash_generic.sh Release
```

执行成功后终端输出类似：

```
=== 1/3  CMake 配置 (preset: Debug) ===
[OK]  配置完成
=== 2/3  编译 ===
[OK]  编译完成 → build/Debug/test_with_bash.elf
=== 3/3  烧录 (stlink + OpenOCD) ===
[OK]  烧录完成，芯片已复位运行
```

此时 Blue Pill 上的 LED 应开始闪烁。

### 第三步：配置 VSCode 调试环境（首次使用）

修改 `gen_debug.sh` 顶部的工具路径后，在 Git Bash 中执行：

```bash
bash gen_debug.sh
```

脚本会自动生成 `.vscode/launch.json` 和更新 `.vscode/settings.json`。

### 第四步：VSCode 断点调试

1. 用 VSCode 打开项目文件夹（`File → Open Folder`）
2. 确保开发板已通过 ST-Link 连接电脑
3. 按 **F5** 启动调试
4. 程序会自动编译、烧录并停在 `main()` 入口
5. 在代码左侧点击设置断点，按 F5 继续运行、F10 单步

---

## 脚本详解

### `build_flash_generic.sh` — 一键编译 + 烧录

```
用法：
  ./build_flash_generic.sh           # Debug 模式
  ./build_flash_generic.sh Release   # Release 模式
```

**用户配置区**（脚本顶部，换芯片 / 换调试器时只改这里）：

```bash
# ---- 工具路径 ------------------------------------------------
CMAKE="D:/cmake/bin/cmake.exe"                        # cmake 可执行文件路径
OPENOCD="D:/xpack-openocd-0.12.0-7/bin/openocd.exe"  # OpenOCD 可执行文件路径
OPENOCD_SCRIPTS="D:/xpack-openocd-0.12.0-7/openocd/scripts"  # OpenOCD 脚本目录

# ---- 项目信息 ------------------------------------------------
PROJECT_NAME="test_with_bash"   # 与 CMakeLists.txt 中的 CMAKE_PROJECT_NAME 保持一致

# ---- 调试器选择 ----------------------------------------------
DEBUGGER="stlink"    # stlink | cmsis-dap | jlink

# ---- OpenOCD 目标配置 ----------------------------------------
TARGET_CFG="board/stm32f103c8_blue_pill.cfg"  # 见下方常用配置表
```

**常用 TARGET_CFG 参考**：

| 芯片系列 | TARGET_CFG |
|----------|-----------|
| STM32F103C8（Blue Pill）| `board/stm32f103c8_blue_pill.cfg` |
| STM32F103xx 通用 | `target/stm32f1x.cfg` |
| STM32F407xx（F407ZGT6 等）| `target/stm32f4x.cfg` |
| STM32H7xx | `target/stm32h7x.cfg` |

**脚本执行流程**：

```
① CMake 配置 → 读取 CMakePresets.json，在 build/Debug 或 build/Release 下生成 Ninja 构建文件
② 编译      → Ninja 并行编译，输出 build/<Preset>/test_with_bash.elf
③ 烧录      → OpenOCD 将 .elf 写入 Flash，校验，复位运行
```

---

### `gen_debug.sh` — 生成 VSCode 调试配置

```
用法：
  bash gen_debug.sh
```

执行一次即可，之后直接在 VSCode 按 **F5** 调试。

**用户配置区**：

```bash
# ---- 调试器类型 ----------------------------------------------
DEBUGGER="stlink"          # stlink | cmsis-dap | jlink

# ---- OpenOCD 目标配置 ----------------------------------------
TARGET_CFG="target/stm32f1x.cfg"

# ---- 芯片型号（cortex-debug 识别用）--------------------------
DEVICE="STM32F103C8"       # F407: STM32F407ZG   H743: STM32H743ZI

# ---- 构建预设 ------------------------------------------------
BUILD_PRESET="Debug"

# ---- SVD 文件路径（可选）-------------------------------------
# SVD 文件让调试时可以查看外设寄存器值（GPIOC->ODR 等）
SVD_FILE="STM32F103.svd"

# ---- 工具路径 ------------------------------------------------
OPENOCD_BIN="D:/xpack-openocd-0.12.0-7/bin/openocd.exe"
GDB_BIN="D:/arm-gnu-toolchain-15.2.rel1-mingw-w64-i686-arm-none-eabi/bin/arm-none-eabi-gdb.exe"
PYTHON_BIN="c:/gcc/mingw-w64-gcc-mcf/ucrt64/bin/python.exe"  # 改为你的 python 路径
```

**脚本生成的文件**：

| 文件 | 内容 |
|------|------|
| `.vscode/launch.json` | cortex-debug 调试启动配置，包含 OpenOCD 服务器参数、ELF 路径、SVD 路径 |
| `.vscode/settings.json` | 写入 OpenOCD 和 GDB 的绝对路径，供 cortex-debug 插件读取 |
| `.vscode/tasks.json` | 若不存在则自动创建 CMake 编译任务，F5 启动前自动触发 |

**SVD 寄存器视图**：配置 `SVD_FILE` 后，调试时在 VSCode 左侧 `XPERIPHERALS` 面板可展开查看芯片外设寄存器的实时值，例如 `GPIOC → ODR` 可以看到 PC13 的输出状态，极大方便硬件调试。

---

## 项目目录结构

```
test_with_bash/
│
├── CMakeLists.txt              # 根构建文件（用户区源码在这里添加）
├── CMakePresets.json           # Debug / Release 构建预设
├── STM32F103XX_FLASH.ld        # 链接脚本（Flash / RAM 地址映射）
├── startup_stm32f103xb.s       # 启动文件（中断向量表）
├── STM32F103.svd               # 外设寄存器描述文件（调试用）
│
├── build_flash_generic.sh      # 一键编译 + 烧录脚本
├── gen_debug.sh                # 生成 VSCode 调试配置脚本
│
├── Core/                       # ← STM32CubeMX 管理区（勿手动大改）
│   ├── Inc/
│   │   ├── main.h
│   │   ├── gpio.h
│   │   └── stm32f1xx_hal_conf.h
│   └── Src/
│       ├── main.c              # 主函数（在 USER CODE 区填写业务逻辑）
│       ├── gpio.c              # GPIO 初始化（PC13 配置在此）
│       └── ...
│
├── User/                       # ← 用户业务区（自己写的代码放这里）
│   ├── Inc/
│   │   └── bsp_led.h           # LED 驱动头文件
│   └── Scr/
│       └── bsp_led.c           # LED 驱动实现
│
├── Drivers/                    # STM32 HAL 库 + CMSIS（自动生成，不修改）
│
└── cmake/
    ├── gcc-arm-none-eabi.cmake # 工具链配置（编译器标志、CPU 架构）
    └── stm32cubemx/
        └── CMakeLists.txt      # CubeMX 生成的源文件列表
```

---

## 模块化编程实践

### Core 区 vs User 区

STM32CubeMX 生成的代码位于 `Core/` 目录。每次用 CubeMX 重新生成代码时，**`Core/` 下的文件会被覆盖**，但 CubeMX 会保留 `/* USER CODE BEGIN */` 和 `/* USER CODE END */` 之间的内容。

| 区域 | 目录 | 谁来维护 |
|------|------|---------|
| HAL 初始化、时钟配置、外设 Init | `Core/` | STM32CubeMX 自动生成 |
| 业务逻辑、驱动模块、应用代码 | `User/` | **开发者自己编写** |

### BSP 命名规范

`User/` 下的驱动文件采用 **BSP（Board Support Package）** 前缀命名：

```
bsp_led.h / bsp_led.c     → LED 驱动
bsp_key.h / bsp_key.c     → 按键驱动
bsp_uart.h / bsp_uart.c   → UART 驱动
...
```

### 本项目的 LED 模块

**`User/Inc/bsp_led.h`** — 引脚定义 + 控制宏 + 函数声明：

```c
#define LED_PIN     GPIO_PIN_13
#define LED_PORT    GPIOC

#define LED_ON()     HAL_GPIO_WritePin(LED_PORT, LED_PIN, GPIO_PIN_RESET) // 低电平点亮
#define LED_OFF()    HAL_GPIO_WritePin(LED_PORT, LED_PIN, GPIO_PIN_SET)
#define LED_TOGGLE() HAL_GPIO_TogglePin(LED_PORT, LED_PIN)

void LED_Init(void);
void LED_Blink(uint32_t on_ms, uint32_t off_ms);
```

**`User/Scr/bsp_led.c`** — 业务实现：

```c
void LED_Init(void)   { LED_OFF(); }   // 初始化为熄灭状态
void LED_Blink(uint32_t on_ms, uint32_t off_ms)
{
    LED_ON();
    HAL_Delay(on_ms);
    LED_OFF();
    HAL_Delay(off_ms);
}
```

**`Core/Src/main.c`** — 在 USER CODE 区调用：

```c
/* USER CODE BEGIN Includes */
#include "bsp_led.h"
/* USER CODE END Includes */

// main() 中：
MX_GPIO_Init();
/* USER CODE BEGIN 2 */
LED_Init();
/* USER CODE END 2 */

while (1) {
    /* USER CODE BEGIN 3 */
    LED_Blink(500, 500);
    /* USER CODE END 3 */
}
```

---

## 适配其他 STM32 芯片

换芯片时只需修改两个脚本的**用户配置区**，无需改动脚本主体。

**示例：STM32F407ZGT6 + DAPLink（CMSIS-DAP）**

`build_flash_generic.sh` 修改：

```bash
PROJECT_NAME="你的项目名"
DEBUGGER="cmsis-dap"
TARGET_CFG="target/stm32f4x.cfg"
```

`gen_debug.sh` 修改：

```bash
DEBUGGER="cmsis-dap"
TARGET_CFG="target/stm32f4x.cfg"
DEVICE="STM32F407ZG"
SVD_FILE="svd/STM32F407.svd"   # 需自行下载对应 SVD 文件
```

同时更新 `CMakeLists.txt` 中的编译器标志（`cmake/gcc-arm-none-eabi.cmake`）：

```cmake
# Cortex-M4 with FPU
set(TARGET_FLAGS "-mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard ")
```

---

## 常见问题

**Q: 运行 `./build_flash_generic.sh` 提示"cmake 未找到"**  
A: 检查脚本顶部的 `CMAKE` 路径是否与你实际安装的 CMake 路径一致，注意使用正斜杠 `/`。

**Q: 烧录时 OpenOCD 报错 `Error: libusb_open() failed`**  
A: 需要安装 ST-Link 驱动（Windows）。下载 ST-Link Utility 或使用 Zadig 安装 WinUSB 驱动。

**Q: VSCode 按 F5 无反应或报错 `cortex-debug not found`**  
A: 确保已安装 `marus25.cortex-debug` 插件，并先运行 `bash gen_debug.sh` 生成 `launch.json`。

**Q: 代码有红色波浪线（clangd 报错），但编译能通过**  
A: 确保先执行过一次 CMake 配置（`build_flash_generic.sh` 会自动触发），生成 `build/Release/compile_commands.json`，clangd 依赖它做代码索引。

**Q: 调试时看不到外设寄存器**  
A: 检查 `gen_debug.sh` 中 `SVD_FILE` 路径是否正确，且文件存在于工作区根目录（或填写的相对路径下）。

---

## 参考资料

- [STM32CubeMX 用户手册](https://www.st.com/resource/en/user_manual/um1718-stm32cubemx-for-stm32-configuration-and-initialization-c-code-generation-stmicroelectronics.pdf)
- [STM32F103 参考手册（RM0008）](https://www.st.com/resource/en/reference_manual/rm0008-stm32f101xx-stm32f102xx-stm32f103xx-stm32f105xx-and-stm32f107xx-advanced-armbased-32bit-mcus-stmicroelectronics.pdf)
- [arm-none-eabi-gcc 下载页](https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads)
- [xPack OpenOCD 发布页](https://github.com/xpack-binaries/xpack-openocd/releases)
- [CMake 官方文档](https://cmake.org/documentation/)
- [cortex-debug 插件文档](https://github.com/Marus/cortex-debug/wiki)
- [OpenOCD 用户手册](https://openocd.org/doc/html/index.html)

---

> 如有问题，欢迎在 Issues 中提出，或直接联系 AIOT 协会。Happy Hacking!
