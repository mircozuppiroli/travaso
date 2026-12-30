unit usistema;
{ Tutto quello che dipende da Linux: dove sta Wine, menu, cestino, cartelle.
  Per la versione macOS si riscrivono questa unit e ufinestre, non il resto. }

{$mode objfpc}{$H+}

interface

uses ulingua, Classes, SysUtils, ufinestre;

const
  { Il numero di versione: si cambia qui e nei due progetti (.lpi), e gli script 0_
    si fermano se non coincidono. }
  VersioneTravaso = '0.9.0.4';

type
  TProgramma = record
    Dir, Nome, Origine, Icona: string;
    Wine: string;          // versione di Wine bloccata; '' = quella del sistema
    Cartella: string;      // copia fatta da Travaso, se c'e'
    Exe: string;
    Disinstalla: string;   // voci del disinstallatore di Wine, separate da |
    Completo: Boolean;
    AppImage: Boolean;
    Flatpak: string;       // l'Id, se e' la versione Linux messa da Travaso
    Pacchetto: string;     // idem, dal catalogo della distribuzione
    Sito: Boolean;         // app web
  end;
  TProgrammi = array of TProgramma;

function Trova(const N: string): string;
{ Il nome del sistema come lo dice la gente: Mint, Ubuntu, Debian. }
function NomeDistro: string;
{ Il Wine di Travaso: scaricato da WineHQ, sta nella cartella dell'utente e non
  tocca quello del sistema. Le versioni cambiano solo aggiornando Travaso.
  Ovunque, AVer = '' vuol dire il Wine del sistema. }
type
  TPezzoWine = record
    Nome, Impronta: string;
    Byte: Int64;
  end;
  TWineNostro = record
    Ver, Ramo: string;
    Pezzi: array[0..{$IFDEF DARWIN}0{$ELSE}2{$ENDIF}] of TPezzoWine;
  end;

