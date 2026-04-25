#!/usr/bin/env bash
# =============================================================
# gen_debug.sh — 自动生成 VSCode cortex-debug 调试配置
#
# 换芯片/调试器时只改顶部配置区，然后运行:
#   bash gen_debug.sh
#
# 会自动生成/更新:
#   .vscode/launch.json   (调试启动配置)
#   .vscode/settings.json (cortex-debug 工具路径)
# =============================================================
set -e

# ╔══════════════════════════════════════════════════════╗
# ║                   用户配置区                          ║
# ╚══════════════════════════════════════════════════════╝

# ---- 调试器类型 ----------------------------------------------
#   stlink    → STLink V2
#   cmsis-dap → DAPLink
#   jlink     → J-Link
DEBUGGER="stlink"

# ---- OpenOCD 目标配置 ----------------------------------------
# STM32F103C8 (Blue Pill):    board/stm32f103c8_blue_pill.cfg
# STM32F103xx (通用):          target/stm32f1x.cfg
# STM32F407xx (F407ZGT6等):   target/stm32f4x.cfg
# STM32H7xx:                  target/stm32h7x.cfg
TARGET_CFG="target/stm32f1x.cfg"

# ---- 芯片型号 (cortex-debug device 字段) ---------------------
# 用于 cortex-debug 识别内核和 FPU 配置
# F103: STM32F103C8   F407: STM32F407ZG   H743: STM32H743ZI
DEVICE="STM32F103C8"

# ---- 构建预设 ------------------------------------------------
BUILD_PRESET="Debug"

# ---- SVD 文件路径 (可选，留空则不使用) -----------------------
# SVD 文件让调试时可以查看外设寄存器值（GPIOC->ODR 等）
# 下载地址: https://github.com/modm-io/cmsis-header-stm32
# 填写相对于工作区的路径, 例:
#   SVD_FILE="svd/STM32F103.svd"
SVD_FILE="STM32F103.svd"

# ---- 工具路径 ------------------------------------------------
OPENOCD_BIN="D:/xpack-openocd-0.12.0-7/bin/openocd.exe"
OPENOCD_SCRIPTS="D:/xpack-openocd-0.12.0-7/openocd/scripts"
GDB_BIN="D:/arm-gnu-toolchain-15.2.rel1-mingw-w64-i686-arm-none-eabi/bin/arm-none-eabi-gdb.exe"
PYTHON_BIN="c:/gcc/mingw-w64-gcc-mcf/ucrt64/bin/python.exe"

# ==============================================================
#  示例：切换到 STM32F407ZGT6 + DAPLink 时改成这样
#
#  DEBUGGER="cmsis-dap"
#  TARGET_CFG="target/stm32f4x.cfg"
#  DEVICE="STM32F407ZG"
#  BUILD_PRESET="Debug"
#  SVD_FILE="svd/STM32F407.svd"
# ==============================================================



# ╔══════════════════════════════════════════════════════╗
# ║              以下无需修改                             ║
# ╚══════════════════════════════════════════════════════╝

GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()   { echo -e "${GREEN}[OK]  $*${NC}"; }
step() { echo -e "\n${CYAN}>>> $*${NC}"; }
warn() { echo -e "${YELLOW}[!!]  $*${NC}"; }

# ---- 检查工具 -----------------------------------------------
[ -f "$PYTHON_BIN" ] || { echo "[ERR] Python 未找到: $PYTHON_BIN"; exit 1; }

# ---- 自动读取项目名 -----------------------------------------
PROJECT_NAME=$(grep -m1 'set(CMAKE_PROJECT_NAME' CMakeLists.txt \
    | awk '{print $2}' | tr -d ')')
[ -n "$PROJECT_NAME" ] || { echo "[ERR] 无法从 CMakeLists.txt 读取 CMAKE_PROJECT_NAME"; exit 1; }

# ---- 调试器 → 接口配置 --------------------------------------
case "$DEBUGGER" in
    stlink)    IFACE_CFG="interface/stlink.cfg" ;;
    cmsis-dap) IFACE_CFG="interface/cmsis-dap.cfg" ;;
    jlink)     IFACE_CFG="interface/jlink.cfg" ;;
    *)         echo "[ERR] 未知调试器: $DEBUGGER"; exit 1 ;;
esac

mkdir -p .vscode

# ══════════════════════════════════════════════════════════════
# 步骤 1 — 生成 .vscode/launch.json
# ══════════════════════════════════════════════════════════════
step "生成 .vscode/launch.json"

"$PYTHON_BIN" - \
    "$PROJECT_NAME" \
    "$BUILD_PRESET" \
    "$DEVICE" \
    "$DEBUGGER" \
    "$IFACE_CFG" \
    "$TARGET_CFG" \
    "$OPENOCD_SCRIPTS" \
    "$SVD_FILE" \
    ".vscode/launch.json" \
