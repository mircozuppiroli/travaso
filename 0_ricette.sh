#!/bin/bash
# 0_ricette.sh - Mette insieme le ricette dei programmi (cartella "ricette",
# un file per ricetta) in due elenchi, pubblicati su GitHub e sul server:
#   catalogo/ricette.txt      solo le confermate. I Travaso fino alla 0.9.0.2
#                             leggono solo questo, e non guardano lo stato.
#   catalogo/da-provare.txt   tutte le altre, dalla 0.9.0.3 in poi.
# Le controlla con Travaso stesso: se una non va, gli elenchi di prima restano.
set -e -o pipefail
cd "$(dirname "$0")"
errore() { echo "❌ $1"; exit 1; }
T=bin/linux/travaso
[ "$(uname)" = Darwin ] && T=$(ls bin/mac/travaso 2>/dev/null || true)
[ -n "$T" ] && [ -x "$T" ] || errore "Manca Travaso compilato: prima lancia lo script 0_build."
D=$(mktemp -d); trap 'rm -rf "${D:?}"' EXIT
F="$D/ricette.txt"; P="$D/da-provare.txt"
printf '[travaso-ricette]\nformato=1\n' | tee "$F" > "$P"
# Le opzioni sono pubblicate solo nell'elenco delle confermate.
for opzione in ricerca-web invio-esiti; do
  valore=$(tr -d '\r' < ricette/OPZIONI.txt | sed -n "s/^$opzione=//p")
  case "$valore" in
    si|no) printf '%s=%s\n' "$opzione" "$valore" >> "$F";;
    *) errore "ricette/OPZIONI.txt: ci vuole $opzione=si oppure $opzione=no.";;
  esac
done
n=0; m=0
bom=$(printf '\357\273\277')
cr=$(printf '\r')
for f in ricette/*.txt; do
  case "$(basename "$f")" in LEGGIMI.txt|OPZIONI.txt) continue;; esac
  # Via l'eventuale segno invisibile d'inizio e gli a capo di Windows.
  LC_ALL=C sed -e "1s/^${bom}//" -e "s/${cr}\$//" "$f" > "$D/una"
  [ "$(grep -c '^\[' "$D/una")" = 1 ] || errore "$f: ci vuole una sola riga [Programma.exe]."
  stato=$(sed -n 's/^stato=//p' "$D/una")
  case "$stato" in
    confermata) dove="$F"; n=$((n+1));;
    funziona-per-alcuni|da-provare|non-funziona-piu) dove="$P"; m=$((m+1));;
    *) errore "$f: ci vuole una riga stato=confermata, funziona-per-alcuni, da-provare o non-funziona-piu.";;
  esac
  { echo; cat "$D/una"; echo; } >> "$dove"
done
rm -f "$D/una"
[ $n -gt 0 ] || errore "Nessuna ricetta confermata nella cartella ricette."
for f in "$F" "$P"; do
  doppi=$(grep '^\[' "$f" | tr 'A-Z' 'a-z' | sort | uniq -d)
  [ -z "$doppi" ] || errore "Lo stesso programma c'è due volte: $doppi (per la seconda ricetta scrivi [Programma.exe#2])"
  grep '^[^;[]' "$f" | grep -vE '^(formato|ricerca-web|invio-esiti|sintomo|rimedio|subito|mac|stato|conferme|fallite|schede|wine|fonte|data|avviso\.(it|en)|consiglio\.(it|en))=' &&
    errore "Queste righe non sono giuste (ogni testo sta su una riga sola)."
  [ "$(wc -c < "$f")" -le 262144 ] || errore "$(basename "$f") è troppo grande: Travaso legge fino a 256 KB."
done
"$T" --ricette "$F" "$P" || errore "Travaso non prende queste ricette: correggile e riprova."
mkdir -p catalogo
chmod 644 "$F" "$P"
mv "$F" catalogo/ricette.txt
mv "$P" catalogo/da-provare.txt
echo "✅ $n ricette in catalogo/ricette.txt, $m in catalogo/da-provare.txt"
