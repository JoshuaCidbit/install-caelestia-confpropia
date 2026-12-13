# install-caelestia-confpropia

Script de instalación de la configuración personal de Hyprland + Caelestia para Arch / CachyOS / Manjaro.

## Requisitos previos
- **Caelestia** (requisito previo que el script verifica):
  ```bash
  yay -S caelestia-cli
  caelestia install
  ```
- AUR helper (`yay` o `paru`)
- `pacman` (Arch / CachyOS / Manjaro)
- No ejecutar el script directamente como root (pide sudo cuando hace falta)

## Qué hace el script
1. Verifica distro y herramientas necesarias (git, curl, yay/paru).
2. Instala dependencias del sistema (pacman + AUR; incluye `python-pywal16`,
   `handy-bin` y `blesh-git`).
3. Verifica/instala Caelestia (`caelestia-cli` desde AUR) y ejecuta `caelestia install`.
4. Verifica quickshell: si `caelestia install` instaló el de nocatalia, lo elimina e instala el oficial.
5. Aplica dotfiles personales (clona el repo, respalda y rsync).
6. **Configura bash como shell**: instala `shell/bashrc`, `shell/bash_profile`,
   `shell/inputrc` y `shell/user-config.sh` desde las plantillas del repo, deja
   `foot.ini` con `[main]` + `shell=bash` + `login-shell=yes` y hace
   `chsh -s /bin/bash`.
   `~/.bashrc` carga **ble.sh** (`blesh-git` de AUR) con `--noattach` y lo
   adjunta al final: resaltado de sintaxis en vivo y autosugerencias del
   historial en texto fantasma que se aceptan con → / `C-f` / Fin. `inputrc`
   iguala el autocompletado y el borrado de palabras de Fish vía Readline
   (incluye `bell-style none`, sin pitido); además instala un completado
   enriquecido de pacman y `fzf-tab-completion` (Tab navega/filtra con flechas
   como en Fish, muestra las descripciones de pacman y hereda los colores de
   `FZF_DEFAULT_OPTS` de pywal; no toca `PROMPT_COMMAND`). El paquete
   `fzf-tab-completion-git` se instala desde AUR y el parche local de 3 líneas
   (`shell/fzf-tab-completion.patch`) se aplica en tiempo de instalación; el
   script de terceros no se versiona en el repo.
7. Configura layout de teclado y sensibilidad del mouse.
8. Configura el dictado por voz (Handy): prompt de limpieza, hook de saneado, vocabulario ASR y atajos.
9. Crea `~/Pictures/wallpapers/1080p`.
10. Habilita/(re)inicia servicios del sistema (con confirmación visible para red/SSH).
11. Configura sincronización automática SDDM (wallpaper + colores).

## Uso
```bash
chmod +x install.sh && ./install.sh
./install.sh --solo-dictado    # reconfigura solo el dictado (Handy)
```

## Dictado (Handy)
- `dictado.md` (junto al script) es la guía completa: **el prompt y el hook
  exactos** que el instalador aplica, elección del modelo ASR según GPU/CPU,
  ajustes, atajos y prueba de humo.
- El script instala `handy-bin`, aplica el prompt y el hook, configura el
  vocabulario ASR, añade los atajos (`SUPER+SHIFT+D` limpio,
  `SUPER+SHIFT+ALT+D` crudo) y respalda `settings_store.json` antes de tocarlo.
- En una máquina nueva, si Handy nunca ha arrancado, el script lo abre una vez
  para que cree `settings_store.json` y marca `onboarding_completed`; entra
  directo en **Ajustes → Modelos** y descarga el ASR. Si algo no se aplicó,
  repite `./install.sh --solo-dictado`.

Quedan dos pasos manuales, ambos desde la GUI de Handy:

1. Pegar la **API key de OpenRouter** (o de un proveedor aceptado) en
   Ajustes → Post-Processing → proveedor **Custom**. Modelo sugerido:
   `nvidia/nemotron-3.5-lightning:free`.
2. Elegir y descargar el modelo de ASR: Whisper Large v3 Turbo si hay GPU
   NVIDIA; Parakeet Ultra o Canary 180M Flash en CPU.