const
  WinePrincipale = '11.0';
  { I giochi, solo su Linux: GE-Proton dentro umu-launcher e il suo ambiente di
    Steam. Tre pezzi a versione fissa, presi dai siti di chi li fa. Per il resto
    di Travaso e' una versione di Wine come le altre: vedi PrendiProton. }
  WineGiochi = 'GE-Proton11-19';
  ProtonUrl = 'https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton11-19/GE-Proton11-19-x86_64.tar.gz';
  ProtonImpronta = '84f8a906b3bf0597489050ddc709f205ba13668debeb412e26c921675b877f9f';
  UmuUrl = 'https://github.com/Open-Wine-Components/umu-launcher/releases/download/1.4.4/umu-launcher-1.4.4-zipapp.tar';
  UmuImpronta = 'eb590691841f7fad3fc3ad8fd5db4ccb87849fe7948e62b28ece7a4ee48cc851';
  SteamVersione = '4.0.20261209.273066';
  SteamUrl = 'https://repo.steampowered.com/steamrt4/images/' + SteamVersione + '/SteamLinuxRuntime_4.tar.xz';
  SteamImpronta = '137c4bbb3527de425518e404b9b188c88f07886fecc29504134f29e7f28ee0ef';
  GiochiByte = 599002993 + 430080 + 175324116;
  {$IFDEF DARWIN}
  { WineHQ rimanda a queste per il Mac. Un solo pezzo, con dentro anche .NET. }
  WineRimedio = '11.23';
  WineBase = 'https://github.com/Gcenx/macOS_Wine_builds/releases/download/';
  WineNostri: array[0..1] of TWineNostro = (
    (Ver: WinePrincipale; Ramo: '11.0_1'; Pezzi: (
      (Nome: 'wine-stable-11.0_1-macos-x64.tar.xz';
       Impronta: 'b50dc50ec7f41d58b115a6b685d4d1315ba3c797bd3aa0f49213f2703cb82388'; Byte: 185303032))),
    (Ver: WineRimedio; Ramo: '11.23'; Pezzi: (
      (Nome: 'wine-devel-11.23-macos-x64.tar.xz';
       Impronta: '65b8b5c9a3efce2c9048e3f1210d2e16800266fd641b4ed608a74332fad23a40'; Byte: 225802776))));
  {$ELSE}
  WineRimedio = '12.0-rc3';     // piu' recente: solo per chi non va col principale
  WineBase = 'https://dl.winehq.org/wine-builds/ubuntu/pool/main/w/wine/';
  { Una sola compilazione per tutti: vuole glibc 2.38, cioe' Mint 22 o dopo. }
  WineNostri: array[0..1] of TWineNostro = (
    (Ver: WinePrincipale; Ramo: 'stable'; Pezzi: (
      (Nome: 'wine-stable-amd64_11.0.0.0~noble-1_amd64.deb';
       Impronta: '6cb835e2171b5572b17f1c06729735c2c7e40178239d7fa6c29ef14bd9b40d16'; Byte: 122823532),
      (Nome: 'wine-stable-i386_11.0.0.0~noble-1_i386.deb';
       Impronta: 'b322b50f9e8bd59687840d9a7bad10d70b12ef9bdb873298e858ff93a6205e56'; Byte: 115573794),
      (Nome: 'wine-stable_11.0.0.0~noble-1_amd64.deb';
       Impronta: '04e7b4b995262c734019099d93277d8f219f7d180ebb65b5ccb3df7f97be1078'; Byte: 2917734))),
    (Ver: WineRimedio; Ramo: 'devel'; Pezzi: (
      (Nome: 'wine-devel-amd64_12.0~rc3~noble-1_amd64.deb';
       Impronta: '07c1b73a832d2a20bcea13cce1a75314e7d52792aa1396827e77675504e44742'; Byte: 147514734),
      (Nome: 'wine-devel-i386_12.0~rc3~noble-1_i386.deb';
       Impronta: 'a5c65d751266b822ec583d3370addcbf465cc1eb0ccba9f1bb2afd157b1396c3'; Byte: 144367424),
      (Nome: 'wine-devel_12.0~rc3~noble-1_amd64.deb';
       Impronta: 'f5d39d2b8e4885151dd99b67251df0f5814ac42fc3bcbef42e9bcc27e8cd8585'; Byte: 11631324))));
  {$ENDIF}

function CartellaWine: string;
function WineAdatto: Boolean;                   // questo computer puo' usare il nostro
function TrovaWine(const AVer: string = ''): string;
function LibrerieWine(ABit: Integer; const AVer: string = ''): string;   // cartella delle librerie, o ''
function MonoDiSistema(const AVer: string = ''): Boolean;
{ Questo computer puo' usare Proton: serve python3, e il permesso di creare una
  "scatola", che certi Linux tolgono ai programmi normali. }
function ProtonAdatto: Boolean;
{ Nella scheda di un programma il Wine del sistema si chiama "sistema". }
function VersioneScritta(const AVer: string): string;
function VersioneLetta(const S: string): string;
{ Con quale Wine e' stato fatto un ambiente. }
function VersioneDi(const APrefix: string): string;

function Dati: string;                          // ~/.local/share/
function Cache: string;
function Quota(const S: string): string;        // per /bin/sh
function LeggiTutto(const F: string): RawByteString;
procedure ScriviTutto(const F, S: string);

{ Cartelle dove finisce di tutto: non sono "la cartella del programma". }
function LeggiProcTesto(const F: string): string;
{ I comandi sono scritti per Linux: su macOS cambiano alcune opzioni. }
procedure AdattaComando(var AProg: string; AArgs: TStrings);
{ Esegue e aspetta: True se finisce bene. }
function Lancia(const AProg: string; const AArgs: array of string): Boolean;
function CartellaComune(const ADir: string): Boolean;

{ WINEPREFIX comune ai programmi che usano quella versione di Wine. }
function AmbienteDi(const AVer: string): string;
function CartellaSchede: string;
function LeggiIni(const F, S, K: string): string;
procedure ScriviIniIn(const F, S, K, V: string);

{ Chiude i programmi avviati con quel TRAVASO_ID, non i servizi di Wine. }
procedure ChiudiProgramma(const AId: string);
function DiUmu(const ARiga: string): Boolean;
{ Un programma Windows ha il suo .exe in corso o una finestra, anche vuota. }
function InCorso(const P: TProgramma): Boolean;
{ L'ultimo elenco di ricette scaricato. }
function FileRicette: string;
function FileDaProvare: string;
function FileRicetteMie: string;
{ Il testo di quel file, '' se non c'e'. }
function MieRicette: string;
{ Il permesso di cercare sul web: 'si', 'no' o, se non si e' ancora chiesto, ''. }
function CercaSulWeb: string;
procedure MettiCercaSulWeb(const S: string);
procedure CaricaRicette;
{ Dopo una chiusura restano pezzi senza finestre, o la finestra a parte vuota:
  non c'e' piu' niente da salvare. }
function SoloResti(const P: TProgramma): Boolean;
{$IFDEF DARWIN}
{ Cio' che va sistemato in un ambiente prima di aprirci un programma. }
procedure PrimaDiAprire(const APrefix: string);
{ "travaso --riapri": resta accanto a CapCut nei primi secondi, vedi li'. }
procedure RiapriSeCade;
{$ENDIF}
{ Spegne quel programma e nient'altro, con la sua finestra a parte. }
procedure ForzaChiusura(const P: TProgramma);
{ Resta acceso accanto a un programma con la finestra a parte: se il programma
  cade e la finestra resta vuota, la chiude. }
procedure VegliaDesktop(const ADir: string);
function HaDesktop(const APrefix, AExe: string): Boolean;
{ Righe "codice|||nome" dei programmi che Wine sa disinstallare. }
procedure Disinstallabili(const AWine, APrefix: string; L: TStrings);
function Condiviso(const ARiga: string): Boolean;  // Visual C++, .NET...

function Programmi: TProgrammi;
{ File che l'utente potrebbe aver salvato accanto al programma copiato. }
procedure FileSalvati(const P: TProgramma; L: TStrings);
{ Lancia il disinstallatore. AAttesa viene chiamata mentre si aspetta. }
type TAttesa = procedure of object;
procedure Disinstalla(const P: TProgramma; AAttesa: TAttesa);
{ Un programma con ambiente suo: lo stesso .exe, ma nell'ambiente comune. }
function NelComune(const P: TProgramma): string;
function NelCestino(const ADir: string): Boolean;
function EliminaPerSempre(const ADir: string): Boolean;

procedure VoceMenu(const AId, ANome, AExe, AIcona, AClasse: string; ATerminale: Boolean);
procedure VoceMenuApp(const AId, ANome, AExe, AIcona, AClasse, ACommento,
  ACategorie, AMime: string; ATerminale: Boolean);
function FileNelCestino(const F: string): Boolean;
{ Un nome temporaneo solo di questo Travaso: due aperti insieme non devono
  scrivere (e cancellare) lo stesso file. }
function NomeTemporaneo: string;
{ Una cartella creata con NomeTemporaneo. }
procedure TogliTemporanea(const D: string);
procedure TogliVoceMenu(const AId: string);
{ La voce manca, ma il programma c'e' ancora: tolta con Disinstalla di Mint. }
function SenzaVoce(const P: TProgramma): Boolean;
procedure RimettiVoce(const P: TProgramma);
{ Le voci create da un Travaso precedente prendono i nomi e i comandi di oggi. }
procedure AggiornaVoci;
{$IFNDEF DARWIN}
{ Certe AppImage si mettono da sole nel menu, anche se la voce di Travaso c'e'
  gia'. Toglie le voci in piu' che aprono le AppImage di Travaso; ne resta una
  copia nella scheda del programma. }
procedure TogliDoppioni;
{ Il programma se ne va: con lui ogni altra voce che lo apriva. }
procedure TogliAltreVoci(const P: TProgramma);
{$ENDIF}
function IdMenu(const ADir: string): string;
{ Il programma si avvia anche da terminale, scrivendo solo il suo nome. Rende
  il comando creato, o '' se quel nome e' gia' di un altro. }
function CreaComando(const ADir: string): string;
procedure TogliComando(const ADir: string);
{ Il file passato sulla riga di comando: "travaso x.exe" oppure, quando e' il
  sistema a chiamarci per un .exe lanciato da terminale, "travaso --qui x.exe". }
{ La cartella del programma gia' pronto che corrisponde a quel file, o ''. }
function DirPronta(const F: string): string;
function PosFile: Integer;
{ L'opzione "./programma.exe": il sistema passa a Travaso i file di Windows.
  Vale per tutto il computer, quindi serve la password. }
function ExeDiretti: Boolean;
function MettiExeDiretti(ASi: Boolean): Boolean;
{ Mette Travaso stesso nel menu e in "Apri con" per i file .exe e .msi. }
procedure RegistraTravaso(const APng: string);
function IconaTravaso: string;
{ Il Travaso da scrivere nelle voci e nei programmi: quello del pacchetto, se
  c'e', anche quando e' aperta un'altra copia. }
function TravasoStabile: string;
{$IFNDEF DARWIN}
{ E' installato il pacchetto, ma questa e' un'altra copia. }
function CopiaDiProva: Boolean;
{ Il pacchetto sta per essere tolto: via le voci di Travaso, i programmi restano.
  AAvvio: partiva insieme al computer. }
procedure CongedaTravaso(AAvvio: Boolean);
{$ENDIF}
{ Il file che fa partire Travaso insieme al computer, senza finestra. }
function VocePerAvvio: string;

implementation

uses Process, IniFiles, BaseUnix, StrUtils, uprogrammi;

function Trova(const N: string): string;
begin
  Result := ExeSearch(N, GetEnvironmentVariable('PATH'));
  {$IFDEF DARWIN}
  if Result = '' then
    Result := ExeSearch(N, ExtractFilePath(ParamStr(0)) + ':/usr/local/bin:/opt/local/bin:/opt/homebrew/bin');
  {$ENDIF}
end;

{$IFDEF LINUX}
function gnu_get_libc_version: PChar; cdecl; external 'c';
{$ENDIF}

function CartellaWine: string;
begin
  Result := Dati + 'travaso/wine/';
end;

function WineAdatto: Boolean;
{$IFDEF LINUX}
var v: string;
{$ENDIF}
begin
  {$IFDEF LINUX}
  v := gnu_get_libc_version();
  Result := {$IFDEF CPUX86_64}True{$ELSE}False{$ENDIF} and (Trova('dpkg-deb') <> '') and
    (StrToIntDef(ExtractWord(1, v, ['.']), 0) * 1000 + StrToIntDef(ExtractWord(2, v, ['.']), 0) >= 2038);
  {$ELSE}
  Result := {$IFDEF DARWIN}True{$ELSE}False{$ENDIF};
  {$ENDIF}
end;

function ProtonAdatto: Boolean;
{$IFDEF LINUX}
var o: AnsiString;
begin
  Result := WineAdatto and (Trova('python3') <> '') and (Trova('xz') <> '') and
    RunCommand('/bin/sh', ['-c', 'python3 -c "import sys; sys.exit(sys.version_info < (3, 10))" && unshare -Ur true 2>/dev/null'], o);
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function VersioneScritta(const AVer: string): string;
begin
  Result := IfThen(AVer = '', 'sistema', AVer);
end;

function VersioneLetta(const S: string): string;
begin
  Result := IfThen(S = 'sistema', '', S);
end;

function VersioneDi(const APrefix: string): string;
begin
  Result := VersioneLetta(LeggiIni(APrefix + '/ambiente.ini', 'ambiente', 'wine'));
end;

function TrovaWine(const AVer: string): string;
const Altri: array[0..{$IFDEF DARWIN}6{$ELSE}3{$ENDIF}] of string = ('/opt/wine-stable/bin/wine',
  '/opt/wine-staging/bin/wine', '/opt/wine-devel/bin/wine', '/usr/local/bin/wine'
  {$IFDEF DARWIN}, '/Applications/Wine Stable.app/Contents/Resources/wine/bin/wine',
  '/Applications/Wine Staging.app/Contents/Resources/wine/bin/wine',
  '/Applications/Wine Devel.app/Contents/Resources/wine/bin/wine'{$ENDIF});
var s: string;
begin
  if AVer <> '' then
  begin
    Result := CartellaWine + AVer + '/bin/wine';
    if not FileExists(Result) then Result := '';
    Exit;
  end;
  Result := Trova('wine');
  if Result = '' then
    for s in Altri do if FileExists(s) then Exit(s);
end;

function LibrerieWine(ABit: Integer; const AVer: string): string;
const Basi: array[0..8] of string = ('/usr/lib/x86_64-linux-gnu/wine/',
  '/usr/lib/i386-linux-gnu/wine/', '/opt/wine-stable/lib64/wine/',
  '/opt/wine-stable/lib/wine/', '/opt/wine-staging/lib64/wine/',
  '/opt/wine-staging/lib/wine/', '/usr/lib64/wine/', '/usr/lib/wine/', '/usr/lib32/wine/');
var b, c{$IFDEF DARWIN}, s{$ENDIF}: string;
begin
  if ABit = 32 then c := 'i386-windows/' else c := 'x86_64-windows/';
  if AVer <> '' then
  begin
    Result := CartellaWine + AVer + IfThen(AVer = WineGiochi, '/proton/files') + '/lib/wine/' + c;
    if not FileExists(Result + 'kernel32.dll') then Result := '';
    Exit;
  end;
  {$IFDEF DARWIN}
  { Le librerie stanno accanto al Wine in uso, dentro la sua app. }
  b := TrovaWine;
  if b <> '' then
  begin
    s := fpReadLink(b);
    if StartsStr('/', s) then b := s else if s <> '' then b := ExpandFileName(ExtractFilePath(b) + s);
    b := ExtractFilePath(ExcludeTrailingPathDelimiter(ExtractFilePath(b))) + 'lib/wine/';
    if FileExists(b + c + 'kernel32.dll') then Exit(b + c);
  end;
  {$ENDIF}
  for b in Basi do
    if FileExists(b + c + 'kernel32.dll') then Exit(b + c);
  Result := '';
end;

function MonoDiSistema(const AVer: string): Boolean;
begin
  if AVer = WineGiochi then Exit(True);        // Proton ha gia' il suo
  {$IFDEF DARWIN}
  if DirectoryExists(ExpandFileName(LibrerieWine(64, AVer) + '../../../share/wine/mono')) then Exit(True);
  {$ENDIF}
  if AVer <> '' then Exit(False);
  Result := DirectoryExists('/usr/share/wine/mono') or
    DirectoryExists('/opt/wine-stable/share/wine/mono') or
    DirectoryExists('/opt/wine-staging/share/wine/mono');
end;

function Dati: string;
begin
  Result := GetEnvironmentVariable('XDG_DATA_HOME');
  if Result = '' then Result := GetEnvironmentVariable('HOME') + '/.local/share';
  Result := Result + '/';
end;

function NomeDistro: string;
{$IFDEF DARWIN}
begin
  Result := 'Mac';
end;
{$ELSE}
var s, f: string;
begin
  Result := '';
  f := GetEnvironmentVariable('TRAVASO_SISTEMA');      // per le prove
  if f = '' then f := '/etc/os-release';
  for s in SplitString(LeggiTutto(f), #10) do
    if StartsStr('NAME=', s) then Result := Trim(StringReplace(Copy(s, 6, 80), '"', '', [rfReplaceAll]));
  if StartsStr('Linux ', Result) then Delete(Result, 1, 6);
  Result := StringReplace(StringReplace(Result, ' GNU/Linux', '', []), ' Linux', '', []);
  if Result = '' then Result := 'Linux';
end;
{$ENDIF}

function Cache: string;
begin
  Result := GetEnvironmentVariable('XDG_CACHE_HOME');
  if Result = '' then Result := GetEnvironmentVariable('HOME') + '/.cache';
  Result := Result + '/travaso/';
end;

function Quota(const S: string): string;
begin
  Result := '''' + StringReplace(S, '''', '''\''''', [rfReplaceAll]) + '''';
end;

function LeggiTutto(const F: string): RawByteString;
var s: TFileStream;
begin
  Result := '';
  if not FileExists(F) then Exit;
  s := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, s.Size);
    if s.Size > 0 then s.ReadBuffer(Result[1], s.Size);
  finally
    s.Free;
  end;
end;

procedure ScriviTutto(const F, S: string);
var o: TFileStream;
begin
  o := TFileStream.Create(F, fmCreate);
  try
    if S <> '' then o.WriteBuffer(S[1], Length(S));
  finally
    o.Free;
  end;
end;

function AmbienteDi(const AVer: string): string;
begin
  Result := Dati + 'travaso/ambiente';
  if AVer <> '' then Result := Dati + 'travaso/ambienti/' + AVer;
end;

function CartellaSchede: string;
begin
  Result := Dati + 'travaso/programmi/';
end;

function LeggiIni(const F, S, K: string): string;
begin
  Result := '';
  if not FileExists(F) then Exit;
  with TIniFile.Create(F) do
  try Result := ReadString(S, K, ''); finally Free; end;
end;

procedure ScriviIniIn(const F, S, K, V: string);
begin
  with TIniFile.Create(F) do
  try WriteString(S, K, V); finally Free; end;
end;

{$IFDEF DARWIN}
{ Sul Mac un segnale puo' far cadere il server di Wine, e con lui gli altri
  programmi aperti nello stesso ambiente: si chiude passando da Wine. }
procedure ChiudiConWine(APid: Integer; const ANome: string);
var w, d: string; p: TProcess; k: Integer;
begin
  w := FileProcesso(APid);
  k := Pos('/lib/wine/', w);
  d := Variabile(APid, 'WINEPREFIX');
  if (k = 0) or (d = '') or not EndsText('.exe', ANome) then Exit;
  w := Copy(w, 1, k) + 'bin/wine';
  if not FileExists(w) then Exit;
  p := TProcess.Create(nil);
  try
    p.Executable := '/bin/sh';
    p.Parameters.Add('-c');
    p.Parameters.Add('WINEPREFIX="$1" WINEDEBUG=-all WINEDLLOVERRIDES=winemenubuilder.exe=d ' +
      'exec "$0" taskkill /f /im "$2" >/dev/null 2>&1 </dev/null');
    p.Parameters.Add(w);
    p.Parameters.Add(d);
    p.Parameters.Add(ANome);
    p.Execute;
    for k := 1 to 80 do
    begin
      if not p.Running then Break;
      Sleep(100);
    end;
    if p.Running then p.Terminate(1);
  finally
    p.Free;
  end;
end;
{$ENDIF}

procedure ChiudiProgramma(const AId: string);
const Servizi: array[0..11] of string = ('lsass.exe', 'tabtip.exe', 'wineserver', 'services.exe', 'explorer.exe',
  'winedevice.exe', 'plugplay.exe', 'svchost.exe', 'rpcss.exe', 'conhost.exe', 'start.exe', 'taskkill.exe');
var pid, giro: Integer; n, x: string; servizio: Boolean;
begin
  if AId = '' then Exit;
  for giro := 1 to 2 do            // il secondo giro per chi e' nato intanto
  begin
    {$IFDEF DARWIN}
    for pid in Processi do
    begin
      if (pid <= 1) or (pid = fpGetPid) or not HaId(pid, AId) then Continue;
      n := NomeProcesso(pid);
      servizio := False;
      for x in Servizi do if StartsStr(x, n) then servizio := True;
      if not servizio then ChiudiConWine(pid, n);
    end;
    Sleep(200);
    {$ENDIF}
    for pid in Processi do
    begin
      if (pid <= 1) or (pid = fpGetPid) or not HaId(pid, AId) then Continue;
      n := NomeProcesso(pid);
      servizio := False;
      for x in Servizi do if StartsStr(x, n) then servizio := True;
      { La "scatola" di umu si chiude da sola, e puo' tenere i servizi di un altro gioco. }
      if not servizio and DiUmu(LowerCase(StringReplace(RigaComando(pid), '\', '/', [rfReplaceAll]))) then servizio := True;
      if not servizio then fpKill(pid, SIGKILL);
    end;
    Sleep(200);
  end;
end;

{ Un pezzo di umu-launcher: sulla sua riga ha il nome del gioco, ma resta finche'
  e' aperto l'ultimo programma. ARiga e' minuscola e con le barre di Linux. }
function DiUmu(const ARiga: string): Boolean;
begin
  Result := Pos('/umu-run ', ARiga) + Pos('srt-bwrap ', ARiga) + Pos('/pv-adverb ', ARiga) +
    Pos('/proton/proton ', ARiga) + Pos('/umu.exe ', ARiga) + Pos('/umu/steamrt4/', ARiga) +
    Pos('/xalia/xalia.exe', ARiga) > 0;
end;

function PezziAccesi(const P: TProgramma; ASoloLui: Boolean = False): TProcessi;
var pid: Integer; id, r, exe: string;
begin
  Result := nil;
  id := ExtractFileName(ExcludeTrailingPathDelimiter(P.Dir));
  if (id = '') or P.AppImage or P.Sito or (P.Flatpak <> '') or (P.Pacchetto <> '') then Exit;
  exe := LowerCase(ExtractFileName(P.Exe));
  for pid in Processi do
  begin
    if (pid <= 1) or (pid = fpGetPid) or not HaId(pid, id) then Continue;
    r := LowerCase(StringReplace(RigaComando(pid), '\', '/', [rfReplaceAll]));
    { Quello che ha aperto lui ma non e' suo (il browser, per un link) no, e
      nemmeno i pezzi di Wine. }
    if (Pos('.exe', r) = 0) or (Pos(':/windows/', r) = 2) or DiUmu(r) then Continue;
    { I pezzi di servizio dei programmi fatti come Chrome (--type=...) possono
      restare quando il programma non c'e' piu'. }
    if ASoloLui and ((exe = '') or (Pos(exe, r) = 0) or (Pos(' --type=', r) > 0)) then Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := pid;
  end;
end;

function FileRicette: string;
begin
  Result := Dati + 'travaso/ricette.txt';
end;

function FileDaProvare: string;
begin
  Result := Dati + 'travaso/da-provare.txt';
end;

function FileRicetteMie: string;
begin
  Result := Dati + 'travaso/ricette-mie.txt';
end;

function MieRicette: string;
begin
  Result := '';
  if FileExists(FileRicetteMie) then Result := LeggiTutto(FileRicetteMie);
end;

function CercaSulWeb: string;
begin
  Result := LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'web');
end;

procedure MettiCercaSulWeb(const S: string);
begin
  ScriviIniIn(Dati + 'travaso/travaso.ini', 'travaso', 'web', S);
end;

procedure CaricaRicette;
var s: string;

  function Se(const F: string): string;
  begin
    Result := '';
    if FileExists(F) then Result := LeggiTutto(F);
  end;

begin
  UsaElenco(Se(FileRicette), s, Se(FileDaProvare), MieRicette);
end;

function InCorso(const P: TProgramma): Boolean;
var t, id: string;
begin
  if P.AppImage or P.Sito or (P.Flatpak <> '') or (P.Pacchetto <> '') then Exit(False);
  id := ExtractFileName(ExcludeTrailingPathDelimiter(P.Dir));
  Result := (PezziAccesi(P, True) <> nil) or (FinestraDi(id, t) <> efNessuna) or (StatoDesktop(id) > 0);
end;

function SoloResti(const P: TProgramma): Boolean;
var t: string;
begin
  Result := (PezziAccesi(P, True) = nil) and
    (FinestraDi(ExtractFileName(ExcludeTrailingPathDelimiter(P.Dir)), t) = efNessuna);
end;

procedure ForzaChiusura(const P: TProgramma);
var giro, pid: Integer; id: string;
begin
  id := ExtractFileName(ExcludeTrailingPathDelimiter(P.Dir));
  {$IFDEF DARWIN}
  for pid in Processi do             // se no lo riaprirebbe
    if (pid > 1) and (pid <> fpGetPid) and HaId(pid, id) and EndsStr(' --riapri', RigaComando(pid)) then
      fpKill(pid, SIGKILL);
  {$ENDIF}
  for giro := 1 to 3 do            // piu' giri per chi e' nato intanto
  begin
    for pid in PezziAccesi(P) do
      {$IFDEF DARWIN}
      if giro = 1 then ChiudiConWine(pid, NomeProcesso(pid)) else
      {$ENDIF}
      fpKill(pid, SIGKILL);
    Sleep(200);
  end;
  { La finestra a parte si chiude da sola quando resta vuota: se no, la si
    chiude. Se dentro c'e' un altro programma, resta. }
  for giro := 1 to 15 do
  begin
    if StatoDesktop(id) <> 1 then Exit;
    Sleep(200);
  end;
  for pid in Processi do
    if (pid > 1) and HaId(pid, id) and (Pos('explorer.exe', LowerCase(RigaComando(pid))) > 0) and
      (Pos('/desktop', LowerCase(RigaComando(pid))) > 0) then fpKill(pid, SIGKILL);
end;

{$IFDEF DARWIN}
{ CapCut (10.1, Wine 11.0) ha due guai a ogni avvio:
  - la prima volta scarica le sue impostazioni dal server; dalla seconda le trova
    in settings_json e si blocca in Wine prima di aprire la finestra. Senza quel
    file parte, e se lo riscarica. Si mette da parte, non si cancella. Dentro non
    c'e' niente dell'utente: progetti e preferenze stanno altrove;
  - ogni tanto cade da solo nei primi secondi: ci pensa RiapriSeCade.
  Se CapCut e' gia' aperto non si tocca niente. }
procedure PrimaDiAprire(const APrefix: string);
const Dove = '/AppData/Local/CapCut/User Data/MMKV/settings_json';
var r: TSearchRec; f, id: string; pid: Integer; trovati: TStringList; p: TProcess;
begin
  trovati := TStringList.Create;
  try
    if FindFirst(APrefix + '/drive_c/users/*', faDirectory, r) = 0 then
    begin
      repeat
        f := APrefix + '/drive_c/users/' + r.Name + Dove;
        if (r.Name <> '.') and (r.Name <> '..') and FileExists(f) then trovati.Add(f);
      until FindNext(r) <> 0;
      FindClose(r);
    end;
    id := GetEnvironmentVariable('TRAVASO_ID');
    if (id <> '') and not SameText(ExtractFileName(LeggiIni(CartellaSchede + id + '/travaso.ini',
      'programma', 'exe')), 'CapCut.exe') then id := '';
    { Con un Wine piu' recente non si blocca: le impostazioni restano. }
    if VersioneDi(APrefix) <> WinePrincipale then trovati.Clear;
    if (trovati.Count = 0) and (id = '') then Exit;
    for pid in Processi do
      if (pid > 1) and (Pos('capcut.exe', LowerCase(RigaComando(pid))) > 0) and
        (Variabile(pid, 'WINEPREFIX') = APrefix) then Exit;
    for f in trovati do
    begin
      fpRename(f, f + '.travaso');
      fpRename(f + '.crc', f + '.crc.travaso');
    end;
  finally
    trovati.Free;
  end;
  if (id = '') or (StrToIntDef(GetEnvironmentVariable('TRAVASO_RIAPERTO'), 0) >= 4) then Exit;
  p := TProcess.Create(nil);
  try
    p.Executable := '/bin/sh';
    p.Parameters.Add('-c');
    p.Parameters.Add('"$0" --riapri >/dev/null 2>&1 </dev/null &');
    p.Parameters.Add(ParamStr(0));
    p.Options := [poWaitOnExit];
    try
      p.Execute;
    except
      on E: EProcess do ;            // senza, si apre come prima
    end;
  finally
    p.Free;
  end;
end;

{ CapCut parte, e il suo processo sparisce entro pochi secondi senza una finestra:
  si riapre, al massimo 4 volte. Dopo Secondi e' una chiusura dell'utente. Chi
  chiude il programma da Travaso ferma anche questo processo (ha lo stesso
  TRAVASO_ID). }
procedure RiapriSeCade;
const Secondi = 9;
var p: TProgramma; q: TProcess; d: string; inizio, primo: QWord; assente, i: Integer;
begin
  d := GetEnvironmentVariable('TRAVASO_ID');
  if d = '' then Exit;
  p := Default(TProgramma);
  p.Dir := CartellaSchede + d;
  p.Exe := LeggiIni(p.Dir + '/travaso.ini', 'programma', 'exe');
  inizio := GetTickCount64;
  primo := 0;
  assente := 0;
  repeat
    Sleep(400);
    if PezziAccesi(p, True) <> nil then
    begin
      if primo = 0 then primo := GetTickCount64;
      assente := 0;
    end
    else Inc(assente);
    if primo = 0 then
    begin
      if GetTickCount64 - inizio > 40000 then Exit;
    end
    else if assente >= 2 then Break
    else if GetTickCount64 - primo > Secondi * 1000 then Exit;
  until False;
  if not FileExists(p.Dir + '/avvia.sh') then Exit;
  q := TProcess.Create(nil);
  try
    q.Executable := '/bin/sh';
    q.Parameters.Add('-c');
    q.Parameters.Add('"$0" >/dev/null 2>&1 </dev/null &');
    q.Parameters.Add(p.Dir + '/avvia.sh');
    for i := 1 to GetEnvironmentVariableCount do
      if not StartsStr('TRAVASO_RIAPERTO=', GetEnvironmentString(i)) then q.Environment.Add(GetEnvironmentString(i));
    q.Environment.Add('TRAVASO_RIAPERTO=' + IntToStr(StrToIntDef(GetEnvironmentVariable('TRAVASO_RIAPERTO'), 0) + 1));
    q.Options := [poWaitOnExit];
    q.Execute;
  finally
    q.Free;
  end;
end;
{$ENDIF}

function HaDesktop(const APrefix, AExe: string): Boolean;
begin
  Result := (AExe <> '') and (Pos('\\appdefaults\\' + LowerCase(ExtractFileName(AExe)) + '\\explorer]',
    LowerCase(LeggiTutto(APrefix + '/user.reg'))) > 0);
end;

procedure VegliaDesktop(const ADir: string);
var p, q: TProgramma; id: string; vuoto, assente: Integer; visto, desktop: Boolean;
begin
  p := Default(TProgramma);
  for q in Programmi do if ExcludeTrailingPathDelimiter(q.Dir) = ExcludeTrailingPathDelimiter(ADir) then p := q;
  if p.Dir = '' then Exit;
  id := ExtractFileName(ExcludeTrailingPathDelimiter(p.Dir));
  vuoto := 0; assente := 0; visto := False; desktop := False;
  repeat
    Sleep(2000);
    case StatoDesktop(id) of
      0: begin
           Inc(assente);
           if (desktop and (assente > 5)) or (assente > 60) then Exit;
         end;
      2: begin visto := True; desktop := True; vuoto := 0; assente := 0; end;
      1: begin
           desktop := True;
           assente := 0;
           if PezziAccesi(p, True) <> nil then vuoto := 0 else Inc(vuoto);
           { Senza averlo mai visto aperto si aspetta di piu': un lanciatore puo'
             finire prima che il programma vero apra la sua finestra. }
           if (visto and (vuoto >= 4)) or (vuoto >= 60) then begin ForzaChiusura(p); Exit; end;
         end;
    end;
  until False;
end;

procedure Disinstallabili(const AWine, APrefix: string; L: TStrings);
var o: string; r: string; t: TStringList;
begin
  L.Clear;
  { Wine scrive questo elenco su stderr. }
  if not RunCommand('/bin/sh', ['-c', 'WINEPREFIX=' + Quota(APrefix) +
    ' WINEDEBUG=-all WINEDLLOVERRIDES=winemenubuilder.exe=d ' + Quota(AWine) +
    ' uninstaller --list </dev/null 2>&1'], o) then Exit;
  t := TStringList.Create;
  try
    t.Text := o;
    for r in t do if Pos('|||', r) > 1 then L.Add(Trim(r));
  finally
    t.Free;
  end;
end;

function Condiviso(const ARiga: string): Boolean;
const Parole: array[0..7] of string = ('visual c++', 'wine mono', 'wine gecko', '.net ',
  'directx', 'webview', 'windows desktop runtime', 'xna framework');
var s: string;
begin
  Result := False;
  for s in Parole do if Pos(s, LowerCase(ARiga)) > 0 then Exit(True);
end;

function LeggiProcTesto(const F: string): string;
begin
  Result := LeggiProc(F);
end;

procedure AdattaComando(var AProg: string; AArgs: TStrings);
{$IFDEF DARWIN}
var i: Integer; nuovi: Boolean;
begin
  for i := 0 to AArgs.Count - 1 do
    if AArgs[i] = '--one-file-system' then AArgs[i] := '-x';
  if AProg = 'cp' then
  begin
    nuovi := AArgs.IndexOf('-u') >= 0;
    for i := AArgs.Count - 1 downto 0 do
      if (AArgs[i] = '-u') or (AArgs[i] = '--reflink=auto') or (AArgs[i] = '--no-preserve=mode') then AArgs.Delete(i)
      else if AArgs[i] = '--remove-destination' then AArgs[i] := '-f';
    { Solo i file piu' nuovi: qui cp non lo sa fare. }
    if nuovi then
    begin
      AProg := '/usr/bin/rsync';
      AArgs.Insert(0, '-u');
    end
    { Sullo stesso disco la copia non occupa altro spazio. }
    else AArgs.Insert(0, '-c');
  end
  else if (AProg = 'timeout') and (Trova('timeout') = '') then
  begin
    AProg := '/usr/bin/perl';
    AArgs.Insert(0, 'alarm shift; exec @ARGV');
    AArgs.Insert(0, '-e');
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

function CartellaComune(const ADir: string): Boolean;
const Nomi: array[0..11] of string = ('downloads', 'scaricati', 'desktop', 'scrivania',
  'documents', 'documenti', 'music', 'musica', 'pictures', 'immagini', 'videos', 'video');
var d, h, s: string; l: TStringList;
begin
  d := ExcludeTrailingPathDelimiter(ADir);
  h := GetEnvironmentVariable('HOME');
  if (d = '') or (d = h) or (d = '/tmp') or (Pos(d + '/', h + '/') = 1) then Exit(True);
  if MatchText(ExtractFileName(d), Nomi) then Exit(True);
  { Radice di chiavette e dischi esterni. }
  if (StartsStr('/media/', d) or StartsStr('/mnt/', d) or StartsStr('/run/media/', d))
    and (FileExists(d) or DirectoryExists(d)) and (WordCount(d, ['/']) <= 4) then Exit(True);
  Result := False;
  s := h + '/.config/user-dirs.dirs';
  if not FileExists(s) then Exit;
  l := TStringList.Create;
  try
    l.LoadFromFile(s);
    for s in l do
      if Pos('="', s) > 0 then
        if StringReplace(ExtractWord(2, s, ['"']), '$HOME', h, []) = d then Exit(True);
  finally
    l.Free;
  end;
end;

function Programmi: TProgrammi;
var sr: TSearchRec; b: string; i: TIniFile; n, k: Integer; t: TProgramma;
begin
  Result := nil;
  b := CartellaSchede;
  if FindFirst(b + '*', faDirectory, sr) = 0 then
  repeat
    if (sr.Name[1] = '.') or not FileExists(b + sr.Name + '/travaso.ini') then Continue;
    i := TIniFile.Create(b + sr.Name + '/travaso.ini');
    try
      n := Length(Result);
      SetLength(Result, n + 1);
      Result[n].Dir := b + sr.Name;
      Result[n].Nome := i.ReadString('programma', 'nome', sr.Name);
      Result[n].Origine := i.ReadString('programma', 'origine', '');
      Result[n].Completo := i.ReadString('programma', 'completo', '') = '1';
      Result[n].Cartella := i.ReadString('programma', 'cartella', '');
      Result[n].Wine := VersioneLetta(i.ReadString('programma', 'wine', ''));
      Result[n].Exe := i.ReadString('programma', 'exe', '');
      Result[n].Disinstalla := i.ReadString('programma', 'disinstalla', '');
      Result[n].Flatpak := i.ReadString('programma', 'flatpak', '');
      Result[n].Pacchetto := i.ReadString('programma', 'pacchetto', '');
      Result[n].Sito := i.ReadString('programma', 'tipo', '') = 'sito';
      Result[n].AppImage := i.ReadString('programma', 'tipo', '') = 'appimage';
      Result[n].Icona := '';
      if FileExists(b + sr.Name + '/icona.png') then Result[n].Icona := b + sr.Name + '/icona.png';
    finally
      i.Free;
    end;
  until FindNext(sr) <> 0;
  FindClose(sr);
  for n := 1 to High(Result) do
    for k := n downto 1 do
      if CompareText(Result[k].Nome, Result[k - 1].Nome) < 0 then
      begin
        t := Result[k]; Result[k] := Result[k - 1]; Result[k - 1] := t;
      end;
end;

procedure FileSalvati(const P: TProgramma; L: TStrings);
var da: Int64;

  procedure Guarda(const D: string; Prof: Integer);
  var r: TSearchRec;
  begin
    if (Prof > 12) or (L.Count > 5000) then Exit;
    if FindFirst(D + '*', faAnyFile or faSymLink, r) = 0 then
    repeat
      if (r.Name = '.') or (r.Name = '..') or ((r.Attr and faSymLink) <> 0) then Continue;
      if (r.Attr and faDirectory) <> 0 then Guarda(D + r.Name + '/', Prof + 1)
      { Solo i file nuovi che non sono impostazioni o registri. }
      else if (r.Time > da) and not MatchText(ExtractFileExt(r.Name),
        ['.ini', '.cfg', '.conf', '.log', '.tmp', '.lock']) then L.Add(D + r.Name);
    until FindNext(r) <> 0;
    FindClose(r);
  end;

begin
  da := StrToInt64Def(LeggiIni(P.Dir + '/travaso.ini', 'programma', 'copiato'), 0);
  if (da > 0) and (P.Cartella <> '') then Guarda(P.Cartella + '/', 0);
end;

{ Solo le schede dei programmi e le copie fatte da Travaso. }
function Nostra(const ADir: string): Boolean;
var n, su: string;
begin
  n := ExtractFileName(ADir);
  su := ExtractFilePath(ADir);
  Result := (n <> '') and (n[1] <> '.') and
    ((su = CartellaSchede) or (su = AmbienteDi('') + '/drive_c/Travaso/') or
    (StartsStr(Dati + 'travaso/ambienti/', su) and EndsStr('/drive_c/Travaso/', su) and
      (WordCount(Copy(su, Length(Dati + 'travaso/ambienti/') + 1, MaxInt), ['/']) = 3)) or
    { Gli installatori presi dal catalogo. }
    (su = Cache + 'scaricati/') or ((su = Cache) and (n = 'scaricati')) or
    { L'ambiente di un solo programma, e la copia che contiene. }
    (StartsStr(CartellaSchede, su) and ((((n = 'ambiente') or (n = 'ambiente.prima')) and
      (WordCount(Copy(su, Length(CartellaSchede) + 1, MaxInt), ['/']) = 1)) or
      (EndsStr('/ambiente/drive_c/Travaso/', su) and
      (WordCount(Copy(su, Length(CartellaSchede) + 1, MaxInt), ['/']) = 4)))));
end;

function Lancia(const AProg: string; const AArgs: array of string): Boolean;
var p: TProcess; s: string;
begin
  p := TProcess.Create(nil);
  try
    for s in AArgs do p.Parameters.Add(s);
    s := AProg;
    AdattaComando(s, p.Parameters);
    p.Executable := s;
    p.Options := [poWaitOnExit];
    try
      p.Execute;
      Result := p.ExitStatus = 0;
    except
      on E: EProcess do Result := False;
    end;
  finally
    p.Free;
  end;
end;

function NelComune(const P: TProgramma): string;
begin
  Result := StringReplace(P.Exe, P.Dir + '/ambiente/', AmbienteDi(P.Wine) + '/', []);
end;

{ Wine lo conosce ancora? L'elenco puo' mancare se Wine non risponde: allora
  decide il registro su disco. }
function Registrato(const ACodice, AAmbiente: string; AElenco: TStrings): Boolean;
var r, c: string;
begin
  c := LowerCase(ACodice);
  for r in AElenco do if StartsStr(c + '|||', LowerCase(r)) then Exit(True);
  c := LowerCase('\\Uninstall\\' + ACodice + ']');
  Result := (Pos(c, LowerCase(LeggiProc(AAmbiente + '/system.reg'))) > 0) or
    (Pos(c, LowerCase(LeggiProc(AAmbiente + '/user.reg'))) > 0);
end;

procedure Disinstalla(const P: TProgramma; AAttesa: TAttesa);
var pr: TProcess; i, k: Integer; e: string; elenco: TStringList; vesti: Boolean;
begin
  e := NelComune(P);
  if TrovaWine(P.Wine) = '' then Exit;
  vesti := True;
  elenco := TStringList.Create;
  try
    Disinstallabili(TrovaWine(P.Wine), AmbienteDi(P.Wine), elenco);
    for i := 1 to WordCount(P.Disinstalla, ['|']) do
    begin
      { Gia' tolto: chiederlo di nuovo mostrerebbe solo un errore di Wine. }
      if not Registrato(ExtractWord(i, P.Disinstalla, ['|']), AmbienteDi(P.Wine), elenco) then Continue;
      if vesti then Lancia(ParamStr(0), ['--aspetto', AmbienteDi(P.Wine)]);
      vesti := False;
      pr := TProcess.Create(nil);
      try
        pr.Executable := '/usr/bin/env';
        pr.Parameters.Add('WINEPREFIX=' + AmbienteDi(P.Wine));
        pr.Parameters.Add('WINEDEBUG=-all');
        pr.Parameters.Add('WINEDLLOVERRIDES=winemenubuilder.exe=d');
        pr.Parameters.Add(TrovaWine(P.Wine));
        pr.Parameters.Add('uninstaller');
        pr.Parameters.Add('--remove');
        pr.Parameters.Add(ExtractWord(i, P.Disinstalla, ['|']));
        pr.Execute;
        while pr.Running do
        begin
          Sleep(50);
          AAttesa();
        end;
      finally
        pr.Free;
      end;
    end;
  finally
    elenco.Free;
  end;
  { Alcuni disinstallatori finiscono il lavoro da una copia di se stessi. }
  for k := 1 to 100 do
  begin
    if not FileExists(e) then Break;
    Sleep(50);
    AAttesa();
  end;
end;

function Cestina(const F: string): Boolean;
begin
  {$IFDEF DARWIN}
  Result := FileExists('/usr/bin/trash') and Lancia('/usr/bin/trash', [F]);
  {$ELSE}
  Result := (Trova('gio') <> '') and Lancia(Trova('gio'), ['trash', '--', F]);
  {$ENDIF}
end;

function NelCestino(const ADir: string): Boolean;
begin
  Result := Nostra(ADir) and Cestina(ADir) and not DirectoryExists(ADir);
end;

function EliminaPerSempre(const ADir: string): Boolean;
begin
  { rm non segue i collegamenti: Documenti dell'utente e disco Z: restano. }
  Result := Nostra(ADir) and Lancia('/bin/rm', ['-rf', '--one-file-system', '--', ADir]);
end;

function IdMenu(const ADir: string): string;
begin
  Result := 'travaso-' + ExtractFileName(ADir);
end;

function CartellaComandi: string;
begin
  Result := GetUserDir + '.local/bin/';
end;

function CreaComando(const ADir: string): string;
var n, avvia: string;
begin
  avvia := ExcludeTrailingPathDelimiter(ADir) + '/avvia.sh';
  for n in SplitString(ExtractFileName(ADir) + '|' + ExtractFileName(ADir) + '-windows', '|') do
  begin
    if fpReadLink(CartellaComandi + n) = avvia then Exit(n);
    { Mai coprire un comando che c'e' gia'. }
    if (Trova(n) <> '') or (fpReadLink(CartellaComandi + n) <> '') or
      FileExists(CartellaComandi + n) then Continue;
    ForceDirectories(CartellaComandi);
    if fpSymlink(PChar(avvia), PChar(CartellaComandi + n)) = 0 then Exit(n);
  end;
  Result := '';
end;

procedure TogliComando(const ADir: string);
var n: string;
begin
  for n in SplitString(ExtractFileName(ADir) + '|' + ExtractFileName(ADir) + '-windows', '|') do
    if fpReadLink(CartellaComandi + n) = ExcludeTrailingPathDelimiter(ADir) + '/avvia.sh' then
      fpUnlink(CartellaComandi + n);
end;

function DirPronta(const F: string): string;
var p: TProgramma;
begin
  Result := '';
  for p in Programmi do
    if p.Completo and FileExists(p.Exe) and
      ((p.Exe = F) or
       ((p.Cartella <> '') or p.AppImage or p.Sito or (p.Flatpak <> '') or (p.Pacchetto <> '')) and
       (p.Origine = F) and (FileAge(F) <= FileAge(p.Dir + '/avvia.sh'))) then Exit(p.Dir);
end;

function PosFile: Integer;
begin
  Result := 1;
  if ParamStr(1) = '--qui' then Result := 2;
end;

const
  ConfDiretti = '/etc/binfmt.d/travaso.conf';
  RegoleDiretti = '/proc/sys/fs/binfmt_misc/travaso';
  { Il percorso di Travaso cambia da utente a utente: si legge al momento. }
  AccendiDiretti =
    'set -e'#10 +
    { Se non riesce, non lascia niente a meta'. }
    'trap ''[ -e ' + RegoleDiretti + ' ] || rm -rf ' + ConfDiretti + ' /usr/local/lib/travaso'' EXIT'#10 +
    'mkdir -p /usr/local/lib/travaso /etc/binfmt.d'#10 +
    'cat > /usr/local/lib/travaso/esegui <<''FINE'''#10 +
    '#!/bin/sh'#10 +
    'T=$(cat "${XDG_DATA_HOME:-$HOME/.local/share}/travaso/percorso" 2>/dev/null)'#10 +
    '[ -x "$T" ] || T=$(command -v travaso)'#10 +
    '[ -x "$T" ] && exec "$T" --qui "$@"'#10 +
    'echo "@MANCA@" >&2'#10 +
    'exit 126'#10 +
    'FINE'#10 +
    'chmod 755 /usr/local/lib/travaso/esegui'#10 +
    'R=:travaso:M::MZ::/usr/local/lib/travaso/esegui:'#10 +
    { Se nessuno l'ha mai usata, questa funzione del sistema e' spenta. }
    '[ -e /proc/sys/fs/binfmt_misc/register ] || { modprobe binfmt_misc 2>/dev/null || true; }'#10 +
    '[ -e /proc/sys/fs/binfmt_misc/register ] || mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc'#10 +
    'echo "$R" > ' + ConfDiretti + #10 +
    '[ ! -e ' + RegoleDiretti + ' ] || echo -1 > ' + RegoleDiretti + #10 +
    'echo "$R" > /proc/sys/fs/binfmt_misc/register'#10;
  SpegniDiretti =
    '[ ! -e ' + RegoleDiretti + ' ] || echo -1 > ' + RegoleDiretti + #10 +
    'rm -f ' + ConfDiretti + ' /usr/local/lib/travaso/esegui'#10 +
    'rmdir /usr/local/lib/travaso 2>/dev/null || true'#10;

function ExeDiretti: Boolean;
begin
  Result := FileExists(RegoleDiretti);
end;

function MettiExeDiretti(ASi: Boolean): Boolean;
begin
  if Trova('pkexec') <> '' then
    Lancia(Trova('pkexec'), ['/bin/sh', '-c', IfThen(ASi,
      StringReplace(AccendiDiretti, '@MANCA@', Tr('Travaso non si trova: aprilo una volta, poi riprova.'), []), SpegniDiretti)]);
  Result := ExeDiretti = ASi;
end;

function PerExec(const S: string): string;
var c: Char;
begin
  Result := '"';
  for c in S do
  begin
    if c in ['"', '`', '$', '\'] then Result := Result + '\\';
    if c = '%' then Result := Result + '%';
    Result := Result + c;
  end;
  Result := Result + '"';
end;

const
  DelPacchetto = '/usr/bin/travaso';

function IoStesso: string;
begin
  Result := GetEnvironmentVariable('APPIMAGE');
  if Result = '' then Result := ParamStr(0);
  Result := ExpandFileName(Result);
end;

function DalPacchetto: Boolean;
begin
  Result := {$IFDEF DARWIN}False{$ELSE}FileExists(DelPacchetto) and
    FileExists('/usr/share/applications/travaso.desktop'){$ENDIF};
end;

function TravasoStabile: string;
begin
  if DalPacchetto then Result := DelPacchetto else Result := IoStesso;
end;

{$IFNDEF DARWIN}
function CopiaDiProva: Boolean;
begin
  Result := DalPacchetto and (IoStesso <> DelPacchetto) and (IoStesso <> '/bin/travaso');
end;
{$ENDIF}

var
  Congedo: Boolean = False;     // il pacchetto se ne va: "Disinstalla" non avrebbe chi lo esegue

{ "Disinstalla" dice cosa succede davvero, e Cinnamon all'azione OpenTrash mette
  da solo l'icona del cestino. }
function Azioni(const AId, ANome: string): string;
var s: string;
begin
  if Congedo then Exit('');
  s := Tr('Disinstalla');
  if EndsStr(' (Windows)', ANome) then s := Tr('Disinstalla App Windows')
  else if EndsStr(' (AppImage)', ANome) then s := Tr('Disinstalla AppImage');
  Result := 'Actions=OpenTrash;'#10#10'[Desktop Action OpenTrash]'#10'Name=' + s + #10'Exec=' +
    PerExec(TravasoStabile) + ' --rimuovi ' + PerExec(Copy(AId, 9, MaxInt)) + #10;
end;

{ Una copia nella scheda: serve a rimettere la voce, se qualcuno la toglie. }
procedure SalvaVoce(const AId, ATesto: string);
var d: string;
begin
  ForceDirectories(Dati + 'applications');
  ScriviTutto(Dati + 'applications/' + AId + '.desktop', ATesto);
  d := CartellaSchede + Copy(AId, 9, MaxInt);
  if DirectoryExists(d) then ScriviTutto(d + '/voce.desktop', ATesto);
end;

procedure ScriviVoce(const AId, ANome, AExe, AIcona, AClasse, ACommento,
  ACategorie, AMime, AFile: string; ATerminale: Boolean);

  { Una riga per valore: niente a capo che aggiungano altre voci. }
  function R(const S: string): string;
  begin
    Result := StringReplace(StringReplace(S, #10, ' ', [rfReplaceAll]), #13, ' ', [rfReplaceAll]);
  end;

begin
  SalvaVoce(AId,
    '[Desktop Entry]'#10'Type=Application'#10'Name=' + R(ANome) +
    #10'Comment=' + R(ACommento) + #10'Exec=' + PerExec(AExe) + AFile +
    #10'Icon=' + AIcona + #10'Terminal=' + IfThen(ATerminale, 'true', 'false') +
    #10'Categories=' + R(ACategorie) + #10 +
    IfThen(AClasse <> '', 'StartupWMClass=' + R(AClasse) + #10) +
    IfThen(AMime <> '', 'MimeType=' + R(AMime) + #10) +
    Azioni(AId, ANome));
end;

procedure VoceMenu(const AId, ANome, AExe, AIcona, AClasse: string; ATerminale: Boolean);
begin
  { (Windows): nel menu si distingue dalla versione per Linux. }
  ScriviVoce(AId, ANome + ' (Windows)', AExe, AIcona, AClasse, Tr('Programma Windows preparato con Travaso'),
    'Utility;', '', ' %F', ATerminale);
end;

procedure VoceMenuApp(const AId, ANome, AExe, AIcona, AClasse, ACommento,
  ACategorie, AMime: string; ATerminale: Boolean);
begin
  ScriviVoce(AId, ANome, AExe, AIcona, AClasse, ACommento,
    IfThen(ACategorie <> '', ACategorie, 'Utility;'), AMime, ' %U', ATerminale);
  if (AMime <> '') and (Trova('update-desktop-database') <> '') then
    Lancia(Trova('update-desktop-database'), ['-q', Dati + 'applications']);
end;

function NomeTemporaneo: string;
begin
  Result := GetTempFileName(GetTempDir, 'travaso' + IntToStr(fpGetPid) + '-');
end;

procedure TogliTemporanea(const D: string);
begin
  if StartsStr(IncludeTrailingPathDelimiter(GetTempDir) + 'travaso', D) then
    Lancia('/bin/rm', ['-rf', '--one-file-system', '--', D]);
end;

function FileNelCestino(const F: string): Boolean;
begin
  Result := StartsStr(CartellaSchede, F) and Cestina(F);
end;

procedure TogliVoceMenu(const AId: string);
begin
  DeleteFile(Dati + 'applications/' + AId + '.desktop');
end;

function SenzaVoce(const P: TProgramma): Boolean;
begin
  Result := {$IFDEF DARWIN}False{$ELSE}P.Completo and (P.Flatpak = '') and (P.Pacchetto = '') and
    FileExists(P.Dir + '/avvia.sh') and
    not FileExists(Dati + 'applications/' + IdMenu(P.Dir) + '.desktop'){$ENDIF};
end;

procedure RimettiVoce(const P: TProgramma);
var t, ico: string;
begin
  t := LeggiTutto(P.Dir + '/voce.desktop');
  if t <> '' then begin SalvaVoce(IdMenu(P.Dir), t); Exit; end;
  ico := P.Icona;
  if P.AppImage or P.Sito then
  begin
    if ico = '' then ico := 'application-x-executable';
    VoceMenuApp(IdMenu(P.Dir), P.Nome + IfThen(P.AppImage, ' (AppImage)'), P.Dir + '/avvia.sh', ico,
      IfThen(P.Sito, IdMenu(P.Dir)), Tr('Preparato con Travaso'), '', '', False);
  end
  else
    VoceMenu(IdMenu(P.Dir), P.Nome, P.Dir + '/avvia.sh', IfThen(ico <> '', ico, 'wine'),
      LowerCase(ExtractFileName(P.Exe)), False);
end;

{ I programmi preparati da un'altra copia di Travaso continuano a chiamare lei. }
procedure AggiornaAvvio(const P: TProgramma);
var f, t, v: string; i, k: Integer; s: stat;
begin
  f := P.Dir + '/avvia.sh';
  t := LeggiTutto(f);
  i := Pos('[ -x ''', t);
  if i = 0 then Exit;
  k := PosEx(' ] && ', t, i);
  if k = 0 then Exit;
  v := Copy(t, i + 5, k - i - 5);
  if (v = Quota(TravasoStabile)) or not EndsStr('/travaso''', v) or (Pos(#10, v) > 0) or
    (Pos(v + ' --aspetto ', t) = 0) then Exit;
  { Accanto e poi al suo posto: il programma potrebbe partire proprio adesso. }
  ScriviTutto(f + '.nuovo', StringReplace(t, v, Quota(TravasoStabile), [rfReplaceAll]));
  if fpStat(f, s) = 0 then fpChmod(f + '.nuovo', s.st_mode and &777) else fpChmod(f + '.nuovo', &755);
  fpRename(f + '.nuovo', f);
end;

procedure AggiornaVoci;
var p: TProgramma; f, t, n, u: string; i, k, a: Integer;
begin
  for p in Programmi do
  begin
    if not Congedo then AggiornaAvvio(p);
    f := Dati + 'applications/' + IdMenu(p.Dir) + '.desktop';
    if not p.Completo or not FileExists(f) then Continue;
    t := LeggiTutto(f);
    i := Pos(#10'Name=', t);
    k := PosEx(#10, t, i + 1);
    if (i = 0) or (k = 0) then Continue;
    { Senza azioni: il pacchetto era stato tolto, e adesso e' tornato. }
    if not EndsStr(#10, t) then t := t + #10;
    a := Pos(#10'Actions=', t);
    if a = 0 then a := Length(t);
    n := Copy(t, i + 6, k - i - 6);
    u := n;
    if p.AppImage and not EndsStr(' (AppImage)', n) then u := n + ' (AppImage)';
    u := Copy(t, 1, i + 5) + u + Copy(t, k, a - k + 1) +
      Azioni(IdMenu(p.Dir), u);
    if (u <> t) or not FileExists(p.Dir + '/voce.desktop') then SalvaVoce(IdMenu(p.Dir), u);
  end;
end;

{$IFNDEF DARWIN}
{ La voce AVoce (il testo) apre proprio quel file? ASolo: soltanto quello, senza
  argomenti suoi; una voce con argomenti l'ha voluta qualcuno. }
function VoceApre(const AVoce, AExe: string; ASolo: Boolean): Boolean;
var riga, r, prima, dopo, x: string; i: Integer; q: Char;
begin
  Result := False;
  for riga in SplitString(AVoce, #10) do
  begin
    r := Trim(riga);
    if StartsStr('[', r) and (r <> '[Desktop Entry]') then Exit;   // le azioni non contano
    if not StartsStr('Exec=', r) then Continue;
    r := Copy(r, 6, MaxInt);
    i := Pos(AExe, r);
    if i = 0 then Exit;
    prima := Trim(Copy(r, 1, i - 1));
    dopo := Copy(r, i + Length(AExe), MaxInt);
    { Fra virgolette, o seguito da uno spazio: "programma.AppImage.vecchio" e' un altro file. }
    if EndsStr('"', prima) or EndsStr('''', prima) then
    begin
      q := prima[Length(prima)];
      if not StartsStr(q, dopo) then Exit;
      Delete(prima, Length(prima), 1);
      Delete(dopo, 1, 1);
    end;
    if (dopo <> '') and not (dopo[1] in [' ', #9]) then Exit;
    if not ASolo then Exit(True);
    { Prima ci puo' stare solo "env NOME=valore", dopo solo il segnaposto dei file. }
    for x in SplitString(Trim(prima), ' ') do
      if (x <> '') and (x <> 'env') and (Pos('=', x) = 0) then Exit;
    Exit(MatchStr(Trim(dopo), ['', '%f', '%F', '%u', '%U']));
  end;
end;

procedure TogliVoci(const P: TProgramma; ATutte: Boolean);
var r: TSearchRec; d, n, t, c: string; l: TStringList;
begin
  if not P.AppImage or (P.Exe = '') then Exit;
  d := Dati + 'applications/';
  l := TStringList.Create;
  try
    if FindFirst(d + '*.desktop', faAnyFile, r) = 0 then
    begin
      repeat
        if ((r.Attr and faDirectory) = 0) and not StartsStr('travaso', r.Name) then l.Add(r.Name);
      until FindNext(r) <> 0;
      FindClose(r);
    end;
    for n in l do
    begin
      t := LeggiTutto(d + n);
      if not VoceApre(t, P.Exe, not ATutte) then Continue;
      { Quelle nascoste (Apri con...) nel menu non si vedono: non sono doppioni. }
      if not ATutte and (Pos(#10'NoDisplay=true', t) > 0) then Continue;
      { Prima la copia, poi si toglie. }
      c := P.Dir + '/doppione-' + n;
      ScriviTutto(c, t);
      if LeggiTutto(c) = t then DeleteFile(d + n);
    end;
  finally
    l.Free;
  end;
end;

procedure TogliDoppioni;
var p: TProgramma;
begin
  for p in Programmi do
    { Se la voce di Travaso non c'e', l'altra e' l'unica: resta. }
    if p.Completo and FileExists(Dati + 'applications/' + IdMenu(p.Dir) + '.desktop') then TogliVoci(p, False);
end;

procedure TogliAltreVoci(const P: TProgramma);
begin
  TogliVoci(P, True);
end;
{$ENDIF}

{ Installato dal pacchetto: menu, icona, comando e doppio clic li mette lui. }
function DiSistema: Boolean;
begin
  Result := StartsStr('/usr/', IoStesso) and FileExists('/usr/share/applications/travaso.desktop');
end;

function IconaTravaso: string;
const Icona = '/usr/share/icons/hicolor/256x256/apps/travaso.png';
begin
  if DiSistema and FileExists(Icona) then Exit(Icona);
  Result := Dati + 'icons/hicolor/256x256/apps/travaso.png';
end;

{ Il doppio clic su .exe e .msi apre Travaso, ma solo se oggi non li apre
  nessuno o un programma per archivi. Si fa una volta: poi decide l'utente. }
procedure DoppioClic;
const Tipi: array[0..5] of string = ('application/vnd.microsoft.portable-executable',
  'application/x-ms-dos-executable', 'application/x-msdownload', 'application/x-msdos-program',
  'application/x-msi', 'application/x-ms-installer');
var t, o: string;
begin
  if LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'doppioclic') = '1' then Exit;
  if (Trova('xdg-mime') = '') or (Trova('gio') = '') then Exit;
  for t in Tipi do
  begin
    if not RunCommand(Trova('xdg-mime'), ['query', 'default', t], o) then o := '';
    o := LowerCase(Trim(o));
    if (o = '') or (o = 'travaso.desktop') or (Pos('fileroller', o) + Pos('file-roller', o) + Pos('engrampa', o) +
      Pos('xarchiver', o) + Pos('ark.desktop', o) > 0) then
      Lancia(Trova('gio'), ['mime', t, 'travaso.desktop']);
  end;
  ForceDirectories(Dati + 'travaso');
  ScriviIniIn(Dati + 'travaso/travaso.ini', 'travaso', 'doppioclic', '1');
end;

{$IFDEF DARWIN}
{ Aggiunge in fondo, senza riscrivere il resto. }
procedure Accoda(const F, S: string);
var h: cint;
begin
  h := fpOpen(F, O_WRONLY or O_CREAT or O_APPEND, &644);
  if h < 0 then Exit;
  fpWrite(h, S[1], Length(S));
  fpClose(h);
end;

{ Il Terminale del Mac non cerca i comandi in ~/.local/bin: glielo si dice una
  volta sola, in fondo, cosi' i comandi che ci sono gia' vincono. }
procedure ComandiNelTerminale;
var f, n, t: string;
begin
  if LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'terminale') = '1' then Exit;
  t := '';
  for n in SplitString('.zprofile|.zshrc|.zshenv', '|') do t := t + LeggiTutto(GetUserDir + n);
  f := GetUserDir + '.zprofile';
  if Pos('.local/bin', t) = 0 then
  begin
    t := LeggiTutto(f);
    if (t = '') and FileExists(f) and (fpAccess(f, R_OK) <> 0) then Exit;   // non si legge: non si tocca
    if (t <> '') and not EndsStr(#10, t) then t := #10 else t := '';
    Accoda(f, t + '# Aggiunto da Travaso: i programmi installati si avviano scrivendo il nome.'#10 +
      'export PATH="$PATH:$HOME/.local/bin"'#10);
  end;
  ForceDirectories(Dati + 'travaso');
  ScriviIniIn(Dati + 'travaso/travaso.ini', 'travaso', 'terminale', '1');
end;
{$ENDIF}

function VocePerAvvio: string;
begin
  { TryExec: se Travaso viene disinstallato, il sistema salta questa voce. }
  Result := '[Desktop Entry]'#10'Type=Application'#10'Name=Travaso'#10 +
    'Comment=' + Tr('Avvisa quando arriva un programma in Scaricati') + #10'TryExec=' + IoStesso +
    #10'Exec=' + PerExec(IoStesso) + ' --nascosto'#10'Icon=' + IconaTravaso +
    #10'Terminal=false'#10'X-GNOME-Autostart-enabled=true'#10'X-GNOME-Autostart-Delay=5'#10;
end;

{$IFNDEF DARWIN}
{ Le scelte "si apre con Travaso" fatte nella cartella dell'utente. }
function TogliDoppioClic(const F: string): Boolean;
var t, riga, v, x, r: string; i: Integer;
begin
  Result := False;
  t := LeggiTutto(F);
  if Pos('travaso.desktop', t) = 0 then Exit;
  r := '';
  if EndsStr(#10, t) then Delete(t, Length(t), 1);
  for riga in SplitString(t, #10) do
  begin
    i := Pos('=', riga);
    if (i = 0) or (Pos('travaso.desktop', riga) < i) then begin r := r + riga + #10; Continue; end;
    v := '';
    for x in SplitString(Copy(riga, i + 1, MaxInt), ';') do
      if (x <> '') and (x <> 'travaso.desktop') then v := v + x + ';';
    if v <> '' then r := r + Copy(riga, 1, i) + v + #10;
  end;
  ScriviTutto(F + '.travaso', r);
  Result := fpRename(F + '.travaso', F) = 0;
end;

procedure CongedaTravaso(AAvvio: Boolean);
var f, s, c: string; tolto: Boolean;
begin
  if not DirectoryExists(Dati + 'travaso') then Exit;
  Congedo := True;
  AggiornaVoci;
  f := Dati + 'applications/travaso.desktop';
  if FileExists(f) then DeleteFile(f);
  f := CartellaComandi + 'travaso';
  s := fpReadLink(f);
  if (s <> '') and (ExtractFileName(s) = 'travaso') then fpUnlink(f);
  f := Dati + 'travaso/percorso';
  if FileExists(f) then DeleteFile(f);
  c := GetEnvironmentVariable('XDG_CONFIG_HOME');
  if c = '' then c := GetUserDir + '.config';
  tolto := TogliDoppioClic(c + '/mimeapps.list');
  if TogliDoppioClic(Dati + 'applications/mimeapps.list') then tolto := True;
  f := Dati + 'travaso/travaso.ini';
  { Se torna, riprende le abitudini di prima. }
  if tolto then ScriviIniIn(f, 'travaso', 'doppioclic', '0');
  if AAvvio then ScriviIniIn(f, 'travaso', 'avvio', '0');
end;
{$ENDIF}

procedure RegistraTravaso(const APng: string);
var f, me, s, ico: string;
begin
  {$IFDEF DARWIN} ComandiNelTerminale; {$ELSE}
  if CopiaDiProva then Exit;      // comanda quello del pacchetto
  AggiornaVoci;
  {$ENDIF}
  me := IoStesso;
  if LeggiTutto(Dati + 'travaso/percorso') <> me + #10 then
  begin
    ForceDirectories(Dati + 'travaso');
    ScriviTutto(Dati + 'travaso/percorso', me + #10);
  end;
  if DiSistema then
  begin
    { Una copia usata prima del pacchetto aveva messo le sue voci: coprirebbero
      quelle del pacchetto. Sono file scritti da questa stessa procedura. }
    f := Dati + 'applications/travaso.desktop';
    if FileExists(f) then DeleteFile(f);
    f := CartellaComandi + 'travaso';
    s := fpReadLink(f);
    if (s <> '') and (ExtractFileName(s) = 'travaso') then fpUnlink(f);
    DoppioClic;
    Exit;
  end;
  { "travaso programma.exe" da terminale. Il collegamento e' nostro: se Travaso
    si e' spostato, si aggiorna. }
  f := CartellaComandi + 'travaso';
  s := fpReadLink(f);
  if (s <> me) and ((s <> '') or (Trova('travaso') = '')) and
    ((s = '') or (ExtractFileName(s) = ExtractFileName(me)) or not FileExists(s)) then
  begin
    ForceDirectories(CartellaComandi);
    if s <> '' then fpUnlink(f);
    fpSymlink(PChar(me), PChar(f));
  end;
  ico := IconaTravaso;
  if FileExists(APng) and not FileExists(ico) then
  begin
    ForceDirectories(ExtractFilePath(ico));
    ScriviTutto(ico, LeggiTutto(APng));
  end;
  f := Dati + 'applications/travaso.desktop';
  s := '[Desktop Entry]'#10'Type=Application'#10'Name=Travaso'#10 +
    'Comment=' + Tr('Installa programmi Windows e AppImage') + #10'Exec=' + PerExec(me) + ' %f'#10 +
    'Icon=' + ico + #10'Terminal=false'#10'Categories=Utility;'#10'StartupWMClass=travaso'#10 +
    'MimeType=application/x-ms-dos-executable;application/x-msdownload;' +
    'application/vnd.microsoft.portable-executable;application/x-msi;' +
    'application/vnd.appimage;application/x-iso9660-appimage;'#10;
  if LeggiTutto(f) = s then begin DoppioClic; Exit; end;
  ForceDirectories(ExtractFilePath(f));
  ScriviTutto(f, s);
  { Compare in "Apri con". }
  if Trova('update-desktop-database') <> '' then
    Lancia(Trova('update-desktop-database'), ['-q', Dati + 'applications']);
  DoppioClic;
end;

end.
