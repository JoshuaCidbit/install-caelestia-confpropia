#!/usr/bin/env bash
# Lucid: la plantilla de Hyprland termina en colors.lua, no en colors.conf.
# También comprueba que la corrección es idempotente y que migra el archivo
# viejo cuando todavía no existe colors.lua.
set -Eeuo pipefail

# shellcheck source=lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

FAKE="${WORK_ROOT}/home-lucid-colors"
rm -rf "${FAKE}"
mkdir -p "${FAKE}/.config/matugen" "${FAKE}/.config/lucid" \
         "${FAKE}/.config/hypr" "${FAKE}/.cache/lucid"

cargar_installer
instalar_stubs

# El helper usa HOME/CONFIG_DIR/REAL_HOME, nunca rutas reales.
# shellcheck disable=SC2034
HOME="${FAKE}"
# shellcheck disable=SC2034
CONFIG_DIR="${FAKE}/.config"
# shellcheck disable=SC2034
REAL_HOME="${FAKE}"
# shellcheck disable=SC2034
REAL_USER="$(id -un)"

cat >"${CONFIG_DIR}/matugen/config.toml" <<'TOML'
[templates.hyprland]
input_path = '~/.config/matugen/templates/hyprland-colors.lua'
output_path = '~/.config/hypr/colors.conf'

[templates.kitty]
input_path = '~/.config/matugen/templates/kitty.conf'
output_path = '~/.config/kitty/matugen-colors.conf'
TOML

cat >"${CONFIG_DIR}/lucid/templates.py" <<'PY'
entries = [
    ("hyprland", "Hyprland borders", "hyprland-colors.lua", "~/.config/hypr/colors.conf", "dir:~/.config/hypr", ""),
]
PY

cat >"${CONFIG_DIR}/hypr/colors.conf" <<'LUA'
return { primary = "#a6837f", background = "#0b1a0b" }
LUA

cat >"${FAKE}/.cache/lucid/templates.json" <<JSON
{
 "time": 1,
 "source": "pywal",
 "mode": "dark",
 "skip": [
  "${FAKE}/.config/hypr/colors.conf"
 ],
 "templates": [
  {
   "name": "hyprland",
   "output": "${FAKE}/.config/hypr/colors.conf",
   "state": "ok",
   "error": ""
  },
  {
   "name": "kitty",
   "output": "${FAKE}/.config/kitty/matugen-colors.conf",
   "state": "skipped",
   "error": ""
  }
 ]
}
JSON

fix_lucid_hyprland_output >/dev/null
antes="$(sha256sum "${CONFIG_DIR}/matugen/config.toml" \
    "${CONFIG_DIR}/lucid/templates.py" \
    "${FAKE}/.cache/lucid/templates.json")"
fix_lucid_hyprland_output >/dev/null
despues="$(sha256sum "${CONFIG_DIR}/matugen/config.toml" \
    "${CONFIG_DIR}/lucid/templates.py" \
    "${FAKE}/.cache/lucid/templates.json")"

python3 - "${CONFIG_DIR}" "${FAKE}" "${antes}" "${despues}" <<'PY'
import json
import os
import sys

config, home, antes, despues = sys.argv[1:5]
fallas = []


def chk(cond, msg):
    print(("  OK    " if cond else "  FALLA ") + msg)
    if not cond:
        fallas.append(msg)


matugen = open(config + "/matugen/config.toml").read()
catalogo = open(config + "/lucid/templates.py").read()
cache = json.load(open(home + "/.cache/lucid/templates.json"))
stale = config + "/hypr/colors.conf"
fresh = config + "/hypr/colors.lua"

chk("hypr/colors.lua" in matugen, "matugen escribe colors.lua")
chk("hypr/colors.conf" not in matugen, "matugen ya no escribe colors.conf")
chk("matugen-colors.conf" in matugen, "las demás plantillas no se tocan")
chk("hypr/colors.lua" in catalogo, "el catálogo apunta a colors.lua")
chk("hypr/colors.conf" not in catalogo, "el catálogo no deja colors.conf")

hypr = [t for t in cache["templates"] if t["name"] == "hyprland"][0]
kitty = [t for t in cache["templates"] if t["name"] == "kitty"][0]
chk(hypr["output"] == fresh, "la caché apunta a colors.lua")
chk(all(str(p) != stale for p in cache["skip"]), "la caché no conserva colors.conf")
chk(len(cache["skip"]) == len(set(cache["skip"])), "la lista skip no se duplica")
chk(kitty["output"].endswith("matugen-colors.conf"), "la caché de kitty no se toca")
chk(open(fresh).read().startswith("return {"), "colors.lua conserva el contenido viejo")
chk(not os.path.exists(stale), "colors.conf se elimina")
chk(antes == despues, "dos ejecuciones dejan los archivos iguales")

print("\nLUCID COLORS: %d fallas" % len(fallas))
sys.exit(1 if fallas else 0)
PY

# Sin archivos de Lucid no debe crear nada ni fallar.
VACIO="${WORK_ROOT}/home-lucid-vacio"
rm -rf "${VACIO}"
mkdir -p "${VACIO}"
CONFIG_DIR="${VACIO}/.config" REAL_HOME="${VACIO}" HOME="${VACIO}" \
    fix_lucid_hyprland_output >/dev/null
[[ ! -e "${VACIO}/.config" ]] || { echo "FALLA: creó .config en un home vacío"; exit 1; }
echo "  OK    un home sin Lucid no se toca"
