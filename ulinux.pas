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
    mUfficiale,            // solo sul sito di chi lo fa
    mFile,                 // un .deb dell'utente: Url e' il file
    mRpmCatalogo, mAppImageCatalogo);
  TVersione = record
    Modo: TModo;
    Id, Nome, Url: string; // Id: del Flatpak o del pacchetto
    Pagina: string;        // pagina web di presentazione
    Voce: string;          // mPacchetto: nome del file .desktop
    Autore, Descr: string;
    Dubbio: Boolean;       // combacia il nome, non l'autore: va chiesto
    Icona: string;         // png, o ''
    Autori: Boolean;       // pubblicata dagli autori stessi
    Presente: string;      // file .desktop se e' gia' installata, o ''
    Frase: string;         // per l'utente
    Versione: string;      // '' se il catalogo non la dice
    Aggiorna: Boolean;     // mFile: c'e' gia', piu' vecchio
    Tema: string;          // il nome della sua icona nel tema del sistema
    UrlIcona: string;      // la sua icona nel catalogo della distribuzione
    NomeIcona: string;     // o il suo nome nell'archivio delle icone...
    Fonte: string;         // ...di questa parte del catalogo
  end;
  TVersioni = array of TVersione;

  { L'indirizzo di una pagina, incollato al posto del nome. }
  TIndirizzo = (inNo, inFlathub, inAppImageHub, inAltro);

{ ACodice: l'Id del Flatpak, o l'indirizzo pulito della pagina di AppImageHub. }
function Indirizzo(const S: string; out ACodice: string): TIndirizzo;
{ Il programma con quell'Id nel catalogo di Flathub. }
function FlatpakDi(const AId: string): TVersione;
{ Il nome ridotto all'osso, per i confronti. }
function Prodotto(const S: string): string;
function CercaVersione(const ANome, AAzienda, AFile: string): TVersione;
{ Il programma di quel pacchetto, nel catalogo della distribuzione. }
function CercaPacchetto(const AId: string): TVersione;
{ Da dove arriva, per l'utente: "Per Linux, da Flathub (Flatpak)". }
function Provenienza(const V: TVersione): string;
function PaginaWeb(const S: string): string;
{ Con un pezzo del nome o parole come "foto": guarda anche le descrizioni, in
  italiano dove ci sono. I piu' adatti per primi, fino ad AMax per fonte. }
function CercaPerParole(const S: string; AMax: Integer = 5): TVersioni;
function CercaAltriFormati(const S: string; AMax: Integer = 5): TVersioni;
{ Le icone che mancano, dal catalogo della distribuzione: pochi KB, una volta sola. }
procedure ScaricaIcone(var L: array of TVersione);
{ Le opzioni di flatpak: catalogo di sistema se c'e', se no dell'utente. }
function Ambito: string;
{ Un programma che apre un sito in una finestra sua, o ''. }
function BrowserApp: string;
{ Il file .desktop del sistema con quel nome, o ''. }
function VoceSistema(const ANome: string; ANoFlatpak: Boolean = False): string;
{ Toglie un pacchetto messo da Travaso. Vero se alla fine non c'e' piu'. }
function TogliPacchetto(const AId: string): Boolean;

implementation

uses ulingua, Classes, SysUtils, Math, StrUtils, LazUTF8, zstream, Process, md5, usistema, fpjson, jsonparser, URIParser, HTTPProtocol;

type
  TNoto = record Nome, Id: string; end;
  TSito = record Nome, Titolo, Url, Frase: string; end;

const
  { Nomi che su Linux cambiano. Gli Id si cercano comunque nel catalogo. }
  Noti: array[0..21] of TNoto = (
    (Nome: 'code'; Id: 'com.visualstudio.code'),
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

  Siti: array[0..0] of TSito = (
    (Nome: 'whatsapp'; Titolo: 'WhatsApp'; Url: 'https://web.whatsapp.com/';
     Frase: 'Su Linux WhatsApp si usa online: te lo metto nel menu, con la sua finestra.'));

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

function PaginaWeb(const S: string): string;
var url: string; uri: TURI; c: Char;
begin
  Result := '';
  url := Trim(S);
  if not (StartsText('https://', url) or StartsText('http://', url)) then Exit;
  for c in url do if c in [#0..#32, '\'] then Exit;
  uri := ParseURI(url, False);
  if (uri.Host <> '') and (uri.Username = '') and (uri.Password = '') then Result := url;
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

{ I programmi piu' vecchi ce l'hanno con ".desktop" nel nome. }
function IconaCatalogo(const ACat, AId: string): string;
var g, e: string;
begin
  for g in SplitString('128x128|64x64', '|') do
    for e in SplitString('.png|.desktop.png', '|') do
    begin
      Result := ACat + 'icons/' + g + '/' + AId + e;
      if FileExists(Result) then Exit;
    end;
  Result := '';
end;

function VoceSistema(const ANome: string; ANoFlatpak: Boolean): string;
var d, base: string;
begin
  base := GetEnvironmentVariable('XDG_DATA_DIRS');
  if base = '' then base := '/usr/local/share:/usr/share';
  for d in SplitString(base, ':') do
  begin
    if ANoFlatpak and (Pos('flatpak', d) > 0) then Continue;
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
    v.Icona := IconaCatalogo(cat, id);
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

{ Il nome dell'icona nel tema, e dove sta quella del catalogo. }
procedure DatiIcona(const B: string; const ACatalogo: RawByteString; var V: TVersione);
var i, k: Integer; s, u, base: string;
begin
  V.Tema := '';
  V.UrlIcona := '';
  V.NomeIcona := '';
  i := Pos(#10'Icon:'#10, B);
  if i = 0 then Exit;
  u := '';
  for s in SplitString(Copy(B, i + 7, MaxInt), #10) do
  begin
    if (s = '') or not (s[1] in [' ', '-']) then Break;
    if StartsStr('  stock: ', s) then V.Tema := Trim(Copy(s, 10, MaxInt))
    else if StartsStr('  - name: ', s) and (V.NomeIcona = '') then V.NomeIcona := Trim(Copy(s, 11, MaxInt))
    else if (Pos('- url: ', s) > 0) and (u = '') then u := Trim(Copy(s, Pos('- url: ', s) + 7, MaxInt));
  end;
  k := Pos(#10'MediaBaseUrl: ', Copy(ACatalogo, 1, 2000));
  if (u = '') or (k = 0) then Exit;
  base := Trim(Copy(ACatalogo, k + 15, PosEx(#10, ACatalogo, k + 1) - k - 15));
  if StartsStr('https://', u) then V.UrlIcona := u
  else if StartsStr('https://', base) then V.UrlIcona := base + '/' + u;
end;

{ L'archivio delle icone di una parte del catalogo, preso dallo stesso posto dei
  programmi: qualche MB, una volta sola. L'impronta sta nell'elenco firmato che apt
  ha gia' controllato. '' se non si riesce; si riprova il giorno dopo. }
function ArchivioIcone(const AFonte: string): string;
const Nome = 'dep11/icons-64x64.tar.gz';
var n, posto, serie, parte, o, s, sha: string; k: Integer;
begin
  Result := '';
  n := ExtractFileName(AFonte);
  k := Pos('_dists_', n);
  if k = 0 then Exit;
  posto := Copy(n, 1, k - 1);
  Delete(n, 1, k + 6);
  serie := ExtractWord(1, n, ['_']);
  parte := ExtractWord(2, n, ['_']);
  sha := '';
  for s in SplitString(LeggiTutto('/var/lib/apt/lists/' + posto + '_dists_' + serie + '_InRelease'), #10) do
    if EndsStr(' ' + parte + '/' + Nome, s) and (Length(ExtractWord(1, s, [' '])) = 64) then sha := ExtractWord(1, s, [' ']);
  if sha = '' then Exit;
  Result := Cache + 'icone/' + sha + '.tar.gz';
  if FileExists(Result) then Exit;
  s := Cache + 'icone/' + sha + '.riprova';
  if FileExists(s) and (Now - FileDateToDateTime(FileAge(s)) < 1) then Exit('');
  RunCommand(Trova('curl'), ['-fsSL', '--max-time', '10', '--max-filesize', '30000000', '-o', Result + '.parziale',
    'http://' + StringReplace(posto, '_', '/', [rfReplaceAll]) + '/dists/' + serie + '/' + parte + '/' + Nome], o);
  if RunCommand(Trova('sha256sum'), [Result + '.parziale'], o) and StartsStr(sha + ' ', o) then
    RenameFile(Result + '.parziale', Result)
  else begin
    DeleteFile(Result + '.parziale');
    ScriviTutto(s, '');
    Result := '';
  end;
end;

procedure ScaricaIcone(var L: array of TVersione);
var i: Integer; f, o, c, arch: string; a: TStringArray; b: RawByteString;
begin
  if Trova('curl') = '' then Exit;
  a := ['-fsS', '--max-time', '5', '--max-filesize', '500000', '--parallel'];
  c := Cache + 'icone/';
  for i := 0 to High(L) do
  begin
    if (L[i].Icona <> '') or (L[i].UrlIcona = '') then Continue;
    f := c + MD5Print(MD5String(L[i].UrlIcona)) + '.png';
    if not FileExists(f) then a := Concat(a, ['-o', f, L[i].UrlIcona]);
  end;
  if Length(a) > 6 then
  begin
    ForceDirectories(c);
    RunCommand(Trova('curl'), a, o);
  end;
  for i := 0 to High(L) do
  begin
    if (L[i].Icona <> '') or (L[i].UrlIcona = '') then Continue;
    f := c + MD5Print(MD5String(L[i].UrlIcona)) + '.png';
    if not FileExists(f) then Continue;
    b := LeggiTutto(f);
    { Scaricata a meta', o la pagina di un errore. }
    if StartsStr(#137'PNG', b) and (Pos('IEND', b) > 0) then L[i].Icona := f else DeleteFile(f);
  end;
  for i := 0 to High(L) do
  begin
    if (L[i].Icona <> '') or (L[i].NomeIcona = '') or (Pos('/', L[i].NomeIcona) > 0) then Continue;
    ForceDirectories(c);
    f := c + L[i].NomeIcona;
    if not FileExists(f) then
    begin
      arch := ArchivioIcone(L[i].Fonte);
      if arch = '' then Continue;
      RunCommand('tar', ['-xzf', arch, '-C', c, '--no-same-owner', '--', L[i].NomeIcona], o);
    end;
    if FileExists(f) then L[i].Icona := f;
  end;
end;

{ Con APacchetto conta solo quello, non il nome. }
procedure CercaDistribuzione(const nome, az: string; var ASicura, AForse: TVersione; const APacchetto: string = '');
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
        if (APacchetto = '') and (Prodotto(v.Nome) <> nome) then Continue;
        v.Modo := mPacchetto;
        v.Id := ValoreC(b, 'Package');
        if (APacchetto <> '') and (v.Id <> APacchetto) then Continue;
        if v.Id = '' then Continue;
        v.Voce := ValoreC(b, 'ID');
        if not EndsStr('.desktop', v.Voce) then v.Voce := v.Voce + '.desktop';
        v.Descr := ValoreC(b, 'Summary');
        v.Autore := ValoreC(b, 'Developer');
        if v.Autore = '' then v.Autore := ValoreC(b, 'DeveloperName');
        DatiIcona(b, t, v);
        v.Fonte := d;
        v.Dubbio := (APacchetto = '') and not StessiAutori(az, Azienda(v.Autore), v.Voce);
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

procedure Metti(var L: TVoti; const X: TVoto; AMax: Integer);
var i: Integer;
begin
  if X.P <= 0 then Exit;
  for i := 0 to High(L) do                       // lo stesso in due parti del catalogo
    if (L[i].V.Modo = X.V.Modo) and (SameText(L[i].V.Id, X.V.Id) or
      { Su Flathub lo stesso nome puo' essere di due programmi: "Calculator". }
      ((X.V.Modo <> mFlatpak) and (Prodotto(L[i].V.Nome) = Prodotto(X.V.Nome)))) then Exit;
  if (Length(L) >= AMax) and (L[High(L)].P >= X.P) then Exit;
  if Length(L) < AMax then SetLength(L, Length(L) + 1);
  i := High(L);
  while (i > 0) and (L[i - 1].P < X.P) do begin L[i] := L[i - 1]; Dec(i); end;
  L[i] := X;
end;

function VersioneCorta(const S: string): string;
var i: Integer;
begin
  Result := S;
  i := Pos(':', Result);
  if i > 0 then Delete(Result, 1, i);
  i := RPos('-', Result);
  if i > 1 then SetLength(Result, i - 1);
  i := PosSet(['+', '~'], Result);
  if i > 1 then SetLength(Result, i - 1);
  if Length(Result) > 12 then SetLength(Result, 12);
end;

procedure MetadatiDeb(var L: TVersioni);
var a: TStringArray; v: TVersione; o, s, id: string; i: Integer;
begin
  a := [];
  for v in L do if v.Modo = mPacchetto then a := Concat(a, [v.Id]);
  if (Length(a) = 0) or (Trova('apt-cache') = '') then Exit;
  if not RunCommand('/usr/bin/env', Concat(['LC_ALL=C', 'apt-cache', 'policy'], a), o) then Exit;
  id := '';
  for s in SplitString(o, #10) do
    if (s <> '') and (s[1] <> ' ') then id := Copy(s, 1, Length(s) - 1)
    else if StartsStr('  Candidate: ', s) and (Pos('(', s) = 0) then
      for i := 0 to High(L) do
        if (L[i].Modo = mPacchetto) and (L[i].Id = id) then L[i].Versione := VersioneCorta(Trim(Copy(s, 14, MaxInt)));
  if not RunCommand('apt-cache', Concat(['--no-all-versions', 'show'], a), o) then Exit;
  id := '';
  for s in SplitString(o, #10) do
    if StartsStr('Package: ', s) then id := Trim(Copy(s, 10, MaxInt))
    else if StartsStr('Homepage: ', s) then
      for i := 0 to High(L) do
        if (L[i].Modo = mPacchetto) and (L[i].Id = id) and (L[i].Pagina = '') then
          L[i].Pagina := PaginaWeb(Copy(s, 11, MaxInt));
end;

function LeggiFlatpak(const B, ACat: string): TVersione;
var k: Integer; it: string;
begin
  Result := Default(TVersione);
  Result.Modo := mFlatpak;
  Result.Nome := Valore(B, 'name');
  Result.Id := Valore(B, 'id');
  if EndsStr('.desktop', Result.Id) and (Pos('type="flatpak"', B) > 0) then
  begin
    k := PosEx('app/', B, Pos('type="flatpak"', B));
    if k > 0 then Result.Id := Copy(B, k + 4, PosEx('/', B, k + 4) - k - 4);
  end;
  if Result.Id <> '' then Result.Pagina := 'https://flathub.org/apps/' + HTTPEncode(Result.Id);
  k := Pos('<developer', B);
  if k > 0 then Result.Autore := Valore(Copy(B, k, 600), 'name');
  if Result.Autore = '' then Result.Autore := Valore(B, 'developer_name');
  Result.Descr := Valore(B, 'summary');
  it := ValoreIn(B, 'summary', 'it');
  if (it <> '') and not Inglese then Result.Descr := it;
  Result.Autori := Pos('flathub::verification::verified">true', B) > 0;
  Result.Icona := IconaCatalogo(ACat, Result.Id);
  k := Pos('<release ', B);
  if k > 0 then
  begin
    it := Copy(B, k, PosEx('>', B, k) - k);
    k := Pos(' version="', it);
    if k > 0 then Result.Versione := VersioneCorta(Copy(it, k + 10, PosEx('"', it, k + 10) - k - 10));
  end;
end;

{ Lo stesso programma gia' installato dal sistema, ma fuori dal catalogo: per
  esempio il Firefox di Mint. La voce di menu si chiama come l'Id di Flathub, o
  come il suo ultimo pezzo, se e' anche il nome del programma. }
function DebInstallato(const F: TVersione; out ADeb: TVersione): Boolean;
var s, o, g: string;
begin
  Result := False;
  if Trova('dpkg-query') = '' then Exit;
  s := Copy(F.Id, RPos('.', F.Id) + 1, MaxInt);
  ADeb := F;
  ADeb.Voce := F.Id + '.desktop';
  g := VoceSistema(ADeb.Voce, True);
  Result := g <> '';
  if not Result then
  begin
    if (Length(s) < 3) or (Prodotto(F.Nome) <> Prodotto(s)) then Exit;
    ADeb.Voce := LowerCase(s) + '.desktop';
    g := VoceSistema(ADeb.Voce, True);
    if g = '' then Exit;
    for o in SplitString(LeggiTutto(g), #10) do
      if StartsStr('Name=', o) then begin Result := ContainsText(o, s); Break; end;
  end;
  Result := Result and RunCommand('dpkg-query', ['-S', g], o) and (Pos(':', o) > 1);
  if not Result then Exit;
  ADeb.Modo := mPacchetto;
  ADeb.Pagina := '';
  ADeb.Id := ExtractWord(1, o, [':', ',']);
  ADeb.Presente := g;
  ADeb.Versione := '';
  ADeb.Autori := False;
end;

function CercaPerParole(const S: string; AMax: Integer): TVersioni;
var fl, db: TVoti; w: TStringArray; t, tf: RawByteString; i, k: Integer;
  b, cat, breve, it, d: string; x, installato: TVoto; deb: TVersione; f: TStringList; r: TSearchRec;

  function Esatto(const V: TVersione): Integer;
  begin
    if Prodotto(V.Nome) = Prodotto(S) then Result := 100000 else Result := 0;
  end;

  procedure CercaNomiApt;
  var nomi, query, o, riga, id: string; arg: TArgomento; parola: string; v: TVoto; separa: Integer;
  begin
    nomi := Trim(Parole(S));
    if Pos(' ', nomi) <> 0 then nomi := '';
    for arg in Argomenti do
      for parola in w do
        if Pos(' ' + parola + ' ', ' ' + arg.Parole + ' ') > 0 then
        begin
          nomi := Trim(nomi + ' ' + arg.Migliori);
          Break;
        end;
    if (nomi = '') or (Trova('apt-cache') = '') then Exit;
    query := '^(' + StringReplace(nomi, ' ', '|', [rfReplaceAll]) + ')$';
    if not RunCommand('apt-cache', ['search', '--names-only', query], o) then Exit;
    for riga in SplitString(o, #10) do
    begin
      separa := Pos(' - ', riga);
      if separa = 0 then Continue;
      id := Copy(riga, 1, separa - 1);
      v := Default(TVoto);
      v.V.Modo := mPacchetto;
      v.V.Id := id;
      v.V.Nome := id;
      v.V.Voce := id + '.desktop';
      if id = 'libreoffice' then
      begin
        v.V.Nome := 'LibreOffice';
        v.V.Voce := 'libreoffice-startcenter.desktop';
      end;
      v.V.Descr := Trim(Copy(riga, separa + 3, MaxInt));
      v.P := Punti(w, id, v.V.Nome, v.V.Descr, '', '', '') + Esatto(v.V);
      Metti(db, v, AMax);
    end;
  end;

begin
  Result := nil; fl := nil; db := nil;
  if (AMax <= 0) or (Length(Trim(Parole(S))) < 2) then Exit;
  w := SplitString(Trim(Parole(S)), ' ');
  if Trova('flatpak') <> '' then
  begin
    cat := Catalogo(BaseSistema);
    tf := LeggiCatalogo(cat);
    if tf = '' then begin cat := Catalogo(BaseUtente); tf := LeggiCatalogo(cat); end;
    i := Pos('<component ', tf);
    while i > 0 do
    begin
      k := PosEx('</component>', tf, i);
      if k = 0 then Break;
      b := Copy(tf, i, k - i);
      i := PosEx('<component ', tf, k);
      if Pos('type="desktop', Copy(b, 1, 60)) = 0 then Continue;
      x := Default(TVoto);
      x.V.Nome := Valore(b, 'name');
      breve := Valore(b, 'summary');
      it := ValoreIn(b, 'summary', 'it');
      k := Pos('<keywords', b);
      d := '';
      if k > 0 then d := StringReplace(StringReplace(Copy(b, k, PosEx('</keywords>', b, k) - k),
        '<keyword>', ' ', [rfReplaceAll]), '</keyword>', ' ', [rfReplaceAll]);
      x.P := Punti(w, ChangeFileExt(Valore(b, 'id') + IfThen(EndsStr('.desktop', Valore(b, 'id')), '', '.x'), ''), x.V.Nome, breve, it + ' ' + ValoreIn(b, 'name', 'it'), d,
        ValoreIn(b, 'description', 'it') + ' ' + Valore(b, 'p'));
      if x.P = 0 then Continue;
      x.V := LeggiFlatpak(b, cat);
      if x.V.Autori then Inc(x.P, 15);
      { A parita', prima quello che c'e' gia' sul computer. }
      if GiaPresente(x.V.Id, x.V.Nome, True) <> '' then Inc(x.P, 20);
      Inc(x.P, Esatto(x.V));
      Metti(fl, x, AMax);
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
          x := Default(TVoto);
          x.V.Modo := mPacchetto;
          x.V.Id := ValoreC(b, 'Package');
          if x.V.Id = '' then Continue;
          x.V.Nome := ValoreC(b, 'Name');
          x.V.Voce := ValoreC(b, 'ID');
          if not EndsStr('.desktop', x.V.Voce) then x.V.Voce := x.V.Voce + '.desktop';
          x.V.Autore := ValoreC(b, 'Developer');
          if x.V.Autore = '' then x.V.Autore := ValoreC(b, 'DeveloperName');
          breve := ValoreC(b, 'Summary');
          it := ValoreC(b, 'Summary', 'it');
          if (it <> '') and not Inglese then x.V.Descr := it else x.V.Descr := breve;
          x.P := Punti(w, x.V.Id, x.V.Nome, breve, it, '', '');
          if x.P <= 0 then Continue;
          DatiIcona(b, t, x.V);
          x.V.Fonte := d;
          Inc(x.P, Esatto(x.V));
          Metti(db, x, AMax);
        end;
      end;
    finally
      f.Free;
    end;
    CercaNomiApt;
  end;

  for x in fl do
  begin
    Result := Concat(Result, [x.V]);
    if (Length(db) >= AMax) or not DebInstallato(x.V, deb) then Continue;
    deb.Icona := x.V.Icona;
    installato.V := deb;
    installato.P := x.P;
    Metti(db, installato, AMax);
  end;
  for x in db do Result := Concat(Result, [x.V]);
  MetadatiDeb(Result);
  for i := 0 to High(Result) do
  begin
    if Result[i].Modo = mPacchetto then Result[i].Presente := VoceSistema(Result[i].Voce, True)
    else Result[i].Presente := GiaPresente(Result[i].Id, Result[i].Nome, True);
    Result[i].Dubbio := True;            // l'utente sceglie leggendo la descrizione
  end;
end;

{$IFDEF LINUX}
function CercaRpm(const ParoleCercate: TStringArray; AMax: Integer): TVoti;
var dnf, uscita, riga, parola, id: string; args, campi: TStringArray; argomento: TArgomento; x: TVoto;
begin
  Result := nil;
  dnf := Trova('dnf5');
  if dnf = '' then dnf := Trova('dnf');
  if (dnf = '') or (Trova('rpm') = '') then Exit;
  args := ['--quiet', '--setopt=timeout=5', '--setopt=retries=1', 'repoquery', '--available',
    '--latest-limit=1', '--queryformat', '%{name}'#9'%{version}-%{release}'#9'%{arch}'#9'%{summary}'#9'%{url}\n', '--'];
  for parola in ParoleCercate do
  begin
    if Length(parola) < 2 then Continue;
    args := Concat(args, ['*' + parola + '*']);
    for argomento in Argomenti do
      if Pos(' ' + parola + ' ', ' ' + argomento.Parole + ' ') > 0 then
        for id in SplitString(argomento.Migliori, ' ') do args := Concat(args, [id]);
  end;
  if not RunCommand(dnf, args, uscita) then Exit;
  for riga in SplitString(uscita, #10) do
  begin
    campi := SplitString(Trim(riga), #9);
    if Length(campi) < 4 then Continue;
    if not MatchText(campi[2], ['noarch', {$IFDEF CPUAARCH64}'aarch64'{$ELSE}'x86_64'{$ENDIF}]) then Continue;
    x := Default(TVoto);
    x.V.Modo := mRpmCatalogo;
    x.V.Nome := campi[0];
    x.V.Id := campi[0];
    x.V.Versione := campi[1];
    x.V.Descr := campi[3];
    if Length(campi) > 4 then x.V.Pagina := PaginaWeb(campi[4]);
    x.P := Punti(ParoleCercate, x.V.Id, x.V.Nome, x.V.Descr, '', '', '');
    Metti(Result, x, AMax);
  end;
end;

function LeggiFeedAppImage(const S: string): TJSONData;
var radice: TJSONObject; voci: TJSONArray;
begin
  Result := nil;
  if S = '' then Exit;
  try
    Result := GetJSON(S);
    if Result is TJSONObject then
    begin
      radice := TJSONObject(Result);
      if radice.Find('items', voci) then Exit;
    end;
    FreeAndNil(Result);
  except
    on E: EParserError do FreeAndNil(Result);
    on E: EJSON do FreeAndNil(Result);
  end;
end;

function FeedAppImage: TJSONData;
const Url = 'https://appimage.github.io/feed.json';
var f, t, curl, uscita: string; eta: LongInt;
begin
  Result := nil;
  f := Cache + 'catalogo-appimage.json';
  eta := FileAge(f);
  if (eta <> -1) and (Now - FileDateToDateTime(eta) < 1) then
  begin
    Result := LeggiFeedAppImage(LeggiTutto(f));
    if Result <> nil then Exit;
  end;
  curl := Trova('curl');
  if (curl <> '') and ForceDirectories(Cache) then
  begin
    t := GetTempFileName(Cache, 'appimage-');
    try
      if (t <> '') and RunCommand(curl, ['--fail', '--silent', '--location', '--proto-redir', '=https',
        '--max-time', '7', '--max-filesize', '12000000', '--output', t, Url], uscita) then
      begin
        Result := LeggiFeedAppImage(LeggiTutto(t));
        if Result <> nil then
        begin
          RenameFile(t, f);
          Exit;
        end;
      end;
    finally
      if t <> '' then DeleteFile(t);
    end;
  end;
  Result := LeggiFeedAppImage(LeggiTutto(f));
end;

function CercaAppImage(const ParoleCercate: TStringArray; AMax: Integer): TVoti;
var radice, voce, link: TJSONData; voci, collegamenti: TJSONArray; dati, fonte: TJSONObject;
  nome, url, descr, categorie: string; i, j: Integer;

  procedure Aggiungi(const ANome, AId, AUrl, APagina, ADescr, AChiavi: string);
  var voto: TVoto;
  begin
    if (ANome = '') or (PaginaWeb(AUrl) = '') or not StartsText('https://', AUrl) then Exit;
    voto := Default(TVoto);
    voto.V.Modo := mAppImageCatalogo;
    voto.V.Nome := ANome;
    voto.V.Id := AId;
    voto.V.Url := AUrl;
    voto.V.Pagina := APagina;
    voto.P := Punti(ParoleCercate, AId, ANome, ADescr, '', AChiavi, '');
    Metti(Result, voto, AMax);
  end;

begin
  Result := nil;
  {$IFDEF CPUX86_64}
  Aggiungi('LibreOffice', 'libreoffice', 'https://www.libreoffice.org/download/appimage/',
    'https://www.libreoffice.org/discover/libreoffice/', '', 'office');
  Aggiungi('ONLYOFFICE Desktop Editors', 'desktopeditors', 'https://www.onlyoffice.com/download-desktop',
    'https://www.onlyoffice.com/desktop', '', 'office');
  radice := FeedAppImage;
  if radice = nil then Exit;
  try
    voci := TJSONObject(radice).Arrays['items'];
    for i := 0 to voci.Count - 1 do
    begin
      voce := voci[i];
      if not (voce is TJSONObject) then Continue;
      dati := TJSONObject(voce);
      if not dati.Find('links', collegamenti) then Continue;
      descr := dati.Get('description', '');
      { Le descrizioni possono essere HTML. Le usiamo per cercare, ma la riga mostra solo il nome. }
      categorie := '';
      if dati.Find('categories', link) then categorie := link.AsJSON;
      for j := 0 to collegamenti.Count - 1 do
      begin
        link := collegamenti[j];
        if not (link is TJSONObject) then Continue;
        fonte := TJSONObject(link);
        if fonte.Get('type', '') <> 'Download' then Continue;
        url := fonte.Get('url', '');
        nome := dati.Get('name', '');
        if MatchText(Prodotto(nome), ['onlyoffice', 'onlyofficedesktopeditors', 'libreoffice']) then Continue;
        Aggiungi(StringReplace(nome, '_', ' ', [rfReplaceAll]), Prodotto(nome), url,
          'https://appimage.github.io/' + StringReplace(HTTPEncode(nome), '+', '%20', [rfReplaceAll]) + '/',
          descr, categorie);
      end;
    end;
  finally
    radice.Free;
  end;
  {$ENDIF}
end;
{$ENDIF}

function CercaAltriFormati(const S: string; AMax: Integer): TVersioni;
{$IFDEF LINUX}
var cercate: TStringArray; x: TVoto;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF LINUX}
  if (AMax <= 0) or (Length(Trim(Parole(S))) < 2) then Exit;
  cercate := SplitString(Trim(Parole(S)), ' ');
  for x in CercaRpm(cercate, AMax) do Result := Concat(Result, [x.V]);
  for x in CercaAppImage(cercate, AMax) do Result := Concat(Result, [x.V]);
  {$ENDIF}
end;

function Indirizzo(const S: string; out ACodice: string): TIndirizzo;
var t, sito, id: string; w: TStringArray; c: Char; i: Integer;
begin
  Result := inNo;
  ACodice := '';
  t := Trim(S);
  if StartsText('https://', t) then Delete(t, 1, 8)
  else if StartsText('http://', t) then Delete(t, 1, 7)
  else if not StartsText('flathub.org/', t) and not StartsText('www.appimagehub.com/', t) and
    not StartsText('appimagehub.com/', t) then Exit;
  Result := inAltro;
  i := PosSet(['?', '#'], t);
  if i > 0 then SetLength(t, i - 1);
  w := SplitString(t, '/');
  while (Length(w) > 1) and (w[High(w)] = '') do SetLength(w, Length(w) - 1);
  sito := LowerCase(w[0]);
  if StartsStr('www.', sito) then Delete(sito, 1, 4);
  if sito = 'flathub.org' then
  begin
    { flathub.org/it/apps/ID, flathub.org/apps/ID, e la vecchia apps/details/ID. }
    i := 1;
    if (Length(w) > 3) and (w[1] <> 'apps') then i := 2;
    if (Length(w) < i + 2) or (w[i] <> 'apps') then Exit;
    Inc(i);
    if (w[i] = 'details') and (Length(w) > i + 1) then Inc(i);
    id := w[i];
    if (Length(SplitString(id, '.')) < 3) or (Length(id) > 255) or (id[1] in ['-', '.']) then Exit;
    for c in id do if not (c in ['a'..'z', 'A'..'Z', '0'..'9', '.', '_', '-']) then Exit;
    ACodice := id;
    Exit(inFlathub);
  end;
  if (sito = 'appimagehub.com') and (Length(w) > 2) and (w[1] = 'p') and (w[2] <> '') then
  begin
    for c in w[2] do if not (c in ['0'..'9']) then Exit;
    ACodice := 'https://www.appimagehub.com/p/' + w[2];
    Exit(inAppImageHub);
  end;
end;

function FlatpakDi(const AId: string): TVersione;
var t: RawByteString; cat: string; i, k: Integer;
begin
  Result := Default(TVersione);
  if (AId = '') or (Trova('flatpak') = '') then Exit;
  Result.Modo := mFlatpak;
  Result.Id := AId;
  for cat in SplitString(Catalogo(BaseSistema) + '|' + Catalogo(BaseUtente), '|') do
  begin
    t := LeggiCatalogo(cat);
    i := Pos('app/' + AId + '/', t);
    if i = 0 then Continue;
    k := PosEx('</component>', t, i);
    i := RPosEx('<component ', t, i);
    if (i = 0) or (k = 0) then Continue;
    Result := LeggiFlatpak(Copy(t, i, k - i), cat);
    Result.Id := AId;
    Break;
  end;
  { Il catalogo sul disco puo' mancare o essere vecchio: l'Id basta per installare. }
  if Result.Nome = '' then Result.Nome := Copy(AId, RPos('.', AId) + 1, MaxInt);
  Result.Pagina := 'https://flathub.org/apps/' + HTTPEncode(AId);
  Result.Presente := GiaPresente(AId, Result.Nome, True);
  Result.Dubbio := True;       // cosi' si legge la descrizione
end;

function CercaPacchetto(const AId: string): TVersione;
var forse: TVersione;
begin
  Result := Default(TVersione);
  forse := Default(TVersione);
  if AId = '' then Exit;
  CercaDistribuzione('', '', Result, forse, AId);
  if Result.Modo <> mNessuno then Result.Presente := VoceSistema(Result.Voce);
end;

function Provenienza(const V: TVersione): string;
begin
  case V.Modo of
    mWeb: Result := Tr('Online, con la sua finestra');
    mFlatpak: Result := Tr('Per Linux, da Flathub (Flatpak)');
    mPacchetto: Result := Format(Tr('Per Linux, dal catalogo di %s (deb)'), [NomeDistro]);
    mFile: Result := Tr('Per Linux, da un file .deb');
    mRpmCatalogo: Result := Format(Tr('Per Linux, dal catalogo di %s (RPM)'), [NomeDistro]);
    mAppImageCatalogo: Result := 'AppImage';
  else
    Result := Tr('Per Linux');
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
      Result.Pagina := PaginaWeb(s.Url);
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
          Result.Pagina := PaginaWeb(s.Url);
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
  if (Result.Modo = mFlatpak) and (Result.Id <> '') then
    Result.Pagina := 'https://flathub.org/apps/' + HTTPEncode(Result.Id);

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
