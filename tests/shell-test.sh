#!/usr/bin/env bash
# configure_shell(): instala shell/bashrc, shell/bash_profile, shell/inputrc,
# shell/pacman-completion y shell/user-config.sh; deja foot.ini con [main] +
# shell=bash + login-shell=yes; instala y parchea fzf-tab-completion en tiempo
# de instalación (sin versionar el script de terceros). Idempotente.
set -Eeuo pipefail

# shellcheck source=lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

FAKE="${WORK_ROOT}/home-shell"

# El script de fzf-tab-completion NO se versiona: la prueba lo obtiene del
# paquete del sistema o lo descarga a una caché en WORK_ROOT. Si no hay forma
# de obtenerlo (offline), esos chequeos se omiten.
FZF_UPSTREAM_CACHE="${WORK_ROOT}/fzf-bash-completion-upstream.sh"
if [[ ! -s "${FZF_UPSTREAM_CACHE}" ]]; then
    for candidato in /usr/share/fzf-tab-completion/bash/fzf-bash-completion.sh; do
        [[ -r "${candidato}" ]] && { cp "${candidato}" "${FZF_UPSTREAM_CACHE}"; break; }
    done
fi
if [[ ! -s "${FZF_UPSTREAM_CACHE}" ]] && command -v curl &>/dev/null; then
    curl -fsSL --max-time 20 \
        "https://raw.githubusercontent.com/lincheney/fzf-tab-completion/4850357/bash/fzf-bash-completion.sh" \
        -o "${FZF_UPSTREAM_CACHE}" 2>/dev/null || rm -f "${FZF_UPSTREAM_CACHE}"
fi
export FZF_TAB_UPSTREAM="${FZF_UPSTREAM_CACHE}"

cargar_installer
instalar_stubs

# shellcheck disable=SC2034
REAL_USER="$(id -un)"
# shellcheck disable=SC2034
REAL_HOME="${FAKE}"
# shellcheck disable=SC2034
CONFIG_DIR="${FAKE}/.config"

rm -rf "${FAKE}"
mkdir -p "${FAKE}/.config/foot"
printf 'include=~/.config/foot/colors-pywal.ini\nshell=fish\ntitle=foot\n\n[scrollback]\nlines=10000\n' \
    > "${FAKE}/.config/foot/foot.ini"

# getent simula que el usuario aún tiene fish como shell por defecto (lib.sh
# no lo stubbea); chsh no debe tocar el sistema real.
getent() { echo "${REAL_USER}:x:1000:1000::${REAL_HOME}:/bin/fish"; }
chsh()   { echo "CHSH-STUB $*" >&2; return 0; }
id() {
    if [[ "${1:-}" == "-gn" ]]; then echo "${REAL_USER}"; else builtin id "$@"; fi
}

configure_shell >/dev/null 2>&1
configure_shell >/dev/null 2>&1   # idempotencia

INI="${FAKE}/.config/foot/foot.ini"
INPUT="${FAKE}/.inputrc"
PLANTILLA_INPUT="${SRC_DIR}/shell/inputrc"
PACC="${FAKE}/.local/share/bash-completion/completions/pacman"
PLANTILLA_PACC="${SRC_DIR}/shell/pacman-completion"
FZFTAB="${FAKE}/.local/share/fzf-tab-completion/fzf-bash-completion.sh"
PARCHE_FZFTAB="${SRC_DIR}/shell/fzf-tab-completion.patch"
fallas=0
chk() {
    local cond="$1" msg="$2"
    if eval "${cond}"; then echo "  OK    ${msg}"; else echo "  FALLA ${msg}"; fallas=$((fallas + 1)); fi
}

chk "[[ -f ${FAKE}/.bashrc ]]"                              'bashrc instalado'
chk "[[ -f ${FAKE}/.bash_profile ]]"                       'bash_profile instalado'
chk "[[ -f ${INPUT} ]]"                                    'inputrc instalado'
chk "[[ -f ${FAKE}/.config/caelestia/user-config.sh ]]"    'user-config.sh instalado'
chk "grep -q '^\[main\]' ${INI}"                           '[main] explícito'
chk "[[ \$(grep -c '^shell=bash' ${INI}) -eq 1 ]]"         'shell=bash, una vez (idempotente)'
chk "[[ \$(grep -c '^login-shell=yes' ${INI}) -eq 1 ]]"    'login-shell=yes, una vez (idempotente)'
chk "grep -q '^\[scrollback\]' ${INI}"                     'se conservan otras secciones'

