#!/data/data/com.termux/files/usr/bin/bash
# =============================================================================
#  VS Sonic Mobile Port - subir todo a GitHub desde Termux
#
#  Qué hace:
#   1. Busca el mod: primero dentro de la carpeta mod/ del port (la carpeta del
#      juego de PC tal cual, o los 7 zips), si no, los 7 zips en Descargas
#   2. Arma el proyecto del APK: código del port + el mod completo (nada se pierde:
#      lo que es solo de Windows va a la carpeta pc_original/)
#   3. Crea el repositorio en tu cuenta (D-EngineCrew) y sube todo por partes
#   4. Al final sube el workflow: GitHub Actions compila el APK solo
#
#  Uso (desde Termux):
#     bash subir_a_github.sh                  -> repo "VS-Sonic-Mobile"
#     bash subir_a_github.sh MiRepo           -> otro nombre de repo
#     PARTS_DIR=/ruta/a/las/partes bash subir_a_github.sh
#     SOLO_ARMAR=1 bash subir_a_github.sh     -> solo arma el proyecto (no sube)
# =============================================================================

set -u

OWNER="D-EngineCrew"
EMAIL="dylanalvarezandre60@gmail.com"
REPO="${1:-VS-Sonic-Mobile}"
WORK="$HOME/$REPO"
TMP="$HOME/.vssonic_tmp"
CHUNK_MB=90          # tamaño de cada envío (los envíos chicos fallan menos con datos móviles)

PORT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

c_ok()   { printf '\033[1;32m%s\033[0m\n' "$*"; }
c_info() { printf '\033[1;36m%s\033[0m\n' "$*"; }
c_warn() { printf '\033[1;33m%s\033[0m\n' "$*"; }
c_err()  { printf '\033[1;31m%s\033[0m\n' "$*"; }
die()    { c_err "ERROR: $*"; exit 1; }

c_info "=============================================="
c_info "   VS SONIC - Port a Android (APK)"
c_info "   Cuenta: $OWNER   Repo: $REPO"
c_info "=============================================="

# -----------------------------------------------------------------------------
# 0. Programas necesarios
# -----------------------------------------------------------------------------
need=()
for cmd in git gh unzip find stat; do
	command -v "$cmd" > /dev/null 2>&1 || need+=("$cmd")