La API key **nunca** se escribe en este directorio, en dotfiles ni en la
consola: vive solo en los ajustes de Handy.

## Pruebas
```bash
./tests/run-tests.sh            # todas (menos las que necesitan GUI)
./tests/run-tests.sh --todo     # incluye el primer arranque con Handy real
```
Corren las funciones del instalador contra un `$HOME` falso con stubs de
`pacman`/`sudo`/`pgrep`, así que no tocan ni Handy ni `~/.config/hypr`.
Comprueban el prompt y el hook contra los bloques de `dictado.md`, los ajustes,
los atajos, el respaldo de `settings_store.json`, que la API key no se toca, y
que `configure_shell()` deja `foot.ini` con `[main]`/bash/login-shell de forma
idempotente, instala `inputrc` con el fragmento de Readline completo
(`bell-style none` incluido), el completado enriquecido de pacman en
`~/.local/share/bash-completion/completions/pacman`, y que instala y parchea
`fzf-tab-completion` en tiempo de instalación (sin versionar el script de
terceros: sólo `shell/fzf-tab-completion.patch`), con sintaxis, parche de
descripciones, `command ps` y enganche de Tab en `~/.bashrc` verificados. En CI
además se pasa ShellCheck a `install.sh` y a los scripts de `tests/`.

## Variables de entorno
- `DOTS_REPO`: repo de dotfiles a clonar/aplicar. Default: `https://github.com/JoshuaCidbit/cachyos-hyprland-config.git`

## Backups
- Antes de aplicar dotfiles se crea un backup completo en `~/.config.bak`.
- Si hay configs previas, se conservan en `~/.config-backup-YYYYMMDD_HHMMSS`.
- Antes de tocar `settings_store.json` se guarda `settings_store.json.bak.<fecha>`.

## Notas
- El script pide confirmación antes de instalar paquetes, clonar/aplicar dotfiles, configurar red/firewall, configurar dictado y de todo lo demás.
- Tras la instalación recomendada: inicializar pywal (`wal -i ~/Pictures/wallpapers/1080p/<tu-imagen>`), agregar wallpapers y reiniciar sesión.
- **Shell y colores:** `fastfetch` sale solo en el login (foot con
  `login-shell=yes` → `shopt -q login_shell`), una vez por terminal nueva y nunca
  en subshells. El bloque vive al final de `~/.bashrc`, **ANTES de
  `ble-attach`**: si ble.sh pintara el prompt primero, fastfetch dibujaría el logo
  ASCII encima de esa primera línea y se solaparía con el prompt de starship.
  El saludo aplica `~/.cache/wal/sequences`
  y `gen_fastfetch.sh`, así que el logo y la paleta siguen atados a pywal, porque
  `apply_wal()` ya regenera `fastfetch/config.jsonc` en cada cambio de wallpaper.
  El motor de `~/.config/wal/` no se toca.
- **Fish no se desinstala:** `caelestia-shell` lo exige y Caelestia lo usa como
  intérprete (`caelestiafox` y la calculadora del launcher). Bash es el shell
  interactivo; fish queda como herramienta interna del entorno.
- **ble.sh (blesh-git):** `~/.bashrc` hace
  `source /usr/share/blesh/ble.sh --noattach` justo tras la guarda interactiva y
  `[[ ${BLE_VERSION-} ]] && ble-attach` al final, para que starship, direnv,
  zoxide, fzf, el OSC `133;A` y las abbr se configuren antes del attach. Da
  **resaltado de sintaxis en vivo** y **autosugerencias del historial** en texto
  fantasma (como fish): se aceptan con →, `C-f` o Fin; Enter NO acepta el
  fantasma. Las opciones `edit_abell=`, `edit_vbell=` y `edit_bell=` dejan la
  campana audible/visual apagada. Los atajos se registran con `ble-bind` en el
  hook `ATTACH`: Espacio y Enter expanden abbr, Tab (`_fzf_tab`) y Ctrl+R siguen
  en fzf, y Ctrl+Backspace/Alt+Backspace borran la palabra anterior. Si el
  paquete no está instalado, el bloque de `bind`/Readline sigue funcionando
  igual, sin ble.sh. `PROMPT_COMMAND` (OSC `133;A` + zoxide) y los hooks
  `PRECMD` de starship/direnv se encadenan sin duplicarse: ble.sh no emite OSC
  propio y direnv se engancha a `blehook PRECMD` al detectar `BLE_VERSION`.
