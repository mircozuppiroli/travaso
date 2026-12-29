#!/bin/bash
# 0_ricette.sh - Mette insieme le ricette dei programmi (cartella "ricette",
# un file per programma) in catalogo/ricette.txt, pubblicato su GitHub.
# Le controlla con Travaso stesso: se una non va, l'elenco di prima resta com'e'.
set -e -o pipefail
cd "$(dirname "$0")"
errore() { echo "❌ $1"; exit 1; }
T=bin/linux/travaso
[ "$(uname)" = Darwin ] && T=$(ls bin/mac/travaso 2>/dev/null || true)
[ -n "$T" ] && [ -x "$T" ] || errore "Manca Travaso compilato: prima lancia lo script 0_build."
D=$(mktemp -d); trap 'rm -rf "${D:?}"' EXIT
F="$D/ricette.txt"
printf '[travaso-ricette]\nformato=1\n' > "$F"
n=0
bom=$(printf '\357\273\277')
cr=$(printf '\r')
for f in ricette/*.txt; do
  [ "$(basename "$f")" = LEGGIMI.txt ] && continue
  [ "$(grep -c '^\[' "$f")" = 1 ] || errore "$f: ci vuole una sola riga [Programma.exe]."
  # Via l'eventuale segno invisibile d'inizio e gli a capo di Windows.
  { echo; LC_ALL=C sed -e "1s/^${bom}//" -e "s/${cr}\$//" "$f"; echo; } >> "$F"
  n=$((n+1))
done
[ $n -gt 0 ] || errore "Nessuna ricetta nella cartella ricette."
doppi=$(grep '^\[' "$F" | tr 'A-Z' 'a-z' | sort | uniq -d)
[ -z "$doppi" ] || errore "Lo stesso programma c'è due volte: $doppi"
grep '^[^;[]' "$F" | grep -vE '^(formato|sintomo|rimedio|subito|mac|avviso\.(it|en)|consiglio\.(it|en))=' &&
  errore "Queste righe non sono giuste (ogni testo sta su una riga sola)."
"$T" --ricette "$F" || errore "Travaso non prende queste ricette: correggile e riprova."
mkdir -p catalogo
chmod 644 "$F"
mv "$F" catalogo/ricette.txt
echo "✅ $n ricette in catalogo/ricette.txt"
