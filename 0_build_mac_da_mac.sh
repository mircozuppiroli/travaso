#!/bin/bash
# 0_build_mac_da_mac.sh - Travaso per macOS, serie 0_build_* come gli altri progetti.
# Da lanciare sul Mac. Passi: 1) pulizia  2) ricompila tutto con lazbuild
#   3) Travaso.app con icona e librerie  4) dmg  5) controllo del dmg finito
# Uscita: travaso_<versione>_mac.dmg nella cartella del progetto.
#   ./0_build_mac_da_mac.sh
# SENZA_BUILD=1 usa l'eseguibile gia' compilato.  LAZBUILD=... se non e' al solito posto.
# Wine non sta nel dmg: lo scarica Travaso la prima volta.
set -e -o pipefail
cd "$(dirname "$0")"
# La versione si legge dal programma, e deve essere uguale a quella del progetto.
VERSIONE=$(sed -n "s/.*VersioneTravaso *= *'\([^']*\)'.*/\1/p" usistema.pas | head -n 1)
lpi() { local n; n=$(sed -n "s/.*<$1 Value=\"\([0-9]*\)\".*/\1/p" travaso_osx.lpi | head -n 1); echo "${n:-0}"; }
DELPROGETTO="$(lpi MajorVersionNr).$(lpi MinorVersionNr).$(lpi RevisionNr).$(lpi BuildNr)"
F="travaso_${VERSIONE}_mac.dmg"
ESE=bin/mac/travaso      # quello di Linux e' in bin/linux: Nextcloud non li confonde
errore() { echo "❌ $1"; exit 1; }
[ "$VERSIONE" = "$DELPROGETTO" ] || errore "Versioni diverse: $VERSIONE in usistema.pas, $DELPROGETTO in travaso_osx.lpi."
[ "$(uname)" = Darwin ] || errore "Questo script va lanciato sul Mac."
for f in travaso_osx.lpi travaso.lpr travaso.png pacchetto/Sblocca_Travaso.command "pacchetto/Leggimi Mac.txt"; do
  [ -f "$f" ] || errore "Manca il file: $f"
done
echo "🍎 Travaso $VERSIONE per macOS"
D=$(mktemp -d); MONTATO=
fine() {
  [ -z "$MONTATO" ] || hdiutil detach "$D/controllo" -force >/dev/null 2>&1 || true
  # Se qualcosa va storto prima della fine, torna l'eseguibile di prima.
  if [ -f "$D/travaso.prima" ] && [ ! -f "$ESE" ]; then mv "$D/travaso.prima" "$ESE"; fi
  rm -rf "${D:?}"
}
trap fine EXIT

if [ "${SENZA_BUILD:-0}" != 1 ]; then
  for l in "$LAZBUILD" "$HOME/Applications/Lazarus 5.0RC1/lazbuild" "$HOME/Applications/Lazarus 5/lazbuild" /Applications/Lazarus/lazbuild "$(command -v lazbuild || true)"; do
    [ -n "$l" ] && [ -x "$l" ] && break; l=
  done
  [ -n "$l" ] || errore "lazbuild non trovato: indica dov'e' con LAZBUILD=..."
  L=$(dirname "$l")
  C1=(); [ -d "$L/config" ] && C1=(--pcp="$L/config")   # lo stesso compilatore del programma Lazarus

  echo "🧹 Pulizia..."
  # Solo cio' che il compilatore ricrea. lib/x86_64-linux non si tocca.
  rm -rf lib/x86_64-darwin lib/aarch64-darwin
  rm -f link[0-9]*.res linkfiles[0-9]*.res symbol_order*.fpc ppaslink.sh
  mkdir -p "$(dirname "$ESE")"
  if [ -f "$ESE" ]; then mv "$ESE" "$D/travaso.prima"; fi

  echo "🔨 Compilazione..."
  if ! "$l" --lazarusdir="$L" "${C1[@]}" --ws=cocoa --build-all travaso_osx.lpi > build_mac.log 2>&1; then
    grep -E 'Error|Fatal' build_mac.log | tail -n 15 || true
    errore "Compilazione non riuscita: dettagli in build_mac.log"
  fi
  grep 'lines compiled' build_mac.log | tail -n 1 || true
fi
[ -f "$ESE" ] && file -L "$ESE" | grep -q Mach-O || errore "L'eseguibile per Mac non c'e'."

echo "📦 Travaso.app..."
C="$D/dmg/Travaso.app/Contents"
mkdir -p "$C/MacOS" "$C/Resources" "$D/icona.iconset"
cp LICENSE THIRD_PARTY_NOTICES.md "$C/Resources/"
cp -R licenses "$C/Resources/"
cp -L "$ESE" "$C/MacOS/travaso"; chmod 755 "$C/MacOS/travaso"; strip -S "$C/MacOS/travaso"
CABEXTRACT=${CABEXTRACT:-$(command -v cabextract || true)}
[ -n "$CABEXTRACT" ] && [ -x "$CABEXTRACT" ] || errore "Indica il binario cabextract per il pacchetto con CABEXTRACT=..."
CABEXTRACT=$(perl -MCwd=abs_path -e 'print abs_path($ARGV[0])' "$CABEXTRACT")
CAB_LICENSE="${CABEXTRACT_LICENSE:-$(dirname "$CABEXTRACT")/../COPYING}"
[ -f "$CAB_LICENSE" ] || errore "Indica la licenza con CABEXTRACT_LICENSE=..."
cp "$CABEXTRACT" "$C/MacOS/cabextract"
chmod 755 "$C/MacOS/cabextract"
cp "$CAB_LICENSE" "$C/Resources/cabextract-COPYING"
for n in 16 32 128 256 512; do
  sips -z $n $n travaso.png --out "$D/icona.iconset/icon_${n}x$n.png" >/dev/null
  sips -z $((n*2)) $((n*2)) travaso.png --out "$D/icona.iconset/icon_${n}x$n@2x.png" >/dev/null
