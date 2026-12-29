unit ulinux;
{ Esiste la versione Linux di questo programma Windows? Lo dicono i cataloghi
  che il sistema tiene gia' sul disco, Flathub e poi quello della
  distribuzione: non si contatta nessuno. Se combacia solo il nome lo decide
  l'utente (Dubbio). }

{$mode objfpc}{$H+}

interface

type
  TModo = (mNessuno, mFlatpak, mWeb, mPacchetto,
    mPresente,             // gia' installato, fuori dai cataloghi
    mUfficiale);           // solo sul sito di chi lo fa
  TVersione = record
    Modo: TModo;
    Id, Nome, Url: string; // Id: del Flatpak o del pacchetto
    Voce: string;          // mPacchetto: nome del file .desktop
    Autore, Descr: string;
    Dubbio: Boolean;       // combacia il nome, non l'autore: va chiesto
    Icona: string;         // png, o ''
    Autori: Boolean;       // pubblicata dagli autori stessi
    Presente: string;      // file .desktop se e' gia' installata, o ''
    Frase: string;         // per l'utente
  end;
  TVersioni = array of TVersione;

{ Il nome ridotto all'osso, per i confronti. }
function Prodotto(const S: string): string;
function CercaVersione(const ANome, AAzienda, AFile: string): TVersione;
{ Con un pezzo del nome o parole come "foto": guarda anche le descrizioni, in
  italiano dove ci sono. I piu' adatti per primi. }
function CercaPerParole(const S: string; AMax: Integer = 5): TVersioni;
{ Le opzioni di flatpak: catalogo di sistema se c'e', se no dell'utente. }
function Ambito: string;
{ Un programma che apre un sito in una finestra sua, o ''. }
function BrowserApp: string;
{ Il file .desktop del sistema con quel nome, o ''. }
function VoceSistema(const ANome: string): string;
{ Toglie un pacchetto messo da Travaso. Vero se alla fine non c'e' piu'. }
function TogliPacchetto(const AId: string): Boolean;

implementation

uses ulingua, Classes, SysUtils, Math, StrUtils, LazUTF8, zstream, Process, usistema;

type
  TNoto = record Nome, Id: string; end;
  TSito = record Nome, Titolo, Url, Frase: string; end;

const
  { Nomi che su Linux cambiano. Gli Id si cercano comunque nel catalogo. }
  Noti: array[0..20] of TNoto = (
    (Nome: 'mozillafirefox'; Id: 'org.mozilla.firefox'),
    (Nome: 'firefox'; Id: 'org.mozilla.firefox'),
    (Nome: 'mozillathunderbird'; Id: 'org.mozilla.thunderbird'),
    (Nome: 'thunderbird'; Id: 'org.mozilla.thunderbird'),
    (Nome: 'microsoftvisualstudiocode'; Id: 'com.visualstudio.code'),
    (Nome: 'bitwarden'; Id: 'com.bitwarden.desktop'),
    (Nome: 'vlcmediaplayer'; Id: 'org.videolan.VLC'),
    (Nome: 'telegramdesktop'; Id: 'org.telegram.desktop'),
    (Nome: 'googlechrome'; Id: 'com.google.Chrome'),
    (Nome: 'microsoftedge'; Id: 'com.microsoft.Edge'),
    (Nome: 'zoom'; Id: 'us.zoom.Zoom'),
    (Nome: 'zoomworkplace'; Id: 'us.zoom.Zoom'),
    (Nome: 'zoommeetings'; Id: 'us.zoom.Zoom'),
    (Nome: 'filezillaclient'; Id: 'org.filezillaproject.Filezilla'),
    (Nome: 'steamclient'; Id: 'com.valvesoftware.Steam'),
    (Nome: 'steam'; Id: 'com.valvesoftware.Steam'),
    (Nome: 'gimp'; Id: 'org.gimp.GIMP'),
    (Nome: 'audacity'; Id: 'org.audacityteam.Audacity'),
    (Nome: 'signaldesktop'; Id: 'org.signal.Signal'),
    (Nome: 'anydesk'; Id: 'com.anydesk.Anydesk'),
    (Nome: 'spotify'; Id: 'com.spotify.Client'));

  Siti: array[0..1] of TSito = (
    (Nome: 'whatsapp'; Titolo: 'WhatsApp'; Url: 'https://web.whatsapp.com/';
     Frase: 'Su Linux WhatsApp si usa online: te lo metto nel menu, con la sua finestra.'),
    (Nome: 'capcut'; Titolo: 'CapCut'; Url: 'https://www.capcut.com/editor';
     Frase: 'CapCut per Windows dà problemi su Linux: ti metto nel menu la versione online.'));

  { La versione Linux esiste, ma ne' Flathub ne' la distribuzione la offrono.
    I cataloghi si guardano prima: se un giorno ci arrivano, vincono loro. }
  Ufficiali: array[0..6] of TSito = (
    (Nome: 'ocenaudio'; Titolo: 'ocenaudio'; Url: 'https://www.ocenaudio.com/en/download'; Frase: ''),
    (Nome: 'davinciresolve'; Titolo: 'DaVinci Resolve'; Url: 'https://www.blackmagicdesign.com/products/davinciresolve'; Frase: ''),
    (Nome: 'teamviewer'; Titolo: 'TeamViewer'; Url: 'https://www.teamviewer.com/en/download/linux/'; Frase: ''),
    (Nome: 'freeoffice'; Titolo: 'FreeOffice'; Url: 'https://www.freeoffice.com/en/download'; Frase: ''),
    (Nome: 'insync'; Titolo: 'Insync'; Url: 'https://www.insynchq.com/downloads/linux'; Frase: ''),
    (Nome: 'beyondcompare'; Titolo: 'Beyond Compare'; Url: 'https://www.scootersoftware.com/download'; Frase: ''),
    (Nome: 'lightworks'; Titolo: 'Lightworks'; Url: 'https://lwks.com/'; Frase: ''));

{ "OBS Studio 33.0 Setup (64-bit)" -> "obsstudio" }
function Liscio(const S: string; const AVia: array of string): string;
var w, v, t: string; c: Char; via, lettera: Boolean;
begin
  Result := '';
  t := '';
  for c in LowerCase(S) do
    if c in ['a'..'z', '0'..'9', '.', '+', '#', #128..#255] then t := t + c else t := t + ' ';
  for w in SplitString(t, ' ') do
  begin
    if w = '' then Continue;
    via := False;
    for v in AVia do if w = v then via := True;
    lettera := False;
    for c in w do if not (c in ['0'..'9', '.', 'v']) then lettera := True;
    if (not lettera) and (Pos('.', w) > 0) then via := True;     // un numero di versione
    if not via then Result := Result + StringReplace(w, '.', '', [rfReplaceAll]);
  end;
end;

function Prodotto(const S: string): string;
begin
  Result := Liscio(S, ['setup', 'installer', 'install', 'for', 'windows', 'x64', 'x86', '64', '32',
    'bit', '64bit', '32bit', 'version', 'win64', 'win32']);
end;

function Azienda(const S: string): string;
begin
  Result := Liscio(S, ['inc', 'inc.', 'llc', 'llc.', 'ltd', 'ltd.', 'gmbh', 'corporation', 'corp', 'corp.',
    'co', 'co.', 'foundation', 'team', 'project', 'the', 'developers', 'community', 'authors', 'srl', 's.r.l.',
    'ag', 'fz', 'pte', 'limited', 'et', 'al', 'al.', 'and', 'contributors', 'software', 'group']);
end;

function BaseSistema: string;
begin
  Result := GetEnvironmentVariable('FLATPAK_SYSTEM_DIR');
  if Result = '' then Result := '/var/lib/flatpak';
end;

function BaseUtente: string;
begin
  Result := GetEnvironmentVariable('FLATPAK_USER_DIR');
  if Result = '' then Result := Dati + 'flatpak';
end;

function Catalogo(const ABase: string): string;
begin
  Result := ABase + '/appstream/flathub/' + {$IFDEF CPUX86_64}'x86_64'{$ELSE}'aarch64'{$ENDIF} + '/active/';
end;

function Ambito: string;
begin
  if DirectoryExists(BaseSistema + '/repo') and
    (Pos('[remote "flathub"]', LeggiTutto(BaseSistema + '/repo/config')) > 0) then Result := '--system'
  else Result := '--user';
end;

function BrowserApp: string;
var n: string;
begin
  { Non un elenco tra quadre: FPC 3.2 taglia ogni voce alla lunghezza della prima. }
  for n in SplitString('google-chrome|google-chrome-stable|chromium|chromium-browser|brave-browser|microsoft-edge|vivaldi', '|') do
  begin
    Result := Trova(n);
    if Result <> '' then Exit;
  end;
end;

function Testo(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(StringReplace(StringReplace(S,
    '&lt;', '<', [rfReplaceAll]), '&gt;', '>', [rfReplaceAll]), '&quot;', '"', [rfReplaceAll]),
    '&apos;', '''', [rfReplaceAll]), '&amp;', '&', [rfReplaceAll]);
end;

{ Il primo <tag>valore</tag> senza lingua. }
function Valore(const B, ATag: string): string;
var i, k: Integer;
begin
  Result := '';
  i := Pos('<' + ATag + '>', B);
  if i = 0 then Exit;
  i := i + Length(ATag) + 2;
  k := PosEx('</', B, i);
  if k > 0 then Result := Testo(Trim(Copy(B, i, k - i)));
end;

function LeggiGz(const F: string): RawByteString;
var g: TGZFileStream; m: TStringStream; b: array[0..65535] of Byte; n: Integer;
begin
  Result := '';
  if not FileExists(F) then Exit;
  try
    g := TGZFileStream.Create(F, gzopenread);
    m := TStringStream.Create('');
    try
      repeat
        n := g.Read(b, SizeOf(b));
        if n > 0 then m.WriteBuffer(b, n);
      until n <= 0;
      Result := m.DataString;
    finally
      m.Free; g.Free;
    end;
  except
    on Exception do Result := '';
  end;
end;

function LeggiCatalogo(const D: string): RawByteString;
begin
  if FileExists(D + 'appstream.xml') then Result := LeggiTutto(D + 'appstream.xml')
  else Result := LeggiGz(D + 'appstream.xml.gz');
end;

function VoceSistema(const ANome: string): string;
var d, base: string;
begin
  base := GetEnvironmentVariable('XDG_DATA_DIRS');
  if base = '' then base := '/usr/local/share:/usr/share';
  for d in SplitString(base, ':') do
  begin
    Result := IncludeTrailingPathDelimiter(d) + 'applications/' + ANome;
    if (d <> '') and FileExists(Result) then Exit;
  end;
  Result := '';
end;

function GiaPresente(const AId, ANome: string; ASoloId: Boolean): string;
var d, f: string; r: TSearchRec; base: string;

  function NomeDi(const F: string): string;
  var s: string;
  begin
    Result := '';
    for s in SplitString(LeggiTutto(F), #10) do
      if StartsStr('Name=', s) then Exit(Trim(Copy(s, 6, 200)));
  end;

begin
  Result := '';
  for f in SplitString(BaseSistema + '|' + BaseUtente, '|') do
    if FileExists(f + '/exports/share/applications/' + AId + '.desktop') then
      Exit(f + '/exports/share/applications/' + AId + '.desktop');
  { Nel dubbio il nome non basta: potrebbe essere un terzo programma. }
  if ASoloId then Exit(VoceSistema(AId + '.desktop'));
  { Installato dal sistema, non da Flathub. Le nostre voci non contano. }
  base := GetEnvironmentVariable('XDG_DATA_DIRS');
  if base = '' then base := '/usr/local/share:/usr/share';
  for d in SplitString(base, ':') do
  begin
    if (d = '') or (Pos('flatpak', d) > 0) then Continue;
    if FindFirst(IncludeTrailingPathDelimiter(d) + 'applications/*.desktop', faAnyFile, r) = 0 then
    repeat
      f := IncludeTrailingPathDelimiter(d) + 'applications/' + r.Name;
      if (Prodotto(NomeDi(f)) = Prodotto(ANome)) then
      begin
        FindClose(r);
        Exit(f);
      end;
    until FindNext(r) <> 0;
    FindClose(r);
  end;
end;

function TogliPacchetto(const AId: string): Boolean;
var t, s: string; n: Integer;

  function Installato: Boolean;
  begin
    Result := RunCommand('dpkg-query', ['-W', '-f=${db:Status-Abbrev}', AId], t) and StartsStr('ii', t);
  end;

begin
  if not Installato then Exit(True);
  { Se nel frattempo serve ad altri programmi resta installato: sparisce solo
    la scheda di Travaso. }
  n := 0;
  if RunCommand('apt-get', ['-s', 'remove', '--', AId], t) then
    for s in SplitString(t, #10) do if StartsStr('Remv ', s) then Inc(n);
  if n > 1 then Exit(True);
  RunCommand('pkexec', ['env', 'DEBIAN_FRONTEND=noninteractive', 'apt-get', 'remove', '-y', '--', AId], t);
  Result := not Installato;
end;

function StessiAutori(const az, dev, id: string): Boolean;
begin
  if Length(az) < 3 then Exit(False);
  Result := (dev = az) or ((Length(az) > 3) and (Length(dev) > 3) and
    ((Pos(az, dev) > 0) or (Pos(dev, az) > 0))) or
    ((Length(az) > 3) and (Pos(az, LowerCase(id)) > 0));
end;

procedure CercaFlathub(const nome, az: string; var ASicura, AForse: TVersione);
var t: RawByteString; i, k: Integer; b, id, noto, cat: string; n: TNoto; v: TVersione;
begin
  if Trova('flatpak') = '' then Exit;
  noto := '';
  for n in Noti do if n.Nome = nome then noto := n.Id;
  cat := Catalogo(BaseSistema);
  t := LeggiCatalogo(cat);
  if t = '' then
  begin
    cat := Catalogo(BaseUtente);
    t := LeggiCatalogo(cat);
  end;
  i := Pos('<component ', t);
  while i > 0 do
  begin
    k := PosEx('</component>', t, i);
    if k = 0 then Break;
    b := Copy(t, i, k - i);
    i := PosEx('<component ', t, k);
    if (Pos('type="desktop', Copy(b, 1, 60)) = 0) then Continue;
    id := Valore(b, 'id');
    if (id <> noto) and ((noto <> '') or (Prodotto(Valore(b, 'name')) <> nome)) then Continue;
    v := Default(TVersione);
    k := Pos('<developer', b);
    if k > 0 then v.Autore := Valore(Copy(b, k, 600), 'name');
    if v.Autore = '' then v.Autore := Valore(b, 'developer_name');
    v.Dubbio := (noto = '') and not StessiAutori(az, Azienda(v.Autore), id);
    if v.Dubbio and (AForse.Modo <> mNessuno) then Continue;
    if EndsStr('.desktop', id) and (Pos('type="flatpak"', b) > 0) then
    begin
      k := Pos('type="flatpak"', b);
      k := PosEx('app/', b, k);
      if k > 0 then id := Copy(b, k + 4, PosEx('/', b, k + 4) - k - 4);
    end;
    v.Modo := mFlatpak;
    v.Id := id;
    v.Nome := Valore(b, 'name');
    v.Descr := Valore(b, 'summary');
    v.Autori := Pos('flathub::verification::verified">true', b) > 0;
    if FileExists(cat + 'icons/128x128/' + id + '.png') then v.Icona := cat + 'icons/128x128/' + id + '.png'
    else if FileExists(cat + 'icons/64x64/' + id + '.png') then v.Icona := cat + 'icons/64x64/' + id + '.png';
    if v.Dubbio then AForse := v
    else begin ASicura := v; Exit; end;
  end;
end;

{ Una voce del catalogo della distribuzione: il testo sotto ATag. In un'altra
  lingua solo se c'e'. }
function ValoreC(const B, ATag: string; const ALingua: string = 'C'): string;
var i, k: Integer; r: string; dentro: Boolean;
begin
  Result := '';
  dentro := False;
  i := Pos(#10 + ATag + ':', B);
  if i = 0 then Exit;
  Inc(i);
  while i <= Length(B) do
  begin
    k := PosEx(#10, B, i);
    if k = 0 then k := Length(B) + 1;
    r := Copy(B, i, k - i);
    i := k + 1;
    if (r <> '') and (r[1] <> ' ') then
    begin
      if dentro then Exit;
      dentro := True;
      Result := Trim(Copy(r, Length(ATag) + 2, MaxInt));
      if (Result <> '') and (ALingua <> 'C') then Exit('');
      if Result <> '' then Break;
    end
    else if StartsStr(ALingua + ': ', TrimLeft(r)) then
    begin
      Result := Trim(Copy(TrimLeft(r), Length(ALingua) + 3, MaxInt));
      Break;
    end;
  end;
  if (Length(Result) > 1) and (Result[1] in ['''', '"']) and (Result[Length(Result)] = Result[1]) then
    Result := StringReplace(Copy(Result, 2, Length(Result) - 2), '''''', '''', [rfReplaceAll]);
end;

procedure CercaDistribuzione(const nome, az: string; var ASicura, AForse: TVersione);
var f: TStringList; r: TSearchRec; d: string; t: RawByteString; i, k: Integer; b: string; v: TVersione;
begin
  if (Trova('apt-get') = '') or (Trova('pkexec') = '') then Exit;
  d := GetEnvironmentVariable('TRAVASO_CATALOGO');
  if d = '' then d := '/var/lib/swcatalog/yaml';
  if not DirectoryExists(d) then d := '/var/lib/app-info/yaml';
  f := TStringList.Create;
  try
    if FindFirst(d + '/*.yml.gz', faAnyFile, r) = 0 then
      repeat f.Add(d + '/' + r.Name); until FindNext(r) <> 0;
    FindClose(r);
    f.Sort;
    for d in f do
    begin
      t := LeggiGz(d);
      i := Pos(#10'Type: desktop-app', t);
      while i > 0 do
      begin
        k := PosEx(#10'---', t, i);
        if k = 0 then k := Length(t) + 1;
        b := Copy(t, i, k - i);
        i := PosEx(#10'Type: desktop-app', t, k);
        v := Default(TVersione);
        v.Nome := ValoreC(b, 'Name');
        if Prodotto(v.Nome) <> nome then Continue;
        v.Modo := mPacchetto;
        v.Id := ValoreC(b, 'Package');
        if v.Id = '' then Continue;
        v.Voce := ValoreC(b, 'ID');
        if not EndsStr('.desktop', v.Voce) then v.Voce := v.Voce + '.desktop';
        v.Descr := ValoreC(b, 'Summary');
        v.Autore := ValoreC(b, 'Developer');
        if v.Autore = '' then v.Autore := ValoreC(b, 'DeveloperName');
        v.Dubbio := not StessiAutori(az, Azienda(v.Autore), v.Voce);
        if not v.Dubbio then begin ASicura := v; Exit; end;
        if AForse.Modo = mNessuno then AForse := v;
      end;
    end;
  finally
    f.Free;
  end;
end;

{ Minuscole e senza accenti, con uno spazio prima di ogni parola. }
function Parole(const S: string): string;
const Con: array[0..9] of string = ('à', 'á', 'è', 'é', 'ì', 'í', 'ò', 'ó', 'ù', 'ú');
  Senza: array[0..9] of string = ('a', 'a', 'e', 'e', 'i', 'i', 'o', 'o', 'u', 'u');
var i: Integer; c: Char; t: string;
begin
  t := UTF8LowerCase(S);
  for i := 0 to 9 do t := StringReplace(t, Con[i], Senza[i], [rfReplaceAll]);
  Result := ' ';
  for c in t do
    if c in ['a'..'z', '0'..'9', #128..#255] then Result := Result + c
    else if Result[Length(Result)] <> ' ' then Result := Result + ' ';
end;

{ Come Valore, ma nella lingua chiesta. }
function ValoreIn(const B, ATag, ALingua: string): string;
var i, k: Integer; t: string;
begin
  Result := '';
  t := '<' + ATag + ' xml:lang="' + ALingua + '">';
  i := Pos(t, B);
  if i = 0 then Exit;
  i := i + Length(t);
  k := PosEx('</' + ATag + '>', B, i);
  if k > 0 then Result := Testo(Trim(Copy(B, i, k - i)));
end;

type
  TArgomento = record Parole, Migliori: string; end;

const
  { Chi arriva da Windows cerca "foto" o "excel": questi sono i piu' usati, che
    dalle descrizioni non si capirebbe. Ultima parte dell'Id, dal migliore. }
  Argomenti: array[0..15] of TArgomento = (
    (Parole: 'foto fotografia fotografie immagini photoshop paint'; Migliori: 'gimp shotwell digikam darktable krita'),
    (Parole: 'fogli foglio excel word office documenti scrivere lettere powerpoint presentazioni calcolo';
     Migliori: 'libreoffice desktopeditors gnumeric abiword'),
    (Parole: 'musica canzoni mp3 itunes'; Migliori: 'rhythmbox strawberry vlc lollypop'),
    (Parole: 'audio registrare registratore suono'; Migliori: 'audacity tenacity ardour ocenaudio'),
    (Parole: 'video film dvd'; Migliori: 'vlc kdenlive shotcut handbrake ghb'),
    (Parole: 'montaggio montare'; Migliori: 'kdenlive shotcut openshot pitivi'),
    (Parole: 'disegno disegnare grafica illustrator'; Migliori: 'inkscape krita gimp'),
    (Parole: 'posta mail email outlook'; Migliori: 'thunderbird geary evolution'),
    (Parole: 'internet browser navigare'; Migliori: 'firefox chrome chromium brave'),
    (Parole: 'pdf acrobat'; Migliori: 'okular pdfarranger evince xournalpp'),
    (Parole: 'torrent scaricare'; Migliori: 'transmission qbittorrent'),
    (Parole: 'chat messaggi'; Migliori: 'telegramdesktop desktop signal'),
    (Parole: 'cad autocad'; Migliori: 'freecad librecad'),
    (Parole: 'contabilita soldi spese'; Migliori: 'gnucash homebank skrooge'),
    (Parole: 'libri ebook kindle'; Migliori: 'calibre foliate'),
    (Parole: 'schermo streaming diretta'; Migliori: 'studio obsstudio simplescreenrecorder'));

{ Quanto un programma e' fra i migliori per quell'argomento. }
function Migliore(const ACercate: TStringArray; const AId: string): Integer;
var a: TArgomento; w, id: string; i: Integer;
begin
  Result := 0;
  id := LowerCase(AId);
  if Pos('.', id) > 0 then id := Copy(id, LastDelimiter('.', id) + 1, MaxInt);
  id := StringReplace(StringReplace(id, '-', '', [rfReplaceAll]), '_', '', [rfReplaceAll]);
  { Nomi troppo comuni valgono solo per il loro autore. }
  if (id = 'desktop') and (Pos('telegram', LowerCase(AId)) = 0) then Exit;
  if (id = 'studio') and (Pos('obsproject', LowerCase(AId)) = 0) then Exit;
  for a in Argomenti do
    for w in ACercate do
      if (Length(w) > 2) and (Pos(' ' + w + ' ', ' ' + a.Parole + ' ') > 0) then
        for i := 1 to WordCount(a.Migliori, [' ']) do
          if ExtractWord(i, a.Migliori, [' ']) = id then Exit(200 * 100 - i * 100);
end;

{ Quanto c'entra: 0 = niente. Tutte le parole cercate devono esserci. }
function Punti(const ACercate: TStringArray; const AId, ANome, ABreve, ABreveIt, AChiavi, ALunga: string): Integer;
var w, n, b, bi, c, l: string; p: Integer;
begin
  Result := Migliore(ACercate, AId);
  if Result > 0 then Exit;
  { Il nome vero di certi programmi sta solo nell'Id: GIMP, VLC. }
  n := Parole(ANome + ' ' + Copy(AId, LastDelimiter('.', AId) + 1, MaxInt)); b := Parole(ABreve); bi := Parole(ABreveIt); c := Parole(AChiavi); l := Parole(ALunga);
  for w in ACercate do
  begin
    if w = '' then Continue;
    if Pos(' ' + w + ' ', n + ' ') > 0 then p := 100
    else if Pos(' ' + w, n) > 0 then p := 80
    else if (Length(w) > 2) and (Pos(w, n) > 0) then p := 60
    else if Pos(' ' + w + ' ', bi + ' ') > 0 then p := 50
    else if (Length(w) > 2) and (Pos(' ' + w, bi) > 0) then p := 40
    else if Pos(' ' + w + ' ', b + ' ') > 0 then p := 35
    else if Pos(' ' + w + ' ', c + ' ') > 0 then p := 30
    else if (Length(w) > 3) and (Pos(' ' + w, b + c) > 0) then p := 20
    else if (Length(w) > 3) and (Pos(' ' + w, l) > 0) then p := 5
    else Exit(0);
    Result := Result + p;
  end;
  { A parita' vince il nome piu' corto: "GIMP" prima di "GIMP Help". }
  if Result > 0 then Result := Result * 100 - Min(Length(ANome), Length(AId) - LastDelimiter('.', AId));
end;

type
  TVoto = record V: TVersione; P: Integer; end;
  TVoti = array of TVoto;

procedure Metti(var L: TVoti; const V: TVersione; P, AMax: Integer);
var i: Integer; x: TVoto;
begin
  if P <= 0 then Exit;
  for i := 0 to High(L) do                       // lo stesso in due cataloghi
    if Prodotto(L[i].V.Nome) = Prodotto(V.Nome) then Exit;
  if (Length(L) >= AMax) and (L[High(L)].P >= P) then Exit;
  if Length(L) < AMax then SetLength(L, Length(L) + 1);
  x.V := V; x.P := P;
  i := High(L);
  while (i > 0) and (L[i - 1].P < P) do begin L[i] := L[i - 1]; Dec(i); end;
  L[i] := x;
end;

function CercaPerParole(const S: string; AMax: Integer): TVersioni;
var l: TVoti; w: TStringArray; t: RawByteString; i, k, p: Integer; b, id, cat, breve, it, d: string;
  v: TVersione; f: TStringList; r: TSearchRec;
begin
  Result := nil; l := nil;
  w := SplitString(Trim(Parole(S)), ' ');
  if (Length(w) = 0) or (Length(Trim(S)) < 2) then Exit;
  if Trova('flatpak') <> '' then
  begin
    cat := Catalogo(BaseSistema);
    t := LeggiCatalogo(cat);
    if t = '' then begin cat := Catalogo(BaseUtente); t := LeggiCatalogo(cat); end;
    i := Pos('<component ', t);
    while i > 0 do
    begin
      k := PosEx('</component>', t, i);
      if k = 0 then Break;
      b := Copy(t, i, k - i);
      i := PosEx('<component ', t, k);
      if Pos('type="desktop', Copy(b, 1, 60)) = 0 then Continue;
      v := Default(TVersione);
      v.Nome := Valore(b, 'name');
      breve := Valore(b, 'summary');
      it := ValoreIn(b, 'summary', 'it');
      k := Pos('<keywords', b);
      d := '';
      if k > 0 then d := StringReplace(StringReplace(Copy(b, k, PosEx('</keywords>', b, k) - k),
        '<keyword>', ' ', [rfReplaceAll]), '</keyword>', ' ', [rfReplaceAll]);
      p := Punti(w, ChangeFileExt(Valore(b, 'id') + IfThen(EndsStr('.desktop', Valore(b, 'id')), '', '.x'), ''), v.Nome, breve, it + ' ' + ValoreIn(b, 'name', 'it'), d,
        ValoreIn(b, 'description', 'it') + ' ' + Valore(b, 'p'));
      if p = 0 then Continue;
      v.Autori := Pos('flathub::verification::verified">true', b) > 0;
      if v.Autori then Inc(p, 15);
      if Prodotto(v.Nome) = Prodotto(S) then Inc(p, 100000);
      id := Valore(b, 'id');
      if EndsStr('.desktop', id) and (Pos('type="flatpak"', b) > 0) then
      begin
        k := PosEx('app/', b, Pos('type="flatpak"', b));
        if k > 0 then id := Copy(b, k + 4, PosEx('/', b, k + 4) - k - 4);
      end;
      v.Modo := mFlatpak;
      v.Id := id;
      k := Pos('<developer', b);
      if k > 0 then v.Autore := Valore(Copy(b, k, 600), 'name');
      if v.Autore = '' then v.Autore := Valore(b, 'developer_name');
      if (it <> '') and not Inglese then v.Descr := it else v.Descr := breve;
      if FileExists(cat + 'icons/128x128/' + id + '.png') then v.Icona := cat + 'icons/128x128/' + id + '.png'
      else if FileExists(cat + 'icons/64x64/' + id + '.png') then v.Icona := cat + 'icons/64x64/' + id + '.png';
      Metti(l, v, p, AMax);
    end;
  end;
  if (Trova('apt-get') <> '') and (Trova('pkexec') <> '') then
  begin
    d := GetEnvironmentVariable('TRAVASO_CATALOGO');
    if d = '' then d := '/var/lib/swcatalog/yaml';
    if not DirectoryExists(d) then d := '/var/lib/app-info/yaml';
    f := TStringList.Create;
    try
      if FindFirst(d + '/*.yml.gz', faAnyFile, r) = 0 then
        repeat f.Add(d + '/' + r.Name); until FindNext(r) <> 0;
      FindClose(r);
      f.Sort;
      for d in f do
      begin
        t := LeggiGz(d);
        i := Pos(#10'Type: desktop-app', t);
        while i > 0 do
        begin
          k := PosEx(#10'---', t, i);
          if k = 0 then k := Length(t) + 1;
          b := Copy(t, i, k - i);
          i := PosEx(#10'Type: desktop-app', t, k);
          v := Default(TVersione);
          v.Nome := ValoreC(b, 'Name');
          breve := ValoreC(b, 'Summary');
          it := ValoreC(b, 'Summary', 'it');
          { Un punto in meno: se c'e' anche su Flathub, di solito e' piu' nuovo la'. }
          v.Id := ValoreC(b, 'Package');
          p := Punti(w, v.Id, v.Nome, breve, it, '', '') - 1;
          if p <= 0 then Continue;
          if Prodotto(v.Nome) = Prodotto(S) then Inc(p, 100000);
          v.Modo := mPacchetto;
          if v.Id = '' then Continue;
          v.Voce := ValoreC(b, 'ID');
          if not EndsStr('.desktop', v.Voce) then v.Voce := v.Voce + '.desktop';
          v.Autore := ValoreC(b, 'Developer');
          if v.Autore = '' then v.Autore := ValoreC(b, 'DeveloperName');
          if (it <> '') and not Inglese then v.Descr := it else v.Descr := breve;
          Metti(l, v, p, AMax);
        end;
      end;
    finally
      f.Free;
    end;
  end;
  SetLength(Result, Length(l));
  for i := 0 to High(l) do
  begin
    Result[i] := l[i].V;
    if Result[i].Modo = mPacchetto then Result[i].Presente := VoceSistema(Result[i].Voce)
    else Result[i].Presente := GiaPresente(Result[i].Id, Result[i].Nome, True);
    Result[i].Dubbio := True;            // l'utente sceglie leggendo la descrizione
  end;
end;

function CercaVersione(const ANome, AAzienda, AFile: string): TVersione;
var nome, az, g: string; s: TSito; forse: TVersione;
begin
  Result := Default(TVersione);
  forse := Default(TVersione);
  nome := Prodotto(ANome);
  az := Azienda(AAzienda);
  if nome = '' then Exit;
  for s in Siti do
    if StartsStr(s.Nome, nome) or StartsText(s.Nome, ExtractFileName(AFile)) then
    begin
      Result.Modo := mWeb;
      Result.Id := s.Nome;
      Result.Nome := s.Titolo;
      Result.Url := s.Url;
      Result.Frase := Tr(s.Frase);
      Exit;
    end;

  CercaFlathub(nome, az, Result, forse);
  if Result.Modo = mNessuno then CercaDistribuzione(nome, az, Result, forse);
  if Result.Modo = mNessuno then
  begin
    { Solo il nome uguale. Con due lettere non vuol dire niente, e di questi
      autori si sa che per Linux non pubblicano con un altro nome. }
    if Length(nome) < 3 then Exit;
    for g in SplitString('microsoft|adobe|apple|autodesk', '|') do if Pos(g, az) = 1 then Exit;
    Result := forse;
    {$IFNDEF DARWIN}
    if Result.Modo = mNessuno then
    begin
      for s in Ufficiali do
        if StartsStr(s.Nome, nome) then
        begin
          Result.Modo := mUfficiale;
          Result.Id := s.Nome;
          Result.Nome := s.Titolo;
          Result.Url := s.Url;
        end;
      { Il .deb preso dal sito, o un programma messo a mano. }
      g := GiaPresente('', IfThen(Result.Nome <> '', Result.Nome, ANome), False);
      if g <> '' then
      begin
        if Result.Modo = mNessuno then
        begin
          Result.Nome := ANome;
          Result.Id := ChangeFileExt(ExtractFileName(g), '');
          Result.Dubbio := True;
        end;
        Result.Modo := mPresente;
        Result.Presente := g;
      end;
    end;
    {$ENDIF}
    if Result.Modo = mNessuno then Exit;
  end;
  if Result.Modo = mPacchetto then Result.Presente := VoceSistema(Result.Voce)
  else if not (Result.Modo in [mPresente, mUfficiale]) then Result.Presente := GiaPresente(Result.Id, Result.Nome, Result.Dubbio);

  if Result.Dubbio then
  begin
    if Result.Presente <> '' then Result.Frase := Tr('Hai già un programma per Linux con questo nome')
    else Result.Frase := Tr('C''è un programma per Linux con questo nome');
    if Result.Autore <> '' then Result.Frase := Result.Frase + Tr(', di ') + Result.Autore;
    Result.Frase := Result.Frase + Tr('. È quello che cerchi?');
  end
  else if Result.Presente <> '' then Result.Frase := Tr('Ce l''hai già, nella versione per Linux.')
  else if Result.Modo = mUfficiale then
    Result.Frase := Tr('La versione per Linux c''è, ma solo sul sito di chi lo fa. Ti apro la pagina?')
  else if Result.Autori then
    Result.Frase := Tr('Esiste la versione per Linux, fatta dagli stessi autori. Installo quella?')
  else
    Result.Frase := Tr('Esiste per Linux, preparato dalla comunità. Installo quello?');
  if (Result.Modo = mPacchetto) and (Result.Presente = '') then
    Result.Frase := Result.Frase + Tr(' Ti chiederò la password del computer.');
end;

end.