<< 'PYEOF'
import json, sys

proj, preset, device, debugger, iface, target, ocd_scripts, svd, out_file = sys.argv[1:]

dbg_label = debugger[0].upper() + debugger[1:]

cfg = {
    "name": f"Debug ({dbg_label} + OpenOCD)",
    "type": "cortex-debug",
    "request": "launch",
    "servertype": "openocd",
    "executable": "${workspaceFolder}/build/" + preset + "/" + proj + ".elf",
    "configFiles": [iface, target],
    "searchDir": [ocd_scripts],
    "device": device,
    "runToEntryPoint": "main",
    "showDevDebugOutput": "none",
    "preLaunchTask": f"Build: {preset}"
}

if svd:
    # svdFile 紧跟在 device 后面，插入有序
    items = list(cfg.items())
    idx = [i for i, (k, _) in enumerate(items) if k == "device"][0]
    items.insert(idx + 1, ("svdFile", svd))
    cfg = dict(items)

launch = {"version": "0.2.0", "configurations": [cfg]}

with open(out_file, 'w', encoding='utf-8') as f:
    json.dump(launch, f, indent=4, ensure_ascii=False)
    f.write('\n')

print(f"  name:       {cfg['name']}")
print(f"  executable: {cfg['executable']}")
print(f"  interface:  {iface}")
print(f"  target:     {target}")
if svd:
    print(f"  svdFile:    {svd}")
PYEOF

ok "launch.json 已生成"

# ══════════════════════════════════════════════════════════════
# 步骤 2 — 更新 .vscode/settings.json (cortex-debug 工具路径)
# ══════════════════════════════════════════════════════════════
step "更新 .vscode/settings.json"

SETTINGS_FILE=".vscode/settings.json"
[ -f "$SETTINGS_FILE" ] || echo "{}" > "$SETTINGS_FILE"

"$PYTHON_BIN" - "$SETTINGS_FILE" "$OPENOCD_BIN" "$GDB_BIN" << 'PYEOF'
import json, sys

settings_file, openocd, gdb = sys.argv[1], sys.argv[2], sys.argv[3]

with open(settings_file, 'r', encoding='utf-8') as f:
    data = json.load(f)

data["cortex-debug.openocdPath.windows"] = openocd
data["cortex-debug.gdbPath.windows"]     = gdb

with open(settings_file, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=4, ensure_ascii=False)
    f.write('\n')

print(f"  openocdPath → {openocd}")
print(f"  gdbPath     → {gdb}")
PYEOF

ok "settings.json 已更新"

# ══════════════════════════════════════════════════════════════
# 步骤 3 — 检查 tasks.json 中是否有 Build 任务
# ══════════════════════════════════════════════════════════════
step "检查 .vscode/tasks.json"

TASKS_FILE=".vscode/tasks.json"
BUILD_LABEL="Build: ${BUILD_PRESET}"

if [ ! -f "$TASKS_FILE" ]; then
    warn "tasks.json 不存在，正在创建..."
    cat > "$TASKS_FILE" << JSONEOF
{
    "version": "2.0.0",
    "tasks": [
        {
            "label": "${BUILD_LABEL}",
            "type": "shell",
            "command": "D:/cmake/bin/cmake.exe --build --preset ${BUILD_PRESET}",
            "group": { "kind": "build", "isDefault": true },
            "presentation": { "reveal": "always", "panel": "shared" },
            "problemMatcher": ["\$gcc"]
        }
    ]
}
JSONEOF
    ok "tasks.json 已创建，包含 \"${BUILD_LABEL}\" 任务"
elif grep -q "\"${BUILD_LABEL}\"" "$TASKS_FILE"; then
    ok "tasks.json 中已有 \"${BUILD_LABEL}\" 任务"
else
    warn "tasks.json 中未找到 \"${BUILD_LABEL}\" 任务"
    warn "请手动添加，或确保编译命令正确"
fi

# ══════════════════════════════════════════════════════════════
# 汇总
# ══════════════════════════════════════════════════════════════
echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
printf "  %-12s %s\n" "项目:"    "$PROJECT_NAME"
printf "  %-12s %s\n" "芯片:"    "$DEVICE"
printf "  %-12s %s\n" "调试器:"  "$DEBUGGER  ($IFACE_CFG)"
printf "  %-12s %s\n" "目标:"    "$TARGET_CFG"
printf "  %-12s %s\n" "ELF:"     "build/${BUILD_PRESET}/${PROJECT_NAME}.elf"
[ -n "$SVD_FILE" ] && printf "  %-12s %s\n" "SVD:" "$SVD_FILE"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "  按 ${GREEN}F5${NC} 开始调试"