# inputrc: la plantilla se copia íntegra y contiene el fragmento de Readline.
chk "cmp -s ${INPUT} ${PLANTILLA_INPUT}"                   'inputrc == plantilla del repo'
for var in show-all-if-ambiguous show-all-if-unmodified colored-stats colored-completion-prefix completion-ignore-case; do
    chk "grep -q '^set ${var} on' ${INPUT}"                "Readline: set ${var} on"
done
chk "grep -q '^set bell-style none' ${INPUT}"              'Readline: bell-style none (sin pitido)'
chk "grep -q '^TAB: menu-complete' ${INPUT}"               'Readline: TAB → menu-complete'
chk "grep -q 'menu-complete-backward' ${INPUT}"            'Readline: Shift+Tab → menu-complete-backward'
chk "grep -q 'backward-kill-word' ${INPUT}"                'Readline: Ctrl+Backspace/Ctrl+H → backward-kill-word'
chk "grep -q '\"\\\\e\\[3;5~\": kill-word' ${INPUT}"       'Readline: Ctrl+Supr → kill-word'
# Validación funcional: Readline parsea el fichero sin error (bind -f).
chk "bash --norc --noprofile -ic 'bind -f ${INPUT}' 2>/dev/null" 'inputrc aceptado por bind -f'

# Completado enriquecido de pacman: fichero, plantilla, sintaxis y registro.
chk "[[ -f ${PACC} ]]"                                      'completado de pacman instalado'
chk "cmp -s ${PACC} ${PLANTILLA_PACC}"                      'pacman completion == plantilla del repo'
chk "bash -n ${PACC}"                                       'pacman completion: sintaxis válida'
chk "grep -q '_PACMAN_DESC=(' ${PACC}"                      'pacman completion: tabla _PACMAN_DESC'
chk "grep -q 'complete -F _pacman_enriched pacman' ${PACC}" 'pacman completion: registra _pacman_enriched'

# fzf-tab-completion: se instala desde el paquete/upstream y se parchea en
# tiempo de instalación (el script de terceros NO se versiona en el repo).
chk "[[ -f ${PARCHE_FZFTAB} ]]"                             'fzf-tab: existe el .patch en shell/'
chk "grep -q -- '--bind=tab:down,btab:up' ${PARCHE_FZFTAB}"  'fzf-tab: el .patch incluye la navegación Tab/Shift+Tab'
chk "[[ ! -e ${SRC_DIR}/fzf-bash-completion.sh ]]"          'fzf-tab: sin script vendorizado en la raíz'
chk "[[ ! -e ${SRC_DIR}/fzf-bash-completion.LICENSE ]]"     'fzf-tab: sin LICENSE vendorizada en la raíz'
if [[ -f "${FZFTAB}" ]]; then
    chk "bash -n ${FZFTAB}"                                 'fzf-tab-completion: sintaxis válida'
    chk "grep -q 'with-nth=2,3,4' ${FZFTAB}"                'fzf-tab: muestra el campo de descripción'
    chk "grep -q -- '--bind=tab:down,btab:up' ${FZFTAB}"      'fzf-tab: Tab/Shift+Tab navegan por la lista'
    if grep -qF '\002' "${FZFTAB}"; then
        echo "  OK    fzf-tab: parche de descripción (\\002)"
    else
        echo "  FALLA fzf-tab: parche de descripción (\\002)"; fallas=$((fallas + 1))
    fi
    if grep -qF 'command ps -ef' "${FZFTAB}"; then
        echo "  OK    fzf-tab: command ps -ef (no lo secuestra un alias)"
    else
        echo "  FALLA fzf-tab: falta command ps -ef"; fallas=$((fallas + 1))
    fi
    # Idempotencia: el parche ya aplicado no debe crear .rej ni romper nada.
    chk "! ls ${FZFTAB}.rej 2>/dev/null"                    'fzf-tab: sin .rej tras reinstalar'
else
    echo "  SKIP  fzf-tab-completion (no hay upstream local ni red)"
fi

