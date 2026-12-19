#!/usr/bin/env bash
# luchs unter Linux (x64) installieren oder aktualisieren – ein Befehl:
#
#   curl -fsSL https://raw.githubusercontent.com/jli-software/luchs-releases/main/install-linux.sh | bash
#
# Holt das neueste Release aus jli-software/luchs-releases, prüft die
# Prüfsumme und die Ed25519-Signatur (minisign, Schlüssel fest unten) samt
# Version und Dateiname, legt luchs nach ~/.local/bin/luchs und einen
# Startmenü-Eintrag mit Symbol an. Danach hält sich luchs selbst aktuell und
# prüft dabei beide Signaturen (Ed25519 und SLH-DSA). minisign aus den
# Distributionen (0.12) kennt SLH-DSA noch nicht – darum bei der ersten
# Installation nur Ed25519 (Entscheid Jonas, 11.12.2026). Ohne gültige
# Signatur installiert das Skript nie.
#
# Schalter:
#   --ci          letztes grünes CI-Artefakt von main (gh, Zugriff auf das
#                 private Repo nötig). NICHT SIGNIERT, nur für Entwicklung.
#   --entfernen   luchs, Startmenü-Eintrag und Symbol entfernen
#                 (Daten in ~/.local/share/luchs bleiben).
#
# Quelle: scripts/install-linux.sh im Repo luchs; eine Kopie liegt im
# öffentlichen Repo luchs-releases (dort nur kopieren, nicht ändern).
set -euo pipefail

REPO="jli-software/luchs-releases"
DEV_REPO="jli-software/luchs"
ASSET="luchs-linux-x64.tar.gz"
# Öffentlicher Ed25519-Schlüssel (gleich wie in crates/core/src/update.rs).
ED25519_KEY="RWQXmKR9EfRDWxsLZ0e7oYpiZ7BmzE0WnFEgyCPCodPLf0803HKTBokG"

BIN_DIR="$HOME/.local/bin"
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
BIN="$BIN_DIR/luchs"

say() { printf 'luchs: %s\n' "$*"; }
die() { printf 'luchs: %s\n' "$*" >&2; exit 1; }

mode="release"
case "${1:-}" in
    "") ;;
    --ci) mode="ci" ;;
    --entfernen) mode="remove" ;;
    -h|--help) echo "install-linux.sh [--ci | --entfernen] – siehe Kopf des Skripts"; exit 0 ;;
    *) die "unbekannter Schalter: $1 (--ci, --entfernen)" ;;
esac

if [ "$mode" = "remove" ]; then
    rm -f "$BIN" "$BIN_DIR/luchs.new" "$APP_DIR/luchs.desktop" "$ICON_DIR/luchs.svg"
    command -v update-desktop-database >/dev/null && update-desktop-database -q "$APP_DIR" 2>/dev/null || true
    say "entfernt. Daten und Logs bleiben in ${XDG_DATA_HOME:-$HOME/.local/share}/luchs."
    exit 0
fi

[ "$(uname -s)" = "Linux" ] || die "nur für Linux."
[ "$(uname -m)" = "x86_64" ] || die "nur für x64 (dieses Gerät: $(uname -m))."
for tool in curl tar sha256sum; do
    command -v "$tool" >/dev/null || die "$tool fehlt."
done

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

if [ "$mode" = "release" ]; then
    command -v minisign >/dev/null \
        || die "minisign fehlt (prüft die Signatur). Arch: sudo pacman -S minisign · Debian/Ubuntu: sudo apt install minisign"
    # /releases/latest leitet auf das neueste stabile Release um.
    latest="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")"
    tag="${latest##*/}"
    case "$tag" in v[0-9]*) ;; *) die "kein Release gefunden ($latest)." ;; esac
    version="${tag#v}"
    say "lade $version aus $REPO …"
    base="https://github.com/$REPO/releases/download/$tag"
    for f in "$ASSET" "$ASSET.minisig" SHA256SUMS.txt; do
        curl -fsSL --retry 3 -o "$work/$f" "$base/$f" || die "Download fehlgeschlagen: $f"
    done
    (cd "$work" && grep " $ASSET\$" SHA256SUMS.txt | sha256sum -c --status) \
        || die "Prüfsumme stimmt nicht – nichts installiert."
    comment="$(minisign -Q -V -m "$work/$ASSET" -x "$work/$ASSET.minisig" -P "$ED25519_KEY" 2>/dev/null)" \
        || die "Signatur (Ed25519) ungültig – nichts installiert."
    [ "$comment" = "luchs $version $ASSET" ] \
        || die "Signatur nennt „$comment“ statt „luchs $version $ASSET“ – nichts installiert."
    say "Prüfsumme und Signatur (Ed25519) gültig."