done
iconutil -c icns "$D/icona.iconset" -o "$C/Resources/travaso.icns" || echo "Icona personalizzata non disponibile"
printf 'APPL????' > "$C/PkgInfo"
cat > "$C/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>it</string>
<key>CFBundleExecutable</key><string>travaso</string>
<key>CFBundleIconFile</key><string>travaso</string>
<key>CFBundleIdentifier</key><string>it.demicons.travaso</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleName</key><string>Travaso</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSIONE</string>
<key>CFBundleVersion</key><string>$VERSIONE</string>
<key>NSHighResolutionCapable</key><true/>
<key>CFBundleDocumentTypes</key><array><dict>
<key>CFBundleTypeName</key><string>Programma Windows</string>
<key>CFBundleTypeRole</key><string>Viewer</string>
<key>LSHandlerRank</key><string>Alternate</string>
<key>CFBundleTypeExtensions</key><array><string>exe</string><string>msi</string></array>
</dict></array>
</dict></plist>
P

# Librerie: quelle di macOS ci sono su ogni Mac. Le altre, se un giorno ne
# servissero, vanno dentro l'app insieme a quelle da cui dipendono.
esterne() { otool -L "$1" | sed -n 's/^[[:space:]]\(.*\) (compat.*/\1/p' | grep -v -E '^(/usr/lib/|/System/Library/|@executable_path/)' || true; }
E=$(esterne "$C/MacOS/travaso")
if [ -n "$E" ]; then
  echo "🔗 Librerie da mettere nell'app:"; echo "$E" | sed 's/^/   /'
  command -v dylibbundler >/dev/null || errore "Serve dylibbundler (sudo port install dylibbundler)."
  dylibbundler -cd -of -ns -b -s /opt/local/lib -s /usr/local/lib -s /opt/homebrew/lib \
    -x "$C/MacOS/travaso" -d "$C/Frameworks/" -p "@executable_path/../Frameworks/" > "$D/librerie.log" 2>&1 </dev/null \
    || { tail -n 5 "$D/librerie.log"; errore "Librerie non copiate."; }
  for f in "$C/MacOS/travaso" "$C/Frameworks/"*; do
    [ -z "$(esterne "$f")" ] || errore "$(basename "$f") cerca ancora librerie fuori dall'app."
  done
else
  echo "🔗 Librerie: usa solo quelle di macOS, nessuna da aggiungere."
fi
xattr -cr "$D/dmg/Travaso.app"
codesign --force --deep -s - "$D/dmg/Travaso.app" 2>/dev/null || errore "Firma locale non riuscita."

if [ "${SOLO_ZIP:-0}" = 1 ]; then
  codesign --verify --deep --strict "$D/dmg/Travaso.app"
  ditto -c -k --keepParent "$D/dmg/Travaso.app" "$D/travaso_${VERSIONE}_mac.zip"
  mv -f "$D/travaso_${VERSIONE}_mac.zip" .
  exit 0
fi

echo "💿 Creazione del dmg..."
ln -s /Applications "$D/dmg/Applicazioni"
cp pacchetto/Sblocca_Travaso.command "$D/dmg/"; chmod 755 "$D/dmg/Sblocca_Travaso.command"
cp "pacchetto/Leggimi Mac.txt" "$D/dmg/Leggimi.txt"
cp LICENSE THIRD_PARTY_NOTICES.md "$D/dmg/"
cp -R licenses "$D/dmg/"
hdiutil create -volname "Travaso $VERSIONE" -srcfolder "$D/dmg" -format UDZO -ov "$D/$F" >/dev/null

echo "🔎 Controllo del dmg..."
mkdir "$D/controllo"
hdiutil attach -nobrowse -readonly -mountpoint "$D/controllo" "$D/$F" >/dev/null; MONTATO=1
codesign --verify --deep --strict "$D/controllo/Travaso.app" || errore "La firma dentro il dmg non e' valida."
diff -r "$D/dmg/Travaso.app" "$D/controllo/Travaso.app" >/dev/null || errore "L'app dentro il dmg non e' uguale a quella creata."
for f in Applicazioni Sblocca_Travaso.command Leggimi.txt; do
  [ -e "$D/controllo/$f" ] || errore "Nel dmg manca $f"
done
for f in LICENSE THIRD_PARTY_NOTICES.md; do
  cmp -s "$f" "$D/controllo/$f" || errore "Nel dmg manca $f o il suo contenuto non coincide."
done
diff -r licenses "$D/controllo/licenses" >/dev/null || errore "Nel dmg le licenze dei componenti non coincidono."
hdiutil detach "$D/controllo" >/dev/null; MONTATO=
mv -f "$D/$F" "$F"      # il dmg di prima si sostituisce solo adesso, a controlli passati
echo "✅ Creato: $PWD/$F ($(du -h "$F" | cut -f1 | tr -d ' '))"
echo "   sha256 $(shasum -a 256 "$F" | cut -d' ' -f1)"
