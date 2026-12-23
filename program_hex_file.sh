#!/usr/bin/env bash
set -euo pipefail

CUR_DIR="$(pwd)"
HEX_FILE="${1:-${CUR_DIR}/STM32H750XBH6.hex}"
BOARD_ID="${BOARD_ID:-0}"
EXT_LOADER="MT25TL01G_STM32H750B-DISCO"

on_error() {
  local rc=$?
  printf '\033[1;31m\nFailure Reason Given is %s\033[0m\n' "$rc" >&2
  exit "$rc"
}
trap on_error ERR

if [[ ! -f "$HEX_FILE" ]]; then
  echo "$HEX_FILE does not exist !!" >&2
  exit 1
fi

# Поиск STM32_Programmer_CLI
CLI_BIN=""
if command -v STM32_Programmer_CLI >/dev/null 2>&1; then
  CLI_BIN="$(command -v STM32_Programmer_CLI)"
  PROG_DIR="$(dirname "$CLI_BIN")"
else
  CANDIDATE_DIRS=(
    "/usr/local/STMicroelectronics/STM32Cube/STM32CubeProgrammer/bin"
    "$HOME/STMicroelectronics/STM32Cube/STM32CubeProgrammer/bin"
    "/opt/STMicroelectronics/STM32Cube/STM32CubeProgrammer/bin"
  )
  # Также пробуем найти внутри установленного STM32CubeIDE
  for d in /opt/st/stm32cubeide_*/plugins/com.st.stm32cube.ide.mcu.externaltools.cubeprogrammer.*/tools/bin; do
    [[ -d "$d" ]] && CANDIDATE_DIRS+=("$d")
  done

  PROG_DIR=""
  for d in "${CANDIDATE_DIRS[@]}"; do
    if [[ -x "$d/STM32_Programmer_CLI" ]]; then
      PROG_DIR="$d"
      CLI_BIN="$d/STM32_Programmer_CLI"
      break
    fi
  done
fi

if [[ -z "${PROG_DIR:-}" || ! -x "$CLI_BIN" ]]; then
  echo "STM32CubeProgrammer is not installed !!" >&2
  exit 1
fi

EXT_LOADER_PATH="${PROG_DIR}/ExternalLoader/${EXT_LOADER}.stldr"
if [[ ! -f "$EXT_LOADER_PATH" ]]; then
  echo "$EXT_LOADER_PATH does not exist !!" >&2
  exit 1
fi

export PATH="${PROG_DIR}:${PATH}"

echo "Flashing \"$HEX_FILE\" with external loader \"${EXT_LOADER}.stldr\"..."
"$CLI_BIN" -c port=SWD index="$BOARD_ID" reset=HWrst \
  -el "$EXT_LOADER_PATH" \
  -d "$HEX_FILE" \
  -v \
  -HardRst