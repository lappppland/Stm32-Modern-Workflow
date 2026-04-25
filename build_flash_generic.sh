#!/usr/bin/env bash
# =============================================================
# 通用 STM32 编译 + 烧录脚本
#
# 换芯片/换调试器时，只需修改下面的【用户配置区】，其余不动
#
# 支持的调试器:  stlink | cmsis-dap (DAPLink) | jlink
# 用法:
#   ./build_flash_generic.sh           # 默认 Debug
#   ./build_flash_generic.sh Release
# =============================================================
set -e

# ==============================================================
# 【用户配置区】—— 每换一个项目/芯片只需改这里
# ==============================================================

# ---- 工具路径 ------------------------------------------------
CMAKE="D:/cmake/bin/cmake.exe"
OPENOCD="D:/xpack-openocd-0.12.0-7/bin/openocd.exe"
OPENOCD_SCRIPTS="D:/xpack-openocd-0.12.0-7/openocd/scripts"

# ---- 项目信息 ------------------------------------------------
PROJECT_NAME="test_with_bash"      # 与 CMakeLists.txt 中 CMAKE_PROJECT_NAME 一致

# ---- 调试器选择 ----------------------------------------------
#   stlink    → STLink V2
#   cmsis-dap → DAPLink
#   jlink     → J-Link
DEBUGGER="stlink"

# ---- OpenOCD 目标配置 ----------------------------------------
# STM32F103C8 (Blue Pill):   board/stm32f103c8_blue_pill.cfg
# STM32F103xx (通用):         target/stm32f1x.cfg
# STM32F407xx (F407ZGT6等):  target/stm32f4x.cfg
# STM32H7xx:                 target/stm32h7x.cfg
TARGET_CFG="board/stm32f103c8_blue_pill.cfg"

# ==============================================================
# 以下为示例注释，展示切换到 STM32F407ZGT6 + DAPLink 时的配置:
#
#   PROJECT_NAME="f407_demo"
#   DEBUGGER="cmsis-dap"
#   TARGET_CFG="target/stm32f4x.cfg"
#
# ==============================================================



# ==============================================================
# 脚本主体 —— 一般不需要修改
# ==============================================================

PRESET="${1:-Debug}"
ELF="build/${PRESET}/${PROJECT_NAME}.elf"

# ---- 调试器 → 接口配置文件映射 ------------------------------
case "$DEBUGGER" in
    stlink)    IFACE_CFG="interface/stlink.cfg" ;;
    cmsis-dap) IFACE_CFG="interface/cmsis-dap.cfg" ;;
    jlink)     IFACE_CFG="interface/jlink.cfg" ;;
    *)         echo "[ERR] 未知调试器: $DEBUGGER"; exit 1 ;;
esac

# ---- 颜色输出 -----------------------------------------------
GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
step()  { echo -e "\n${CYAN}=== $* ===${NC}"; }
ok()    { echo -e "${GREEN}[OK]  $*${NC}"; }
info()  { echo -e "${YELLOW}[..] $*${NC}"; }
err()   { echo -e "${RED}[ERR] $*${NC}"; exit 1; }

# ---- 前置检查 -----------------------------------------------
step "环境检查"
[ -f "$CMAKE" ]   || err "cmake 未找到: $CMAKE"
[ -f "$OPENOCD" ] || err "openocd 未找到: $OPENOCD"
info "项目:    $PROJECT_NAME"
info "预设:    $PRESET"
info "调试器:  $DEBUGGER ($IFACE_CFG)"
info "目标:    $TARGET_CFG"
info "输出:    $ELF"

# ---- Step 1: 配置 -------------------------------------------
step "1/3  CMake 配置 (preset: ${PRESET})"
"$CMAKE" --preset "$PRESET"
ok "配置完成"

# ---- Step 2: 编译 -------------------------------------------
step "2/3  编译"
"$CMAKE" --build --preset "$PRESET" --parallel
[ -f "$ELF" ] || err "ELF 未生成: $ELF"
ok "编译完成 → $ELF"

# ---- Step 3: 烧录 -------------------------------------------
step "3/3  烧录 (${DEBUGGER} + OpenOCD)"
OPENOCD_SCRIPTS="$OPENOCD_SCRIPTS" "$OPENOCD" \
    -f "$IFACE_CFG" \
    -f "$TARGET_CFG" \
    -c "program ${ELF} verify reset exit"
ok "烧录完成，芯片已复位运行"