# ~/.bashrc engancha Tab a fzf-tab y conserva PROMPT_COMMAND.
chk "grep -q 'fzf-bash-completion.sh' ${FAKE}/.bashrc"      'bashrc sourcea fzf-tab-completion'
chk "grep -q 'FZF_TMUX_HEIGHT' ${FAKE}/.bashrc"             'bashrc: FZF_TMUX_HEIGHT'
chk "grep -q 'PROMPT_COMMAND=' ${FAKE}/.bashrc"             'bashrc: PROMPT_COMMAND intacto'
if grep -qF '_fzf_tab' "${FAKE}/.bashrc" && grep -qF 'bind -x' "${FAKE}/.bashrc"; then
    echo "  OK    bashrc: Tab -> _fzf_tab"
else
    echo "  FALLA bashrc: Tab -> _fzf_tab"; fallas=$((fallas + 1))
fi

# Prueba funcional (requiere bash-completion y el completado estándar del sistema).
probe() {
    bash --noprofile --norc -c '
        source /usr/share/bash-completion/bash_completion
        source "$1"
        COMP_WORDS=($2)
        COMP_CWORD=$(( ${#COMP_WORDS[@]} - 1 ))
        COMP_LINE="$2"
        COMP_POINT=${#COMP_LINE}
        COMPREPLY=()
        _pacman_enriched
        printf "%s\n" "${COMPREPLY[@]}"
    ' _ "${PACC}" "$1"
}
if [[ -r /usr/share/bash-completion/bash_completion && -r /usr/share/bash-completion/completions/pacman ]]; then
    reply="$(probe 'pacman -' 2>/dev/null)"
    if grep -qx -- '-S' <<<"${reply}" && grep -qx -- '--sync' <<<"${reply}"; then
        echo "  OK    pacman -<TAB> ofrece -S y --sync"
    else
        echo "  FALLA pacman -<TAB> ofrece -S y --sync"; fallas=$((fallas + 1))
    fi
    table="$(probe 'pacman -S -' 2>&1 >/dev/null)"
    if grep -q -- '--refresh.*download fresh' <<<"${table}"; then
        echo "  OK    pacman -S -<TAB> muestra la descripción de --refresh"
    else
        echo "  FALLA pacman -S -<TAB> muestra la descripción de --refresh"; fallas=$((fallas + 1))
    fi
else
    echo "  SKIP  prueba funcional del completado de pacman (falta bash-completion del sistema)"
fi

# Modo fzf: candidatos "flag\x02descripción" y sin tabla a stderr.
if [[ -r /usr/share/bash-completion/bash_completion && -r /usr/share/bash-completion/completions/pacman ]]; then
    fzf_reply="$(FZF_TAB_COMPLETION=1 probe 'pacman -S -' 2>/dev/null)"
    if grep -qF -- $'-c\x02remove old packages from cache' <<<"${fzf_reply}"; then
        echo "  OK    modo fzf: -c lleva descripción (\\x02)"
    else
        echo "  FALLA modo fzf: -c lleva descripción (\\x02)"; fallas=$((fallas + 1))
    fi
    if grep -q $'\x02' <<<"${reply:-}"; then
        echo "  FALLA modo nativo: sin marcador \\x02"; fallas=$((fallas + 1))
    else
        echo "  OK    modo nativo: sin marcador \\x02"
    fi
    fzf_err="$(FZF_TAB_COMPLETION=1 probe 'pacman -S -' 2>&1 >/dev/null | wc -l | tr -d ' ')"
    if [[ "${fzf_err}" == "0" ]]; then
        echo "  OK    modo fzf: sin tabla a stderr"
    else
        echo "  FALLA modo fzf: sin tabla a stderr"; fallas=$((fallas + 1))
    fi
else
    echo "  SKIP  modo fzf del completado (falta bash-completion del sistema)"
fi

# Regresión: Tab nunca debe invocar sudo. El eval de fzf-tab-completion ejecuta
# `ps -ef` al limpiar el coproc; con `alias ps='sudo pacman -S'` (abbr de fish)
# eso pedía contraseña en cada Tab. Se prueba el script real con el alias activo.
if [[ -r /usr/share/bash-completion/bash_completion && -f "${FZFTAB}" ]]; then
    harness="$(mktemp -d)"
    cat > "${harness}/fzf" <<'EOS'
#!/usr/bin/env bash
: > "$FZF_CALLED_MARKER"
exit 1
EOS
    chmod +x "${harness}/fzf"
    cat > "${harness}/run.sh" <<'EOS'
#!/usr/bin/env bash
script="$1"; sudo_marker="$2"; fzf_called="$3"; bin="$4"
sudo() { : > "$sudo_marker"; return 1; }
shopt -s expand_aliases
alias ps='sudo pacman -S'
source /usr/share/bash-completion/bash_completion
source "$script"
export FZF_CALLED_MARKER="$fzf_called"
export PATH="${bin}:$PATH"
export FZF_TMUX_HEIGHT=40%
export FZF_TAB_COMPLETION=1
READLINE_LINE="pacman -S -"
READLINE_POINT=${#READLINE_LINE}
fzf_bash_completion >/dev/null 2>&1
EOS
    sudo_marker="${harness}/sudo-called"
    fzf_called="${harness}/fzf-called"
    timeout 20 bash --noprofile --norc "${harness}/run.sh" \
        "${FZFTAB}" "${sudo_marker}" "${fzf_called}" "${harness}" 2>/dev/null || true
    if [[ -e "${fzf_called}" && ! -e "${sudo_marker}" ]]; then
        echo "  OK    Tab completa sin invocar sudo (alias ps no secuestra el eval)"
    elif [[ -e "${fzf_called}" ]]; then
        echo "  FALLA Tab invocó sudo por el alias ps"; fallas=$((fallas + 1))
    else
        echo "  FALLA Tab no llegó al selector de fzf"; fallas=$((fallas + 1))
    fi
    rm -rf "${harness}"
else
    echo "  SKIP  regresión de sudo en Tab (falta bash-completion del sistema)"
fi

# ── Abreviaciones de fish (abbr): array + expansión en Espacio/Enter ──
chk "grep -q 'declare -A ABBR=' ${FAKE}/.bashrc"       'bashrc: ABBR declarado'
chk "grep -q '_expand_abbr()' ${FAKE}/.bashrc"         'bashrc: _expand_abbr definido'
chk "! grep -q '^alias lg=' ${FAKE}/.bashrc"           'bashrc: abbrs ya no son alias'
chk "grep -q '^alias ls=' ${FAKE}/.bashrc"             'bashrc: ls sigue siendo alias real'
chk "grep -qF '_expand_abbr space' ${FAKE}/.bashrc"    'bashrc: Espacio -> _expand_abbr'
chk "grep -qF '_expand_abbr enter' ${FAKE}/.bashrc"    'bashrc: Enter -> _expand_abbr'
chk "grep -qF 'C-x\C-b\C-x\C-z' ${FAKE}/.bashrc"       'bashrc: Enter usa accept-line'
chk "cmp -s ${FAKE}/.bashrc ${SRC_DIR}/shell/bashrc"    'bashrc == plantilla del repo'
abbr_count="$(sed -n '/^# >>> abbr-def >>>$/,/^# <<< abbr-def <<<$/p' "${FAKE}/.bashrc" | grep -cE '^[[:space:]]*\[[a-z]+]=' || true)"
chk "[[ ${abbr_count} -eq 27 ]]"                       'bashrc: 27 abreviaciones'

# ── ble.sh: carga, opciones, widgets y compatibilidad con lo anterior ──
chk "grep -qF '/usr/share/blesh/ble.sh --noattach' ${FAKE}/.bashrc"  'bashrc: carga ble.sh --noattach'
chk "grep -qF '[[ \$- != *i* ]] && return' ${FAKE}/.bashrc"          'bashrc: guarda interactiva antes de ble.sh'
chk "[[ \$(grep -n 'ble.sh --noattach' ${FAKE}/.bashrc | cut -d: -f1) -lt \$(grep -n 'starship init bash' ${FAKE}/.bashrc | cut -d: -f1) ]]" \
                                                                'bashrc: ble.sh antes de starship'
chk "grep -qF '[[ \${BLE_VERSION-} ]] && ble-attach' ${FAKE}/.bashrc"  'bashrc: ble-attach al final'
chk "[[ \$(grep -n 'ble-attach' ${FAKE}/.bashrc | tail -1 | cut -d: -f1) -gt \$(grep -n 'user-config.sh' ${FAKE}/.bashrc | cut -d: -f1) ]]" \
                                                                'bashrc: ble-attach tras user-config'
chk "grep -qF 'blehook ATTACH!=_ble_abbr_setup' ${FAKE}/.bashrc"      'bashrc: bindings ble en ATTACH'
chk "grep -qF 'bleopt edit_abell=' ${FAKE}/.bashrc"                   'bashrc: edit_abell desactivado'
chk "grep -qF 'bleopt edit_vbell=' ${FAKE}/.bashrc"                   'bashrc: edit_vbell desactivado'
chk "grep -qF 'bleopt edit_bell=' ${FAKE}/.bashrc"                    'bashrc: edit_bell desactivado'
chk "[[ \$(grep -n '^        bleopt edit_bell=' ${FAKE}/.bashrc | cut -d: -f1) -gt \$(grep -n '^        bleopt edit_abell=' ${FAKE}/.bashrc | cut -d: -f1) ]]" \
                                                                'bashrc: edit_bell tras los shims'
chk "grep -qF \"'SP'  'abbr-space'\" ${FAKE}/.bashrc"       'bashrc: Espacio -> widget abbr-space'
chk "grep -qF \"'C-m' 'abbr-accept-line'\" ${FAKE}/.bashrc"  'bashrc: Enter -> widget abbr-accept-line'
chk "grep -qF -e \"-m auto_complete -f 'SP'\" ${FAKE}/.bashrc"  'bashrc: Espacio cancela fantasma'
chk "grep -qF '_ble_abbr_cancel_ac' ${FAKE}/.bashrc"         'bashrc: Enter cancela fantasma'
chk "grep -qF -e \"-x 'C-r'\" ${FAKE}/.bashrc"                   'bashrc: Ctrl-R registrado en ble'
chk "grep -qF -e \"-x 'TAB'\" ${FAKE}/.bashrc"                   'bashrc: Tab registrado en ble'
chk "grep -qF -e \"-f 'C-h'\" ${FAKE}/.bashrc"                   'bashrc: Ctrl+Backspace en ble'
chk "grep -qF 'kill-backward-cword' ${FAKE}/.bashrc"                  'bashrc: widget de borrar palabra'
chk "grep -qF 'blesh-git' ${SRC_DIR}/install.sh"                      'install.sh: blesh-git en AUR'
chk "grep -qF 'ble-face syntax_error=fg=203' ${FAKE}/.bashrc"      'bashrc: syntax_error sin fondo rojo'
chk "grep -qF 'ble-face filename_directory=underline,fg=12' ${FAKE}/.bashrc" 'bashrc: rutas con acento pywal'
chk "! grep -q 'ble-face filename_directory=underline,fg=33' ${FAKE}/.bashrc" 'bashrc: sin azul chillón en rutas'
chk "grep -qF 'ble-face command_function=fg=green' ${FAKE}/.bashrc" 'bashrc: cd sin morado, como los demás comandos'
chk "grep -qF 'ble-face auto_complete=fg=12' ${FAKE}/.bashrc"        'bashrc: fantasma sin fondo, color pywal'
chk "grep -qF 'ble-face menu_complete_selected=fg=15,bold' ${FAKE}/.bashrc" 'bashrc: menú sin reverse'
chk "! grep -q 'ble-face.*bg=' ${FAKE}/.bashrc"                       'bashrc: faces sin fondos'
# Completados de fish (opciones cortas + descripciones) para cualquier comando.
chk "grep -qF '.config/caelestia/fish-completions.sh' ${FAKE}/.bashrc"  'bashrc: carga completados de fish'
chk "grep -qF 'fish-completions.sh:' ${SRC_DIR}/install.sh"            'install.sh: instala fish-completions.sh'
chk "grep -qF 'FISHCOMP_LINE=' ${SRC_DIR}/shell/fish-completions.sh"  'fish-completions: línea por entorno, sin inyección'
chk "grep -qF 'complete -C\"\$FISHCOMP_LINE\"' ${SRC_DIR}/shell/fish-completions.sh" 'fish-completions: código fish constante'
chk "! grep -q 'qline' ${SRC_DIR}/shell/fish-completions.sh"          'fish-completions: sin interpolación de la línea'
chk "grep -qF '_fishcomp_maybe_register' ${SRC_DIR}/shell/fish-completions.sh" 'fish-completions: registro dinámico'
chk "grep -qF 'COMP_TYPE-} == 9' ${SRC_DIR}/shell/fish-completions.sh" 'fish-completions: no contamina el fantasma'
chk "bash -n ${SRC_DIR}/shell/fish-completions.sh"                    'fish-completions: sintaxis válida'
chk "grep -qF 'shopt -q login_shell' ${FAKE}/.bashrc"                 'bashrc: saludo solo en login'
chk "grep -qF 'fastfetch --key-padding-left 5' ${FAKE}/.bashrc"      'bashrc: fastfetch en bashrc'
chk "[[ \$(grep -n 'fastfetch --key-padding-left 5' ${FAKE}/.bashrc | cut -d: -f1) -lt \$(grep -n 'ble-attach' ${FAKE}/.bashrc | tail -1 | cut -d: -f1) ]]" \
                                                                 'bashrc: saludo antes de ble-attach'
chk "! grep -q 'fastfetch --key-padding' ${FAKE}/.bash_profile"        'bash_profile: sin saludo duplicado'
# El fallback sin ble.sh sigue intacto y los marcadores de abbr no se tocan.
chk "grep -qF '_expand_abbr space' ${FAKE}/.bashrc && grep -qF 'bind -x' ${FAKE}/.bashrc" \
                                                                'bashrc: fallback Readline de Espacio'
chk "grep -qF '# >>> abbr-def >>>' ${FAKE}/.bashrc && grep -qF '# <<< abbr-def <<<' ${FAKE}/.bashrc" \
                                                                'bashrc: marcadores abbr intactos'
chk "bash -n ${FAKE}/.bashrc"                                        'bashrc: sintaxis válida con ble.sh'

# Expansión real de READLINE_LINE/READLINE_POINT con las definiciones instaladas.
abbr_def="$(sed -n '/^# >>> abbr-def >>>$/,/^# <<< abbr-def <<<$/p' "${FAKE}/.bashrc")"
_abbr_case() { # esperado_linea esperado_point linea point [modo]
    local el="$1" ep="$2" il="$3" ip="$4" mode="${5:-space}" got got_line got_point
    got="$(
        set +e
        eval "$abbr_def"
        READLINE_LINE="$il"; READLINE_POINT="$ip"
        _expand_abbr "$mode"
        printf '%s\n%s\n' "$READLINE_LINE" "$READLINE_POINT"
    )" || true
    got_line="${got%%$'\n'*}"; got_point="${got##*$'\n'}"
    if [[ "$got_line" == "$el" && "$got_point" == "$ep" ]]; then
        printf '  OK    abbr: %q -> %q (pt %s)\n' "$il" "$got_line" "$got_point"
    else
        printf '  FALLA abbr: %q -> %q (pt %s); esperado %q (pt %s)\n' \
            "$il" "$got_line" "$got_point" "$el" "$ep"
        fallas=$((fallas + 1))
    fi
}
if [[ -n "$abbr_def" ]]; then
    _abbr_case 'git add . '        10 'ga'            2
    _abbr_case 'git add .'          9 'ga'            2 enter
    _abbr_case 'git commit -am '   15 'gc'            2
    _abbr_case 'ls '                3 'l'             1
    _abbr_case 'echo hi; git add . ' 19 'echo hi; ga' 12
    _abbr_case 'true && git status ' 19 'true && gs'  10
    _abbr_case 'echo x | ls -l '   15 'echo x | ll'   11
    _abbr_case 'sudo ga '           8 'sudo ga'       7
    _abbr_case 'echo ga '           8 'echo ga'       7
    _abbr_case 'foo '               4 'foo'           3
    _abbr_case 'aria2c -x 16 -s 16 -c ' 22 'download' 8
    _abbr_case 'nohup lm-studio > /dev/null 2>&1 & disown ' 42 'lmstudio' 8
    _abbr_case 'yay -S '            7 'i'             1
else
    echo "  FALLA abbr: no se pudo extraer el bloque de definiciones"
    fallas=$((fallas + 1))
fi

# Las dos claves deben caer DENTRO de [main] (antes de la primera sección posterior).
if python3 - "${INI}" <<'PY'
import sys
lineas = open(sys.argv[1]).read().splitlines()
ini = lineas.index("[main]")
fin = next((i for i, l in enumerate(lineas[ini + 1:], ini + 1) if l.startswith("[")), len(lineas))
valores = {l.split("=")[0].strip(): l.split("=", 1)[1].strip()
           for l in lineas[ini + 1:fin] if "=" in l}
assert valores.get("shell") == "bash", "shell no está en [main] o no es bash"
assert valores.get("login-shell") == "yes", "login-shell no está en [main] o no es yes"
PY
then
    echo "  OK    shell/login-shell dentro de [main]"
else
    echo "  FALLA shell/login-shell dentro de [main]"
    fallas=$((fallas + 1))
fi

echo ""
echo "CONFIGURE_SHELL: ${fallas} fallas"
exit "${fallas}"
