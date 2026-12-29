# I programmi preparati da Travaso si avviano scrivendo il loro nome.
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) PATH="$PATH:$HOME/.local/bin" ;;
esac
