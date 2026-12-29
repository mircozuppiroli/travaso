#!/bin/bash
# Toglie la quarantena di macOS da Travaso, che non e' firmato con un certificato Apple.
APP="/Applications/Travaso.app"
if [ ! -d "$APP" ]; then
  echo "Prima trascina Travaso nella cartella Applicazioni, poi riapri questo file."
  echo "First drag Travaso into the Applications folder, then open this file again."
  exit 1
fi
xattr -dr com.apple.quarantine "$APP" && echo "Fatto: ora puoi aprire Travaso. / Done: you can open Travaso now." && open "$APP"