else
    command -v gh >/dev/null || die "gh fehlt (GitHub CLI, angemeldet mit Zugriff auf $DEV_REPO)."
    run="$(gh run list -R "$DEV_REPO" -w Build -b main -s success -L 1 --json databaseId -q '.[0].databaseId')"
    [ -n "$run" ] || die "kein grüner CI-Lauf auf main gefunden."
    say "ACHTUNG: CI-Artefakt aus Lauf $run – NICHT SIGNIERT, nur für Entwicklung."
    gh run download "$run" -R "$DEV_REPO" -n luchs-linux -D "$work" >/dev/null
fi

tar -xzf "$work/$ASSET" -C "$work" luchs
[ -x "$work/luchs" ] || die "luchs fehlt im Paket."

mkdir -p "$BIN_DIR" "$APP_DIR" "$ICON_DIR"
# Daneben schreiben und umbenennen: ein laufendes luchs stört nicht.
install -m 755 "$work/luchs" "$BIN_DIR/luchs.new"
mv -f "$BIN_DIR/luchs.new" "$BIN"

# Symbol (Kopie von assets/logo/luchs-tile.svg, ein Test hält sie gleich).
cat > "$ICON_DIR/luchs.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">
<title>luchs – mit Kachel (in der App, Startseite, Berichte)</title>
<defs>
<linearGradient id="tileG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3a3a3c"/><stop offset="1" stop-color="#1c1c1e"/></linearGradient>
<linearGradient id="shG" x1=".2" y1="0" x2=".8" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset=".55" stop-color="#d1d1d6"/><stop offset="1" stop-color="#8e8e93"/></linearGradient>
<radialGradient id="irisG" cx=".42" cy=".38" r=".7"><stop offset="0" stop-color="#ffd27a"/><stop offset=".45" stop-color="#ff9f0a"/><stop offset="1" stop-color="#c93400"/></radialGradient>
</defs>
<rect width="256" height="256" rx="58" fill="url(#tileG)"/>
<rect x="1.5" y="1.5" width="253" height="253" rx="56.5" fill="none" stroke="#fff" stroke-opacity=".07" stroke-width="3"/>
<g transform="translate(28 28) scale(0.78125)">
<path d="M128 26 C154 41 184 48 214 50 L214 118 C214 172 180 210 128 232 C76 210 42 172 42 118 L42 50 C72 48 102 41 128 26 Z" fill="url(#shG)"/>
<path d="M128 26 C154 41 184 48 214 50 L214 118 C214 172 180 210 128 232 Z" fill="#000" opacity=".12"/>
<path d="M128 44 C150 56 174 62 198 64 L198 118 C198 162 170 194 128 213 C86 194 58 162 58 118 L58 64 C82 62 106 56 128 44 Z" fill="none" stroke="#fff" stroke-opacity=".55" stroke-width="3"/>
<path d="M70 128 C96 92 160 92 186 128 C160 164 96 164 70 128 Z" fill="#1c1c1e"/>
<circle cx="128" cy="128" r="25" fill="url(#irisG)"/>
<ellipse cx="128" cy="128" rx="5.5" ry="19" fill="#1c1c1e"/>
<circle cx="137" cy="118" r="4.5" fill="#fff" opacity=".9"/>
</g>
</svg>
SVG

cat > "$APP_DIR/luchs.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=luchs
GenericName=Netzwerk- und Software-Prüfung
Comment=Ins eigene Netz und ins Software-Inventar hineinschauen
Exec=$BIN
Icon=luchs
Terminal=false
Categories=Network;Security;Utility;
StartupWMClass=luchs
DESKTOP
command -v update-desktop-database >/dev/null && update-desktop-database -q "$APP_DIR" 2>/dev/null || true
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -t "${ICON_DIR%/scalable/apps}" 2>/dev/null || true

say "installiert: $("$BIN" --version) → $BIN"
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) say "Hinweis: $BIN_DIR steht nicht im PATH." ;; esac
say "Starten über das Startmenü (luchs) oder mit: luchs"
