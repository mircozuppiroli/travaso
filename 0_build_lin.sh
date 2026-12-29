#!/bin/bash
# 0_build_lin.sh - Travaso per Linux, gemello di 0_build_mac_da_mac.sh.
# Da lanciare su Linux. Passi: 1) pulizia  2) compila la libreria C e Travaso
#   3) pacchetto .deb  4) controllo del .deb finito
# Uscita: travaso_<versione>_amd64.deb nella cartella del progetto.
#   ./0_build_lin.sh
# SENZA_BUILD=1 usa l'eseguibile gia' compilato.  LAZBUILD=... se non e' al solito posto.
# Non installa niente. Wine non sta nel .deb: lo scarica Travaso la prima volta.
set -e -o pipefail
cd "$(dirname "$0")"
# La versione si legge dal programma, e deve essere uguale a quella del progetto.
VERSIONE=$(sed -n "s/.*VersioneTravaso *= *'\([^']*\)'.*/\1/p" usistema.pas | head -n 1)
lpi() { local n; n=$(sed -n "s/.*<$1 Value=\"\([0-9]*\)\".*/\1/p" travaso_lin.lpi | head -n 1); echo "${n:-0}"; }
DELPROGETTO="$(lpi MajorVersionNr).$(lpi MinorVersionNr).$(lpi RevisionNr).$(lpi BuildNr)"
F="travaso_${VERSIONE}_amd64.deb"
ESE=bin/linux/travaso    # quello del Mac e' in bin/mac: Nextcloud non li confonde
errore() { echo "❌ $1"; exit 1; }
[ "$VERSIONE" = "$DELPROGETTO" ] || errore "Versioni diverse: $VERSIONE in usistema.pas, $DELPROGETTO in travaso_lin.lpi."
[ "$(uname)" = Linux ] || errore "Questo script va lanciato su Linux."
for f in travaso_lin.lpi travaso.lpr travaso.png pacchetto/{crea_deb.sh,travaso.desktop,travaso.sh,postinst,prerm}; do
  [ -f "$f" ] || errore "Manca il file: $f"
done
for p in dpkg-deb dpkg-shlibdeps fakeroot strip file python3; do
  command -v $p >/dev/null || errore "Manca il programma: $p"
done
python3 -c 'import PIL' 2>/dev/null || errore "Manca python3-pil, serve per le icone."
echo "🐧 Travaso $VERSIONE per Linux"
D=$(mktemp -d)
fine() {
  # Se qualcosa va storto prima della fine, torna l'eseguibile di prima.
  if [ -f "$D/travaso.prima" ] && [ ! -f "$ESE" ]; then mv "$D/travaso.prima" "$ESE"; fi
  rm -rf "${D:?}"
}
trap fine EXIT

if [ "${SENZA_BUILD:-0}" != 1 ]; then
  l=${LAZBUILD:-$(command -v lazbuild || true)}
  [ -n "$l" ] && [ -x "$l" ] || errore "lazbuild non trovato: indica dov'e' con LAZBUILD=..."
  compilatore=${CC:-cc}
  command -v "$compilatore" >/dev/null || errore "Compilatore C non trovato: installa build-essential oppure imposta CC."
  [ -f rete/condivisi.c ] || errore "Manca il file: rete/condivisi.c"
  echo "🔧 Compilazione di rete/condivisi.so..."
  "$compilatore" -shared -fPIC -O2 -s -o "$D/condivisi.so" rete/condivisi.c \
    || errore "Compilazione di rete/condivisi.so non riuscita."
  mv -f "$D/condivisi.so" rete/condivisi.so

  echo "🧹 Pulizia..."
  # Solo cio' che il compilatore ricrea. lib/*-darwin e bin/mac non si toccano.
  rm -rf lib/x86_64-linux
  rm -f link[0-9]*.res linkfiles[0-9]*.res ppaslink.sh
  mkdir -p "$(dirname "$ESE")"
  if [ -f "$ESE" ]; then mv "$ESE" "$D/travaso.prima"; fi

  echo "🔨 Compilazione..."
  if ! "$l" --build-all travaso_lin.lpi > build_lin.log 2>&1; then
    grep -E 'Error|Fatal' build_lin.log | tail -n 15 || true
    errore "Compilazione non riuscita: dettagli in build_lin.log"
  fi
  grep 'lines compiled' build_lin.log | tail -n 1 || true
fi
[ -f "$ESE" ] && file "$ESE" | grep -q 'ELF 64-bit.*x86-64' || errore "L'eseguibile per Linux non c'e'."
if ldd "$ESE" | grep 'not found'; then errore "All'eseguibile mancano queste librerie."; fi

echo "📦 Creazione del .deb..."
SENZA_BUILD=1 USCITA="$D" bash pacchetto/crea_deb.sh "$VERSIONE" > "$D/deb.log" 2>&1 \
  || { tail -n 15 "$D/deb.log"; errore "Pacchetto non riuscito."; }

echo "🔎 Controllo del .deb..."
[ "$(dpkg-deb -f "$D/$F" Version)" = "$VERSIONE" ] || errore "Il .deb non ha la versione giusta."
dpkg-deb -x "$D/$F" "$D/controllo"
strip -o "$D/atteso" "$ESE"
cmp -s "$D/atteso" "$D/controllo/usr/bin/travaso" || errore "Il programma dentro il .deb non e' quello compilato."
for f in usr/share/applications/travaso.desktop etc/profile.d/travaso.sh usr/share/icons/hicolor/256x256/apps/travaso.png; do
  [ -s "$D/controllo/$f" ] || errore "Nel .deb manca $f"
done
DOC="$D/controllo/usr/share/doc/travaso"
for f in LICENSE THIRD_PARTY_NOTICES.md; do
  cmp -s "$f" "$DOC/$f" || errore "Nel .deb manca $f o il suo contenuto non coincide."
done
diff -r licenses "$DOC/licenses" >/dev/null || errore "Nel .deb le licenze dei componenti non coincidono."
mv -f "$D/$F" "$F"      # il .deb di prima si sostituisce solo adesso, a controlli passati
chmod 644 "$F"
echo "✅ Creato: $PWD/$F ($(du -h "$F" | cut -f1))"
echo "   sha256 $(sha256sum "$F" | cut -d' ' -f1)"
