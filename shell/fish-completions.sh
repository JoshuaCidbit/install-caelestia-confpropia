# Completados de fish reutilizados desde bash.
#
# fish genera sus opciones a partir de las paginas man: ofrece las flags cortas
# (-r, -f, -i...), las largas y una descripcion para cada una. bash-completion
# solo conoce las largas de --help y sin descripciones, asi que en `grep -` o
# `rm -` faltaba justo lo que el usuario veia en fish.
#
# Este fichero consulta `fish complete -C` al pulsar Tab (~23 ms) y anade esos
# candidatos al COMPREPLY de fzf-tab-completion, conservando el completado
# original de bash (rutas, subcomandos, paquetes...). El registro es dinamico:
# se envuelve el compspec del comando la primera vez que se usa, sin lista fija
# y sin coste de arranque. El separador \002 es el que espera el parche de
# shell/fzf-tab-completion.patch para pintar la descripcion en gris tenue.

declare -A _FISHCOMP_ORIG_FUNC=()

_fishcomp_maybe_register() {
    local cmd="$1" spec fn opts=() rem
    [[ -n $cmd && -z ${_FISHCOMP_ORIG_FUNC["$cmd"]+x} ]] || return 0
    spec=$(complete -p -- "$cmd" 2>/dev/null) || spec=
    fn=
    [[ $spec =~ \ -F\ ([^[:space:]]+) ]] && fn=${BASH_REMATCH[1]}
    opts=()
    rem="$spec"
    while [[ $rem =~ \ -o\ ([^[:space:]]+) ]]; do
        opts+=(-o "${BASH_REMATCH[1]}")
        rem=${rem#* -o ${BASH_REMATCH[1]}}
    done
    # Sin compspec propio: dejar que fzf-tab caiga al completado de ficheros.
    ((${#opts[@]})) || opts=(-o bashdefault -o default)
    _FISHCOMP_ORIG_FUNC["$cmd"]="$fn"
    complete "${opts[@]}" -F _fishcomp_combined "$cmd"
}

_fishcomp_combined() {
    local cmd="$1" cur="$2" orig="${_FISHCOMP_ORIG_FUNC[$1]-}"
    COMPREPLY=()
    [[ -n $orig ]] && "$orig" "$@" >/dev/null 2>&1
    # COMP_TYPE=9 es la sonda de sintaxis que ble.sh lanza en cada tecla: ahi
    # NO se anaden descripciones, o el \002 acabaria dentro del texto fantasma.
    [[ ${COMP_TYPE-} == 9 ]] && return 0

    local line out item cand desc
    line="${COMP_LINE:0:COMP_POINT}"
    # La linea se pasa por entorno, NO interpolada en el codigo de fish: asi
    # comillas, $ y sustituciones de comando de READLINE_LINE nunca se evalúan
    # dentro de fish. El codigo entre comillas simples es constante y fish solo
    # expande la variable, sin reevaluar su contenido.
    out=$(FISHCOMP_LINE="$line" fish -ic 'complete -C"$FISHCOMP_LINE"' 2>/dev/null) || return 0

    # Los candidatos de fish van primero (con descripcion cuando la hay); luego
    # los del completado de bash que no estuvieran ya, sin duplicados.
    local -A desc_map=() used=()
    local fish_order=()
    while IFS= read -r item; do
        [[ -n $item ]] || continue
        cand=${item%%$'\t'*}
        desc=
        [[ $item == *$'\t'* ]] && desc=${item#*$'\t'}
        [[ $cand == "$cur"* ]] || continue
        [[ -z ${desc_map["$cand"]+x} ]] && fish_order+=("$cand")
        desc_map["$cand"]=$desc
    done <<< "$out"
    local base_reply=("${COMPREPLY[@]}")
    COMPREPLY=()
    local e c
    for c in "${fish_order[@]}"; do
        used["$c"]=1
        if [[ -n ${desc_map["$c"]} ]]; then COMPREPLY+=("$c"$'\002'"${desc_map["$c"]}")
        else COMPREPLY+=("$c"); fi
    done
    for e in "${base_reply[@]}"; do
        c=${e%%$'\002'*}
        [[ -z ${used["$c"]+x} ]] || continue
        COMPREPLY+=("$e")
    done
}

# Enganche de Tab: registrar el comando que se este escribiendo antes de abrir
# el menu de fzf-tab. Se define aqui y no en el bashrc para que el bloque de
# fzf-tab-completion siga siendo el unico que decide si Tab esta disponible.
_fzf_tab() {
    local head="${READLINE_LINE:0:READLINE_POINT}" first
    first="${head##*;}"; first="${first##*&&}"; first="${first##*||}"; first="${first##*|}"
    read -r first _ <<< "$first"
    [[ $first == */* ]] && first="${first##*/}"
    _fishcomp_maybe_register "$first"
    FZF_TAB_COMPLETION=1 fzf_bash_completion
}