- **Colores del autocompletado:** los faces de ble.sh traen fondos y contornos por
  defecto (`auto_complete bg=254`, `menu_filter_input bg=229`,
  `cmdinfo_cd_cdpath bg=155`) más `reverse`/`bold` en el menú. En el hook
  `ATTACH` se reescriben con `ble-face` para dejar **solo color de texto**: el
  fantasma y las coincidencias usan `fg=12` y el seleccionado `fg=15,bold`, es
  decir índices 12/15 de la paleta ANSI que `~/.cache/wal/sequences` redefine en
  cada cambio de wallpaper. La sugerencia se distingue por color, sin bloques ni
  bordes, y sigue a pywal en vivo.
- **Completado estilo Fish (fzf-tab-completion):** Tab abre una lista fzf
  navegable con flechas ↑/↓ y filtrable al escribir; hereda los colores de
  `FZF_DEFAULT_OPTS` (pywal) y no modifica `PROMPT_COMMAND`. El paquete
  `fzf-tab-completion-git` (AUR) instala el script en el sistema; el instalador
  lo copia a `~/.local/share/fzf-tab-completion/fzf-bash-completion.sh` (de ahí
  lo carga `~/.bashrc`, ~1 ms) y, si el paquete no está, lo descarga del upstream
  fijado por commit. **No se versiona el script de terceros**: sólo se guarda
  `shell/fzf-tab-completion.patch` (3 líneas) y se aplica en tiempo de
  instalación. El parche añade un 4º campo `flag\x02descripción` para que las
  flags de pacman conserven su descripción dentro de fzf, y usa `command ps` en
  la limpieza del coproc para que alias como `ps='sudo pacman -S'` no pidan
  contraseña al pulsar Tab.
- **Abreviaciones estilo Fish (abbr):** `~/.bashrc` define `ABBR` con las 27
  abreviaciones originales de Fish (`ga`, `gc`, `gs`, `ll`, `download`…) y
  `_expand_abbr`, conectada a Espacio y Enter con `bind -x` (fallback sin
  ble.sh) y con widgets `ble/widget/abbr-space` y `ble/widget/abbr-accept-line`
  cuando ble.sh está activo. Al escribir una
  abreviatura en posición de comando (inicio o tras `;`, `&&`, `||`, `|`) y
  pulsar Espacio/Enter, se sustituye por el comando completo en la línea; fuera
  de esa posición no se toca. Solo `ls` sigue siendo alias real. No interfiere
  con Tab (`_fzf_tab`), Ctrl+R, Ctrl+Backspace ni `PROMPT_COMMAND`: con un
  fantasma a la vista, Espacio y Enter cancelan la sugerencia antes de expandir.
- **Completado de pacman:** se instala en
  `~/.local/share/bash-completion/completions/pacman`. En modo fzf muestra cada
  flag con su descripción; en Readline nativo (si fzf-tab no está) imprime la
  tabla encima del prompt. bash-completion lo carga de forma perezosa al
  completar `pacman`, así que no afecta al arranque de `~/.bashrc`.
- Si un `caelestia install` posterior revierte `foot.ini` a `shell=fish`, vuelve
  a ejecutar `configure_shell()` (o el instalador) para re-aplicar el parche.
- `chsh` requiere contraseña (PAM `pam_unix`); el instalador lo intenta con
  `sudo` y, si no puede, te indica ejecutarlo a mano.
- **Pendiente (fase diferida):** parchear la calculadora del launcher de Caelestia
  para que use `bash -c` en vez de `fish -C`
  (`/etc/xdg/quickshell/caelestia/modules/launcher/items/CalcItem.qml`). Se hará
  en una fase posterior; ojo: un upgrade de Caelestia puede revertirlo.
