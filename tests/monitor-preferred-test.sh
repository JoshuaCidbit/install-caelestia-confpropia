#!/usr/bin/env bash
# Monitor de Hyprland: el instalador cambia la resolución fija del bloque
# hl.monitor por "preferred", sin tocar otros mode, y es idempotente.
set -Eeuo pipefail

# shellcheck source=lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cargar_installer
instalar_stubs

FAKE="${WORK_ROOT}/home-monitor-preferred"
rm -rf "${FAKE}"
mkdir -p "${FAKE}/.config/hypr"
cat >"${FAKE}/.config/hypr/hyprland.lua" <<'LUA'
local home   = os.getenv("HOME")
local hypr   = home .. "/.config/hypr"
package.path = package.path .. ";" .. hypr .. "/?.lua"

-- Default monitor conf
hl.monitor({
    output   = "",
    mode     = "1920x1080@119.98Hz",
    position = "auto",
    scale    = 1,
})

-- Otro mode que no debe tocarse
hl.bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
LUA

# shellcheck disable=SC2034
HOME="${FAKE}"
# shellcheck disable=SC2034
CONFIG_DIR="${FAKE}/.config"
# shellcheck disable=SC2034
REAL_HOME="${FAKE}"

HYPR="${CONFIG_DIR}/hypr/hyprland.lua"

fallas=0
check() {
    local desc="$1" expected="$2" actual="$3"
    if [[ "${expected}" == "${actual}" ]]; then
        echo "  OK    ${desc}"
    else
        echo "  FALLA ${desc} (esperado: ${expected}; actual: ${actual})"
        fallas=$((fallas + 1))
    fi
}

echo "== Resolución fija → preferred =="
log=""
if log="$(configure_monitor 2>&1)"; then rc=0; else rc=$?; fi
check "aplica sin error" "0" "${rc}"
check "informa del monitor en preferred" "yes" \
    "$([[ "${log}" == *"monitor mode"* && "${log}" == *"preferred"* ]] && echo yes || echo no)"
check "modo del monitor en preferred" "yes" \
    "$(grep -qE '^[[:space:]]*mode[[:space:]]*=[[:space:]]*"preferred"' "${HYPR}" && echo yes || echo no)"
check "elimina la resolución fija" "no" \
    "$(grep -qF '1920x1080' "${HYPR}" && echo yes || echo no)"
check "no toca otros mode" "yes" \
    "$(grep -qF 'fullscreen({ mode = "fullscreen" })' "${HYPR}" && echo yes || echo no)"

echo "== Re-ejecución idempotente =="
before="$(sha256sum "${HYPR}")"
log=""
if log="$(configure_monitor 2>&1)"; then rc=0; else rc=$?; fi
after="$(sha256sum "${HYPR}")"
check "re-ejecuta sin error" "0" "${rc}"
check "no cambia el archivo" "yes" \
    "$([[ "${before}" == "${after}" ]] && echo yes || echo no)"

echo "== Sin hyprland.lua =="
VACIO="${WORK_ROOT}/home-monitor-vacio"
rm -rf "${VACIO}"
mkdir -p "${VACIO}"
log=""
if log="$(HOME="${VACIO}" CONFIG_DIR="${VACIO}/.config" REAL_HOME="${VACIO}" \
    configure_monitor 2>&1)"; then rc=0; else rc=$?; fi
check "no falla si falta el archivo" "0" "${rc}"
check "avisa de que no lo encontró" "yes" \
    "$([[ "${log}" == *"No se encontró"* ]] && echo yes || echo no)"
check "no crea .config en un home vacío" "no" \
    "$([[ -e "${VACIO}/.config" ]] && echo yes || echo no)"

echo ""
echo "MONITOR PREFERRED: ${fallas} fallas"
[[ ${fallas} -eq 0 ]]
