#!/usr/bin/env bash
# Parche local de Lucid (pausa/reanudación del wallpaper animado):
# aplicación limpia, re-ejecución idempotente y conflicto upstream.
set -Eeuo pipefail

# shellcheck source=lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

UPSTREAM_FIXTURES="${FIXTURES}/lucid-v1.21.2"

preparar_quickshell() {
    local home="$1"
    rm -rf "${home}"
    mkdir -p "${home}/.config/quickshell/lucidlive"
    cp "${UPSTREAM_FIXTURES}/LiveWall.qml" "${home}/.config/quickshell/LiveWall.qml"
    cp "${UPSTREAM_FIXTURES}/lucidlive/LiveShell.qml" \
       "${home}/.config/quickshell/lucidlive/LiveShell.qml"
}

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

check_contains() {
    local desc="$1" pattern="$2" file="$3"
    if grep -q -- "${pattern}" "${file}"; then
        echo "  OK    ${desc}"
    else
        echo "  FALLA ${desc} (no se encontró '${pattern}' en ${file})"
        fallas=$((fallas + 1))
    fi
}

same_files() {
    if cmp -s "$1" "$2"; then echo yes; else echo no; fi
}

cargar_installer
instalar_stubs

FAKE="${WORK_ROOT}/home-livewall-patch"
preparar_quickshell "${FAKE}"

# shellcheck disable=SC2034
HOME="${FAKE}"
# shellcheck disable=SC2034
CONFIG_DIR="${FAKE}/.config"
# shellcheck disable=SC2034
REAL_HOME="${FAKE}"

SHELL_DIR="${CONFIG_DIR}/quickshell"
LIVEWALL="${SHELL_DIR}/LiveWall.qml"
LIVESHELL="${SHELL_DIR}/lucidlive/LiveShell.qml"
BACKUP_LIVEWALL="${LIVEWALL}.pre-lucid-livewall-toggle"
BACKUP_LIVESHELL="${LIVESHELL}.pre-lucid-livewall-toggle"

echo "== Aplicación limpia =="
log=""
if log="$(apply_lucid_livewall_patch 2>&1)"; then rc=0; else rc=$?; fi
check "aplica sin error" "0" "${rc}"
check "anuncia la aplicación" "yes" "$([[ "${log}" == *"aplicado (respaldo"* ]] && echo yes || echo no)"
check_contains "LiveWall.qml queda con la pausa" "pausedFile" "${LIVEWALL}"
check_contains "LiveShell.qml corta sin fade" "win.backSlot.opacity = 1" "${LIVESHELL}"
check "respalda LiveWall.qml original" "yes" \
    "$(same_files "${BACKUP_LIVEWALL}" "${UPSTREAM_FIXTURES}/LiveWall.qml")"
check "respalda LiveShell.qml original" "yes" \
    "$(same_files "${BACKUP_LIVESHELL}" "${UPSTREAM_FIXTURES}/lucidlive/LiveShell.qml")"

echo "== Re-ejecución idempotente =="
before="$(sha256sum "${LIVEWALL}" "${LIVESHELL}" "${BACKUP_LIVEWALL}" "${BACKUP_LIVESHELL}")"
log=""
if log="$(apply_lucid_livewall_patch 2>&1)"; then rc=0; else rc=$?; fi
after="$(sha256sum "${LIVEWALL}" "${LIVESHELL}" "${BACKUP_LIVEWALL}" "${BACKUP_LIVESHELL}")"
check "re-ejecuta sin error" "0" "${rc}"
check "omite porque ya está aplicado" "yes" \
    "$([[ "${log}" == *"ya aplicado"* ]] && echo yes || echo no)"
check "no cambia QML ni respaldos" "yes" \
    "$([[ "${before}" == "${after}" ]] && echo yes || echo no)"

echo "== Conflicto upstream =="
CONFLICTO="${WORK_ROOT}/home-livewall-patch-conflict"
preparar_quickshell "${CONFLICTO}"
LIVEWALL_C="${CONFLICTO}/.config/quickshell/LiveWall.qml"
LIVESHELL_C="${CONFLICTO}/.config/quickshell/lucidlive/LiveShell.qml"
python3 - "${LIVESHELL_C}" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text()
old = "fade.duration = fresh ? 150 : Math.max(1, root.duration);"
new = "fade.duration = fresh ? 200 : Math.max(1, root.duration);"
assert old in text
path.write_text(text.replace(old, new, 1))
PY

before="$(sha256sum "${LIVEWALL_C}" "${LIVESHELL_C}")"
CONFLICTO_LOG="${WORK_ROOT}/livewall-patch-conflict.log"
if ( HOME="${CONFLICTO}"
     CONFIG_DIR="${CONFLICTO}/.config"
     # shellcheck disable=SC2034
     REAL_HOME="${CONFLICTO}"
     apply_lucid_livewall_patch ) >"${CONFLICTO_LOG}" 2>&1; then
    rc=0
else
    rc=$?
fi
after="$(sha256sum "${LIVEWALL_C}" "${LIVESHELL_C}")"

check "conflicto devuelve error" "yes" "$([[ "${rc}" -ne 0 ]] && echo yes || echo no)"
check "no modifica los QML" "yes" \
    "$([[ "${before}" == "${after}" ]] && echo yes || echo no)"
check_contains "el error menciona el parche" "lucid-livewall-toggle.patch" "${CONFLICTO_LOG}"
check_contains "el error identifica LiveShell.qml" "LiveShell.qml" "${CONFLICTO_LOG}"
check_contains "el error muestra el hunk fallido" "FAILED" "${CONFLICTO_LOG}"
check "no crea respaldo si aborta" "no" \
    "$([[ -e "${LIVESHELL_C}.pre-lucid-livewall-toggle" ]] && echo yes || echo no)"

echo ""
echo "LUCID LIVEWALL PATCH: ${fallas} fallas"
[[ ${fallas} -eq 0 ]]
