#!/bin/bash
# Compila Travaso e crea il pacchetto .deb nella cartella del progetto.
# Di solito lo chiama 0_build_lin.sh. SENZA_BUILD=1 non ricompila; USCITA=cartella del .deb.
set -e -o pipefail
cd "$(dirname "$0")/.."
VERSIONE=${1:?Usa 0_build_lin.sh, che passa la versione}
[ "${SENZA_BUILD:-0}" = 1 ] || lazbuild -B travaso_lin.lpi | grep -E 'Error|Fatal|lines compiled'
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
R="$D/debian/travaso"
install -Dm755 bin/linux/travaso "$R/usr/bin/travaso"; strip "$R/usr/bin/travaso"
install -Dm644 pacchetto/travaso.desktop -t "$R/usr/share/applications"
install -Dm644 pacchetto/travaso.sh -t "$R/etc/profile.d"
for n in 256 128 64 48 32; do
  mkdir -p "$R/usr/share/icons/hicolor/${n}x$n/apps"
  python3 -c "import sys;from PIL import Image;Image.open('travaso.png').convert('RGBA').resize(($n,$n),Image.LANCZOS).save(sys.argv[1])" \
    "$R/usr/share/icons/hicolor/${n}x$n/apps/travaso.png"
done
printf "/etc/profile.d/travaso.sh\n" > "$D/conffiles"
DOC="$R/usr/share/doc/travaso"
install -Dm644 -t "$DOC" LICENSE THIRD_PARTY_NOTICES.md
install -Dm644 -t "$DOC/licenses" licenses/*.txt
cat > "$DOC/copyright" <<'COPYRIGHT'
Travaso
Copyright 2026 Mirco Zuppiroli
License: GPL-3.0-only
See LICENSE for the complete licence and THIRD_PARTY_NOTICES.md for third-party notices.
COPYRIGHT
printf 'Source: travaso\n\nPackage: travaso\nArchitecture: amd64\n' > "$D/debian/control"
LIB=$(cd "$D" && dpkg-shlibdeps -O --ignore-missing-info debian/travaso/usr/bin/travaso 2>/dev/null | sed 's/^shlibs:Depends=//')
# Quello che serve al Wine scaricato da Travaso (vedi WineNostri in usistema.pas):
# le stesse librerie chieste dai pacchetti di WineHQ, solo a 64 bit.
WINE="libasound2t64 | libasound2, libasound2-plugins, libcups2t64 | libcups2, libdbus-1-3, libegl1, libfontconfig1, libfreetype6, libgl1, \
libglu1-mesa, libgnutls30t64 | libgnutls30, libgphoto2-6t64 | libgphoto2-6, libgphoto2-port12t64 | libgphoto2-port12, \
libgssapi-krb5-2, libgstreamer1.0-0, libgstreamer-plugins-base1.0-0, libkrb5-3, libodbc2 | libodbc1, libpcap0.8t64 | libpcap0.8, \
libpcsclite1, libpulse0, libsane1, libsdl2-2.0-0, libudev1, libunwind8, libusb-1.0-0, libv4l-0t64 | libv4l-0, libvulkan1, \
libwayland-client0, libwayland-egl1, libxcomposite1, libxcursor1, libxfixes3, libxi6, libxinerama1, libxkbcommon0, \
libxkbregistry0, libxrandr2, libxrender1, libxxf86vm1, ocl-icd-libopencl1 | libopencl1"
WINE=$(echo "$WINE" | tr -s ' ')
mkdir "$R/DEBIAN"; cp "$D/conffiles" "$R/DEBIAN/"; install -m755 pacchetto/postinst pacchetto/prerm "$R/DEBIAN/"
cat > "$R/DEBIAN/control" <<C
Package: travaso
Version: $VERSIONE
Architecture: amd64
Maintainer: NC-DEMI
Section: utils
Priority: optional
Installed-Size: $(du -sk "$R/usr" | cut -f1)
Depends: $LIB, $WINE, cifs-utils, smbclient, libayatana-appindicator3-1, libnotify-bin, cabextract, p7zip-full, unzip, squashfs-tools, python3, xz-utils, curl, libsqlite3-0, xdg-utils, desktop-file-utils, libglib2.0-bin, pkexec
Recommends: libavcodec60 | libavcodec-extra60, libavformat60, libnotify-bin, fonts-liberation, gstreamer1.0-plugins-good
Suggests: flatpak, wine
Description: Windows programs and AppImages, made simple
 Drag a program onto the Travaso window: it sets it up, tries it and adds it
 to the menu, ready to use.
 .
 Trascina un programma sulla finestra di Travaso: lui lo prepara, lo prova e
 lo mette nel menu, pronto da usare.
C
find "$R" -type d -exec chmod 755 {} +
F="${USCITA:-.}/travaso_${VERSIONE}_amd64.deb"
fakeroot dpkg-deb -Zxz --build "$R" "$F"