done
if [ ${#need[@]} -gt 0 ]; then
	c_info "Instalando: git gh unzip findutils coreutils"
	pkg update -y > /dev/null 2>&1
	pkg install -y git gh unzip findutils coreutils || die "no se pudieron instalar los programas"
fi

if [ ! -d "$HOME/storage/shared" ]; then
	c_warn "Termux necesita permiso para leer tus Descargas. Toca PERMITIR en la ventana que aparece."
	termux-setup-storage
	sleep 5
fi

# -----------------------------------------------------------------------------
# 1. Sesión de GitHub (ya iniciada) + permiso "workflow"
# -----------------------------------------------------------------------------
gh auth status -h github.com > /dev/null 2>&1 || {
	c_warn "No hay sesión de GitHub en Termux. Iniciando sesión..."
	gh auth login -h github.com -p https -w || die "no se pudo iniciar sesión"
}
# Para subir el archivo .github/workflows/*.yml el token necesita el permiso "workflow"
if ! gh auth status -h github.com 2>&1 | grep -qi "workflow"; then
	c_warn "Tu sesión no tiene el permiso 'workflow' (necesario para subir el .yml que compila el APK)."
	c_warn "Se abrirá la autorización: copia el código que aparece y acéptalo en el navegador."
	gh auth refresh -h github.com -s workflow || c_warn "No se pudo agregar el permiso; el .yml podría ser rechazado al final."
fi
gh auth setup-git > /dev/null 2>&1

# -----------------------------------------------------------------------------
# 2. Buscar el mod
#    a) dentro del port, en la carpeta mod/ (o en cualquier carpeta del port):
#       - la carpeta del juego de PC tal cual (la que tiene Sonic.exe, assets/ y mods/Sonic/)
#       - o los 7 zips (con el nombre que sea)
#       - o los 7 zips ya descomprimidos (carpetas vs_sonic_part1 ... vs_sonic_part7)
#    b) si no está dentro del port: los 7 zips en Descargas / ~ / PARTS_DIR
# -----------------------------------------------------------------------------
c_info "Buscando el mod..."

part_num_of() { printf '%s' "$1" | grep -oiE 'vs_sonic_parte?[1-7]' | head -n 1 | grep -oE '[1-7]$'; }

# a.1) carpeta completa del juego de PC dentro del port
GAME=""
while IFS= read -r -d '' s; do
	g=$(dirname "$(dirname "$s")")
	[ "$g" = "$PORT_DIR" ] && continue
	if [ -d "$g/assets" ] && [ -f "$s/states/TitleState.hx" ]; then GAME="$g"; break; fi
done < <(find "$PORT_DIR" -maxdepth 6 \( -path "$PORT_DIR/overrides" -o -path "$PORT_DIR/source" -o -path "$PORT_DIR/.github" \) -prune -o -type d -iname 'Sonic' -path '*/mods/*' -print0 2>/dev/null)

declare -A PART
declare -A PART_TIME
declare -A PART_LOCAL
# guarda la mejor opción para la parte $1: lo que está dentro del port gana; si no, la más nueva
add_part() {
	local n="$1" src="$2" loc="$3" t
	t=$(stat -c %Y "$src" 2>/dev/null || echo 0)
	if [ -n "${PART[$n]:-}" ]; then
		[ "${PART_LOCAL[$n]}" = 1 ] && [ "$loc" = 0 ] && return 0
		[ "${PART_LOCAL[$n]}" = "$loc" ] && [ "$t" -le "${PART_TIME[$n]}" ] && return 0
	fi
	PART[$n]="$src"; PART_TIME[$n]="$t"; PART_LOCAL[$n]="$loc"
}
# zips: se reconocen por la carpeta que traen dentro (vs_sonic_partN/), no por el nombre
scan_zips() {
	local dir="$1" depth="$2" loc="$3" name="$4" z top num
	[ -d "$dir" ] || return 0
	while IFS= read -r -d '' z; do
		top=$(unzip -Z1 "$z" 2>/dev/null | head -n 1)
		num=$(part_num_of "$top")
		[ -n "$num" ] && add_part "$num" "$z" "$loc"
	done < <(find "$dir" -maxdepth "$depth" \( -path "$WORK" -o -path "$TMP" \) -prune -o -type f -iname "$name" -print0 2>/dev/null)
}
# carpetas ya descomprimidas (si quedó vs_sonic_part1/vs_sonic_part1/..., entra hasta la de adentro)
resolve_part_dir() {
	local d="$1" only
	while [ "$(find "$d" -mindepth 1 -maxdepth 1 ! -name '.*' ! -iname 'desktop.ini' | wc -l)" = 1 ]; do
		only=$(find "$d" -mindepth 1 -maxdepth 1 -type d ! -name '.*' | head -n 1)
		[ -n "$only" ] && [ -n "$(part_num_of "$(basename "$only")")" ] || break
		d="$only"
	done
	printf '%s' "$d"
}
scan_dirs() {
	local dir="$1" depth="$2" d num
	[ -d "$dir" ] || return 0
	while IFS= read -r -d '' d; do
		num=$(part_num_of "$(basename "$d")")
		[ -n "$num" ] && add_part "$num" "$(resolve_part_dir "$d")" 1
	done < <(find "$dir" -maxdepth "$depth" -type d -iname 'vs_sonic_part*' -print0 2>/dev/null)
}

if [ -n "$GAME" ]; then
	c_ok "  carpeta del juego: $GAME"
else
	scan_dirs  "$PORT_DIR" 4
	scan_zips  "$PORT_DIR" 4 1 '*.zip'
	[ -n "${PARTS_DIR:-}" ] && scan_zips "$PARTS_DIR" 2 0 '*.zip'
	for d in "$PORT_DIR/.." "$HOME" "$HOME/storage/downloads" "$HOME/storage/shared/Download" "/sdcard/Download" "/storage/emulated/0/Download"; do
		scan_zips "$d" 2 0 '*vs_sonic_part*.zip'
	done

	missing=""
	for n in 1 2 3 4 5 6 7; do
		if [ -n "${PART[$n]:-}" ]; then
			c_ok "  parte $n: ${PART[$n]}"
		else
			missing="$missing $n"
		fi
	done
	[ -n "$missing" ] && die "no encontré el mod (faltan las partes:$missing).
   Pon dentro de la carpeta mod/ del port la carpeta del juego de PC (la que tiene Sonic.exe)
   o los 7 zips, o deja los 7 zips en Descargas, y vuelve a correr el script."
fi

# espacio libre (el mod + el historial de git necesitan ~1.6 GB)
free_mb=$(df -m "$HOME" | awk 'NR==2 {print $4}')
if [ -n "$free_mb" ] && [ "$free_mb" -lt 1700 ]; then
	c_warn "Solo tienes ${free_mb} MB libres. Se recomiendan ~1.7 GB. Continuo de todas formas..."
fi

# -----------------------------------------------------------------------------
# 3. Armar el proyecto
# -----------------------------------------------------------------------------
if [ -d "$WORK/.git" ]; then
	c_warn "Ya existe $WORK (de un intento anterior). Se reutiliza: solo se suben los cambios."
fi
mkdir -p "$WORK"
rm -rf "$TMP"
mkdir -p "$TMP"

# el mod que está dentro del port NO se copia como código (se acomoda aparte)
excl=(--exclude='./termux/*.log' --exclude='*.zip' --no-wildcards)
for d in "$PORT_DIR"/*; do
	case "$(basename "$d")" in [Mm][Oo][Dd]|[Mm][Oo][Dd][Ss]) excl+=(--exclude="./$(basename "$d")") ;; esac
done
for src in "$GAME" "${PART[@]}"; do
	[ -n "$src" ] || continue
	case "$src" in "$PORT_DIR"/*)
		rel="${src#"$PORT_DIR"/}"; top="${rel%%/*}"
		case "$top" in source|art|assets|overrides|termux|.github) excl+=(--exclude="./$rel") ;; *) excl+=(--exclude="./$top") ;; esac
	;; esac
done

c_info "Copiando el código del port..."
( cd "$PORT_DIR" && tar cf - "${excl[@]}" . ) | ( cd "$WORK" && tar xf - ) || die "no se pudo copiar el port"

mkdir -p "$WORK/mods/Sonic" "$WORK/assets/week_assets" "$WORK/pc_original"

# mueve el contenido de $1 dentro de $2 (mezclando carpetas)
merge_into() {
	local from="$1" to="$2"
	mkdir -p "$to"
	( cd "$from" && tar cf - . ) | ( cd "$to" && tar xf - ) || die "no se pudo copiar $from"
}
# copia $1 (archivo o carpeta) dentro de la carpeta $2
copy_any() {
	mkdir -p "$2"
	if [ -d "$1" ]; then merge_into "$1" "$2/$(basename "$1")"
	else cp -f "$1" "$2/" || die "no se pudo copiar $1"; fi
}
# assets/ del juego de PC: lo que usa el APK va a assets/, las ndll de Windows a pc_original/
place_assets() {
	local e b
	for e in "$1"/*; do
		[ -e "$e" ] || continue
		b=$(basename "$e")
		case "$b" in
			ndlls) copy_any "$e" "$WORK/pc_original/assets" ;;
			week*) if [ -d "$e" ]; then copy_any "$e" "$WORK/assets/week_assets"; else copy_any "$e" "$WORK/assets"; fi ;;
			*) copy_any "$e" "$WORK/assets" ;;
		esac
	done
}
# raíz del juego de PC: assets/ y mods/ al APK, todo lo demás (exe, dll, plugins...) a pc_original/
place_root() {
	local e b
	for e in "$1"/*; do
		[ -e "$e" ] || continue
		b=$(basename "$e")
		if [ -d "$e" ] && [ "$b" = "assets" ]; then place_assets "$e"
		elif [ -d "$e" ] && [ "$b" = "mods" ]; then
			local m; for m in "$e"/*; do [ -e "$m" ] && copy_any "$m" "$WORK/mods"; done
		else copy_any "$e" "$WORK/pc_original"; fi
	done
}

# deja en $P la carpeta de la parte $1 (si es zip, la extrae primero)
P=""
extract_part() {
	local n="$1" src="${PART[$1]}"
	if [ -d "$src" ]; then
		c_info "Copiando parte $n (carpeta)..."
		P="$src"
		return 0
	fi
	c_info "Extrayendo parte $n ($(du -h "$src" | cut -f1))..."
	rm -rf "$TMP/p$n"
	mkdir -p "$TMP/p$n"
	unzip -q -o "$src" -d "$TMP/p$n" || die "no se pudo abrir $src (¿está completo?)"
	P=$(find "$TMP/p$n" -mindepth 1 -maxdepth 1 -type d | head -n 1)
	[ -n "$P" ] || die "la parte $n está vacía"
}

if [ -n "$GAME" ]; then
	c_info "Acomodando la carpeta del juego..."
	place_root "$GAME"
else
	# parte 1: ejecutable y archivos de Windows / parte 2: assets base + crash, lua, scripts
	for n in 1 2; do
		extract_part $n
		place_root "$P"
		rm -rf "$TMP/p$n"
	done
	# partes 3 a 6: el mod (mods/Sonic)
	for n in 3 4 5 6; do
		extract_part $n
		merge_into "$P" "$WORK/mods/Sonic"
		rm -rf "$TMP/p$n"
	done
	# parte 7: manifest y plugins de VLC para Windows
	extract_part 7
	merge_into "$P" "$WORK/pc_original"
	rm -rf "$TMP/p7"
fi

[ -f "$WORK/mods/Sonic/states/TitleState.hx" ] || die "el mod quedó incompleto: falta mods/Sonic/states/TitleState.hx"

# --- cambios del port encima del mod (scripts adaptados a Android)
if [ -d "$WORK/overrides/mods" ]; then
	c_info "Aplicando los scripts adaptados para Android..."
	merge_into "$WORK/overrides/mods" "$WORK/mods"
fi
[ -f "$WORK/mods/modsList.txt" ] || cp -f "$WORK/pc_original/modsList.txt" "$WORK/mods/modsList.txt" 2>/dev/null || printf 'Sonic|1' > "$WORK/mods/modsList.txt"
mkdir -p "$WORK/assets/vwindow"
cp -f "$WORK/pc_original/do NOT readme.txt" "$WORK/assets/vwindow/readme.txt" 2>/dev/null || true
rm -rf "$TMP"

c_ok "Proyecto armado en $WORK ($(du -sh "$WORK" --exclude=.git 2>/dev/null | cut -f1))"

# archivos de más de 100 MB no entran en GitHub
big=$(find "$WORK" -path "$WORK/.git" -prune -o -type f -size +99M -print)
[ -n "$big" ] && die "estos archivos pesan más de 100 MB y GitHub no los acepta:\n$big"

# SOLO_ARMAR=1 bash subir_a_github.sh  -> solo arma el proyecto, no sube nada (para revisar)
if [ -n "${SOLO_ARMAR:-}" ]; then
	c_ok "Listo (SOLO_ARMAR): revisa $WORK. No se subió nada."
	exit 0
fi

# -----------------------------------------------------------------------------
# 4. Repositorio
# -----------------------------------------------------------------------------
cd "$WORK" || die "no existe $WORK"

if [ ! -d .git ]; then
	git init -q -b main
fi
git config user.name "$OWNER"
git config user.email "$EMAIL"
git config http.postBuffer 524288000
git config core.compression 0     # los ogg/png/mp4 ya vienen comprimidos: así es más rápido
git config pack.window 0
git config core.autocrlf false

if ! gh repo view "$OWNER/$REPO" > /dev/null 2>&1; then
	c_info "Creando el repositorio $OWNER/$REPO..."
	gh repo create "$OWNER/$REPO" --public --description "VS Sonic (FNF) - port completo a Android (APK)" > /dev/null \
		|| die "no se pudo crear el repositorio $OWNER/$REPO"
else
	c_warn "El repositorio $OWNER/$REPO ya existe: se usa ese."
fi
git remote remove origin > /dev/null 2>&1
git remote add origin "https://github.com/$OWNER/$REPO.git"

# si el repo ya tenía commits (intento anterior), continuar desde ahí
if git ls-remote --exit-code --heads origin main > /dev/null 2>&1; then
	git fetch -q origin main && git reset -q origin/main 2>/dev/null || true
fi

push_now() {
	local i
	for i in 1 2 3 4 5; do
		if git push -q -u origin main; then return 0; fi
		c_warn "  el envío falló (intento $i/5), reintentando en 15 s..."
		sleep 15
	done
	die "no se pudo subir. Revisa tu conexión y vuelve a correr el script (continúa donde quedó)."
}

# commit + push de una lista de archivos (separados por \0) en tandas de ~CHUNK_MB
upload_paths() {
	local label="$1"; shift
	local batch=() size=0 part=1 f s limit=$((CHUNK_MB * 1048576))
	while IFS= read -r -d '' f; do
		s=$(stat -c %s "$f")
		if [ ${#batch[@]} -gt 0 ] && [ $((size + s)) -gt $limit ]; then
			printf '%s\0' "${batch[@]}" | git add --pathspec-from-file=- --pathspec-file-nul
			if ! git diff --cached --quiet; then
				git commit -q -m "$label ($part)"
				c_info "  subiendo $label ($part) - $((size / 1048576)) MB"
				push_now
			fi
			part=$((part + 1)); batch=(); size=0
		fi
		batch+=("$f"); size=$((size + s))
	done < <(find "$@" -type f -print0 2>/dev/null | sort -z)
	if [ ${#batch[@]} -gt 0 ]; then
		printf '%s\0' "${batch[@]}" | git add --pathspec-from-file=- --pathspec-file-nul
		if ! git diff --cached --quiet; then
			git commit -q -m "$label ($part)"
			c_info "  subiendo $label ($part) - $((size / 1048576)) MB"
			push_now
		fi
	fi
}

c_info "Subiendo (por partes, puede tardar según tu internet)..."

# 1) el código del port (sin el workflow todavía, así no se compila a medias)
upload_paths "Port: código fuente" source Project.xml hmm.json art key.keystore README.md LICENSE .gitattributes .gitignore hxformat.json termux overrides assets/vwindow assets/shared/mobile
# 2) assets base
upload_paths "Assets base" assets
# 3) el mod, carpeta por carpeta
for sub in mods/Sonic/*; do
	[ -e "$sub" ] || continue
	upload_paths "Mod: $(basename "$sub")" "$sub"
done
upload_paths "Mod: lista de mods" mods/modsList.txt
# 4) lo que es solo de PC (exe, dll, plugins de VLC) - no va dentro del APK
upload_paths "Archivos originales de PC" pc_original
# 5) cualquier cosa que faltara (menos el workflow)
git add -A -- . ':(exclude).github'
if ! git diff --cached --quiet; then
	git commit -q -m "Resto de archivos"
	push_now
fi
# 6) el workflow AL FINAL: este push empieza la compilación del APK
upload_paths "GitHub Actions: compilar APK" .github

c_ok "=============================================="
c_ok " ¡Listo! Todo está en https://github.com/$OWNER/$REPO"
c_ok "=============================================="
echo
c_info "GitHub ya está compilando el APK (tarda ~40-70 min):"
echo "   https://github.com/$OWNER/$REPO/actions"
echo
c_info "Cuando termine, el APK queda en:"
echo "   https://github.com/$OWNER/$REPO/releases/tag/latest   (VS-Sonic-Mobile.apk)"
echo
c_info "Para ver el progreso desde Termux:  gh run watch -R $OWNER/$REPO"
echo
c_warn "Puedes borrar la copia local cuando quieras:  rm -rf \"$WORK\""
[ -n "$GAME" ] || [ -n "${PART[1]:-}" ] && case "${GAME:-${PART[1]}}" in "$PORT_DIR"/*)
	c_warn "y la carpeta del port con el mod adentro:     rm -rf \"$PORT_DIR\"" ;; esac
