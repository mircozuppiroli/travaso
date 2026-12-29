# Compilare Travaso

I progetti usano Lazarus e Free Pascal. La build Linux di riferimento usa Linux Mint 22 x86-64, Lazarus 5.0RC1 e Free Pascal 3.2.2. La versione in `usistema.pas` deve corrispondere a quella dei due file `.lpi`.

## Linux x86-64

Servono Lazarus con LCL GTK3 e Free Pascal, un compilatore C, gli strumenti Debian di pacchettizzazione e Python 3 con Pillow. Su Mint e Ubuntu, oltre a Lazarus e FPC, i pacchetti di build includono `build-essential`, `binutils`, `dpkg-dev`, `fakeroot`, `file`, `libgtk-3-dev` e `python3-pil`.

Dalla radice del progetto:

```bash
bash 0_build_lin.sh
```

Lo script genera `rete/condivisi.so` da `rete/condivisi.c`, compila l'app e verifica il pacchetto `travaso_<versione>_amd64.deb`. Impostare `LAZBUILD` o `CC` per scegliere un percorso di compilatore diverso. Con `SENZA_BUILD=1` lo script usa l'eseguibile Linux già compilato.

## macOS

Sul Mac servono Lazarus con LCL Cocoa, Free Pascal e gli strumenti da riga di comando di Apple. Installare `dylibbundler` se lo script segnala dipendenze esterne da includere.

```bash
bash 0_build_mac_da_mac.sh
```

Lo script crea e verifica il pacchetto `travaso_<versione>_mac.dmg`. Se Lazarus è installato in una posizione diversa da quelle cercate dallo script, impostare `LAZBUILD` con il percorso di `lazbuild`.

## Ricette

Modificare i file in `ricette/`. Dopo aver compilato Travaso, usare `bash 0_ricette.sh` per validare i file e generare il catalogo. Il validatore usa il binario del progetto e su Linux richiede un display GTK. Gli elenchi letti dall'app sono `catalogo/ricette.txt` (ricette confermate) e `catalogo/da-provare.txt` (le altre). `ricette/OPZIONI.txt` contiene l'interruttore della ricerca sul web, spenta per impostazione predefinita. Vedi `ricette/LEGGIMI.txt`.
