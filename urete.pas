unit urete;
{ I programmi che stanno su un server (Linux). La cartella condivisa si collega al
  sistema con cifs, che passa al server i blocchi dei file: quella aperta dal
  gestore dei file no, e due persone sullo stesso archivio lo rovinerebbero.
  Diventa un disco con la stessa lettera su tutti i computer: la lettera e'
  scritta in un piccolo file nella condivisione. }

{$mode objfpc}{$H+}

interface

uses ulingua, Classes, SysUtils;

type
  TRete = record
    Server, Share: string;     // '' = il file non e' su un server
    Utente, Dominio, Porta: string;
    Radice: string;            // la cartella condivisa, come si vede adesso
    Pronta: Boolean;           // gia' collegata bene: la si usa cosi' com'e'
  end;
  { Quello che si chiede all'utente, una volta sola. }
  TDatiRete = record
    Server, Share: string;
    Utente, Password: string;  // l'utente puo' essere DOMINIO\nome
    Disco: Char;
    DiscoFisso: Boolean;       // l'ha gia' scelto un altro computer
    ChiediUtente: Boolean;
    Errore: string;            // perche' lo si richiede
  end;
  TEsitoRete = (erBene, erPassword, erServer, erCartella, erNo);

const
  DiscoSolito = 'W';

function ReteDi(const AFile: string): TRete;
{ La cartella contiene solo cose da installare o copiare, non un programma che
  lavora coi suoi file. }
function SoloDaCopiare(const AFile: string): Boolean;

{ Si puo' entrare e scrivere? AUtente '' = senza nome. }
function ProvaAccesso(const R: TRete; const AUtente, APassword: string): TEsitoRete;
{ Il collegamento stabile. Serve la password di amministratore. Rende dove sta. }
function PuntoDi(const R: TRete): string;
function Collega(const R: TRete; const AUtente, APassword, ALog: string): TEsitoRete;
function Collegata(const APunto: string): Boolean;
{ Toglie quello fatto da Collega; i file sul server non si toccano. }
function Scollega(const APunto: string): Boolean;

{ La lettera scritta nella condivisione, o #0. }
function DiscoScritto(const ARadice: string): Char;
{ La scrive se manca. Rende quella che vale: un altro puo' essere arrivato prima. }
function ScriviDisco(const ARadice: string; ADisco: Char): Char;
{ Il disco nell'ambiente di Wine. False se la lettera e' gia' di altro. }
function MettiDisco(const APrefix: string; ADisco: Char; const APunto: string; const R: TRete): Boolean;
procedure TogliDisco(const APrefix, APunto: string);
function InDisco(const AFile, APunto: string; ADisco: Char): string;

{ "travaso --rete scheda pid": prima di aprire il programma controlla il server,
  poi lo tiene d'occhio finche' il programma e' aperto. }
function ServerPronto(const AScheda: string; out ANome: string): Boolean;
procedure Veglia(const AScheda: string; APid: Integer);

implementation

uses Process, BaseUnix, Unix, StrUtils, usistema, usfondo, ufinestre;

const
  FileDisco = '.travaso.ini';
  Sotto = '/mnt/travaso/';

function Uscita(const AProg: string; const AArgs: array of string; out S: string): Integer;
begin
  S := '';
  if (AProg = '') or (RunCommandIndir('', AProg, AArgs, S, Result, [poStderrToOutPut]) <> 0) then
    if Result = 0 then Result := -1;
end;

function Decodifica(const S: string): string;
var i: Integer;
begin
  Result := '';
  i := 1;
  while i <= Length(S) do
  begin
    if (S[i] = '%') and (i + 2 <= Length(S)) and (StrToIntDef('$' + Copy(S, i + 1, 2), -1) >= 0) then
    begin
      Result := Result + Chr(StrToInt('$' + Copy(S, i + 1, 2)));
      Inc(i, 2);
    end
    else Result := Result + S[i];
    Inc(i);
  end;
end;

{ \040 e simili, come scrive il kernel. }
function DaMount(const S: string): string;
begin
  Result := StringsReplace(S, ['\040', '\011', '\134'], [' ', #9, '\'], [rfReplaceAll]);
end;

function ReteDi(const AFile: string): TRete;
var i, k: Integer; s, v, p, tipo, opz: string; l: TStringList;
begin
  Result := Default(TRete);
  { Aperta dal gestore dei file: .../gvfs/smb-share:server=x,share=y/... }
  i := Pos('/smb-share:', AFile);
  if i > 0 then
  begin
    k := PosEx('/', AFile, i + 1);
    if k = 0 then Exit;
    Result.Radice := Copy(AFile, 1, k - 1);
    s := Copy(AFile, i + 11, k - i - 11);
    for i := 1 to WordCount(s, [',']) do
    begin
      v := ExtractWord(i, s, [',']);
      p := Decodifica(Copy(v, Pos('=', v) + 1, MaxInt));
      case Copy(v, 1, Pos('=', v) - 1) of
        'server': Result.Server := p;
        'share': Result.Share := p;
        'user': Result.Utente := p;
        'domain': Result.Dominio := p;
        'port': Result.Porta := p;
      end;
    end;
    Exit;
  end;
  { Gia' collegata al sistema: si prende il collegamento piu' vicino al file. }
  l := TStringList.Create;
  try
    l.Text := LeggiProcTesto('/proc/self/mounts');
    k := 0;
    for s in l do
    begin
      p := DaMount(ExtractWord(2, s, [' ']));
      if (Length(p) < k) or not StartsStr(IncludeTrailingPathDelimiter(p), AFile) then Continue;
      k := Length(p);
      Result := Default(TRete);
      tipo := ExtractWord(3, s, [' ']);
      if (tipo <> 'cifs') and (tipo <> 'smb3') then Continue;
      v := DaMount(ExtractWord(1, s, [' ']));
      opz := ',' + ExtractWord(4, s, [' ']) + ',';
      Result.Server := ExtractWord(1, v, ['/', '\']);
      Result.Share := ExtractWord(2, v, ['/', '\']);
      Result.Radice := p;
      { Fatta da altri va bene solo se i blocchi arrivano al server e non si
        leggono dati vecchi (vedi Collega). Se no Travaso fa il suo collegamento. }
      Result.Pronta := (Pos(',nobrl,', opz) = 0) and (Pos(',cache=none,', opz) > 0) and
        ((Pos(',actimeo=0,', opz) > 0) or (Pos(',acregmax=0,', opz) > 0));
      i := Pos(',username=', opz);
      if i > 0 then Result.Utente := Copy(opz, i + 10, PosEx(',', opz, i + 1) - i - 10);
      i := Pos(',domain=', opz);
      if i > 0 then Result.Dominio := Copy(opz, i + 8, PosEx(',', opz, i + 1) - i - 8);
    end;
  finally
    l.Free;
  end;
end;

function SoloDaCopiare(const AFile: string): Boolean;
const Est: array[0..20] of string = ('.exe', '.msi', '.zip', '.rar', '.7z', '.iso', '.img', '.pdf',
  '.txt', '.doc', '.docx', '.jpg', '.png', '.deb', '.rpm', '.appimage', '.dmg', '.pkg', '.gz', '.xz', '.lnk');
var sr: TSearchRec; d: string;
begin
  d := ExtractFilePath(AFile);
  if CartellaComune(d) and not StartsStr(Sotto, d) then
    if Pos('/smb-share:', d) = 0 then Exit(True);
  Result := True;
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  repeat
    if (sr.Name[1] = '.') or MatchText(sr.Name, ['Thumbs.db', 'desktop.ini', '$RECYCLE.BIN']) then Continue;
    if (sr.Attr and faDirectory) <> 0 then Continue;
    Result := MatchText(ExtractFileExt(sr.Name), Est);
  until not Result or (FindNext(sr) <> 0);
  FindClose(sr);
end;

{ --- accesso --- }

{ Un nome da rete Windows che il resto di Linux non sa trovare. }
function Numero(const AServer: string): string;
var s, r: string; i: Integer;
begin
  Result := '';
  if Uscita(Trova('getent'), ['ahosts', AServer], s) = 0 then Exit;
  if Uscita(Trova('nmblookup'), [AServer], s) <> 0 then Exit;
  for i := 1 to WordCount(s, [#10]) do
  begin
    r := ExtractWord(i, s, [#10]);
    if Pos('<00>', r) > 0 then Exit(ExtractWord(1, r, [' ']));
  end;
end;

{ Nome e password in un file che legge solo l'utente: mai fra gli argomenti. }
function FileAccesso(const R: TRete; const AUtente, APassword: string): string;
var h: cint; t, u, d: string;
begin
  Result := GetEnvironmentVariable('XDG_RUNTIME_DIR');
  if Result = '' then Result := Dati + 'travaso';
  Result := Result + '/travaso-accesso-' + IntToStr(fpGetPid);
  u := AUtente;
  d := R.Dominio;
  if Pos('\', u) > 0 then
  begin
    d := Copy(u, 1, Pos('\', u) - 1);
    u := Copy(u, Pos('\', u) + 1, MaxInt);
  end;
  t := 'username=' + u + #10'password=' + APassword + #10;
  if d <> '' then t := t + 'domain=' + d + #10;
  fpUnlink(Result);
  h := fpOpen(Result, O_WRONLY or O_CREAT or O_EXCL, &600);
  if h < 0 then Exit('');
  fpWrite(h, t[1], Length(t));
  fpClose(h);
end;

function ProvaAccesso(const R: TRete; const AUtente, APassword: string): TEsitoRete;
var f, s, n: string; a: array of string;
begin
  if Trova('smbclient') = '' then Exit(erBene);     // lo dira' il collegamento
  a := ['//' + R.Server + '/' + R.Share, '-t', '15'];
  if R.Porta <> '' then a := Concat(a, ['-p', R.Porta]);
  f := '';
  if AUtente = '' then a := Concat(a, ['-N', '-U', 'guest%'])
  else begin
    f := FileAccesso(R, AUtente, APassword);
    a := Concat(a, ['-A', f]);
  end;
  { Scrive un file vuoto e lo toglie: sola lettura non basta a lavorarci. }
  n := '.travaso-prova-' + IntToStr(fpGetPid);
  a := Concat(a, ['-c', 'put /dev/null ' + n + '; rm ' + n]);
  Uscita('/usr/bin/env', Concat(['LC_ALL=C', Trova('smbclient')], a), s);
  if f <> '' then fpUnlink(f);
  if (Pos('LOGON_FAILURE', s) > 0) or (Pos('ACCOUNT_', s) > 0) or (Pos('PASSWORD_', s) > 0) then Exit(erPassword);
  if Pos('ACCESS_DENIED', s) > 0 then Exit(erPassword);
  if (Pos('BAD_NETWORK_NAME', s) > 0) then Exit(erCartella);
  if (Pos('Connection to ', s) > 0) or (Pos('do_connect', s) > 0) then Exit(erServer);
  if Pos('NT_STATUS_', s) > 0 then Exit(erNo);
  Result := erBene;
end;

function PuntoDi(const R: TRete): string;
var c: Char; s: string;
begin
  s := '';
  for c in LowerCase(R.Server + '-' + R.Share) do
    if c in ['a'..'z', '0'..'9', '.'] then s := s + c else s := s + '-';
  Result := Sotto + GetEnvironmentVariable('USER') + '/' + s;
end;

const
  { $1 dove  $2 //server/share  $3 file con nome e password, o -  $4 opzioni
    $5 uid  $6 gid
    Il disco si aggancia da solo la prima volta che serve: se il server e'
    spento il computer parte lo stesso. }
  FaiCollegamento =
    'M=$1; W=$2; C=$3; [ "$C" = - ] && C=; U=$(systemd-escape -p --suffix=mount "$M") || exit 9'#10 +
    'A=${U%.mount}.automount; S=/etc/systemd/system; K="/etc/travaso/$U.accesso"'#10 +
    'systemctl stop "$A" "$U" 2>/dev/null'#10 +
    'mkdir -p "$M" /etc/travaso; chmod 700 /etc/travaso; modprobe cifs 2>/dev/null'#10 +
    'O="uid=$5,gid=$6,file_mode=0660,dir_mode=0770,iocharset=utf8,nosuid,nodev$4"'#10 +
    'if [ -n "$C" ]; then install -m 600 "$C" "$K"; O="credentials=$K,$O"; else rm -f "$K"; O="guest,$O"; fi'#10 +
    'togli() { rm -f "$K" "$S/$U" "$S/$A"; rmdir "$M" /etc/travaso 2>/dev/null; }'#10 +
    'E=1'#10 +
    { I server molto vecchi capiscono solo la versione 1. }
    'for V in "" ",vers=1.0"; do'#10 +
    '  T=$(LC_ALL=C timeout 40 mount -t cifs "$W" "$M" -o "$O$V" 2>&1); E=$?; echo "$T"'#10 +
    '  [ $E = 0 ] && break'#10 +
    '  case "$T" in *"error(13)"*) togli; exit 13;; *"error(2)"*) togli; exit 2;; esac'#10 +
    'done'#10 +
    '[ $E = 0 ] || { togli; exit 5; }'#10 +
    'umount "$M"'#10 +
    'P() { printf %s "$1" | sed "s/%/%%/g"; }'#10 +
    'printf "[Unit]\nDescription=Cartella di rete collegata da Travaso\nAfter=network-online.target\n\n[Mount]\nWhat=%s\nWhere=%s\nType=cifs\nOptions=%s,_netdev\nTimeoutSec=20\n" "$(P "$W")" "$M" "$(P "$O$V")" > "$S/$U"'#10 +
    'printf "[Unit]\nDescription=Cartella di rete collegata da Travaso\n\n[Automount]\nWhere=%s\n\n[Install]\nWantedBy=multi-user.target\n" "$M" > "$S/$A"'#10 +
    'chmod 644 "$S/$U" "$S/$A"; systemctl daemon-reload'#10 +
    'systemctl enable --now "$A" || { togli; exit 5; }'#10;
  DisfaiCollegamento =
    'M=$1; U=$(systemd-escape -p --suffix=mount "$M") || exit 9; A=${U%.mount}.automount'#10 +
    'systemctl disable --now "$A"; systemctl stop "$U"'#10 +
    { Ancora in uso: non si forza niente. }
    'mountpoint -q "$M" && { systemctl enable --now "$A"; exit 1; }'#10 +
    'rm -f "/etc/travaso/$U.accesso" "/etc/systemd/system/$U" "/etc/systemd/system/$A"'#10 +
    'systemctl daemon-reload; rmdir "$M" "$(dirname "$M")" /mnt/travaso /etc/travaso 2>/dev/null; exit 0'#10;

function Collega(const R: TRete; const AUtente, APassword, ALog: string): TEsitoRete;
var f, o, s: string; n: Integer;
begin
  if Trova('mount.cifs') = '' then
    if not FileExists('/usr/sbin/mount.cifs') and not FileExists('/sbin/mount.cifs') then Exit(erNo);
  { Con la memoria di Linux un computer legge per un attimo dati vecchi, e in due
    sullo stesso archivio si perdono scritture: provato, 500 su 3000. Senza, nessuna.
    (TProcess perde gli argomenti vuoti: qui nessuno lo e' mai.) }
  { Le cartelle si possono ricordare 5 secondi: Wine le ripassa tutte a ogni file. }
  o := ',cache=none,acregmax=0,acdirmax=5';
  if R.Porta <> '' then o := o + ',port=' + R.Porta;
  s := Numero(R.Server);
  if s <> '' then o := o + ',ip=' + s;
  f := '';
  if AUtente <> '' then f := FileAccesso(R, AUtente, APassword);
  n := Uscita(Trova('pkexec'), ['sh', '-c', FaiCollegamento, 'sh', PuntoDi(R),
    '//' + R.Server + '/' + R.Share, IfThen(f <> '', f, '-'), o, IntToStr(fpGetUid), IntToStr(fpGetGid)], s);
  if f <> '' then fpUnlink(f);
  ScriviTutto(ALog, LeggiTutto(ALog) + s + LineEnding);
  case n of
    0: Result := erBene;
    13: Result := erPassword;
    2: Result := erCartella;
    5: Result := erServer;
  else
    Result := erNo;       // password di amministratore non data
  end;
end;

{ Guardarci dentro la aggancia. Un server muto non deve bloccare Travaso. }
function Risponde(const AServer: string): Boolean;
var s, porta, nome: string;
begin
  nome := AServer;
  porta := '445';
  if Pos('|', nome) > 0 then
  begin
    porta := Copy(nome, Pos('|', nome) + 1, MaxInt);
    nome := Copy(nome, 1, Pos('|', nome) - 1);
  end;
  Result := Uscita('/usr/bin/timeout', ['5', 'bash', '-c', 'exec 3<>"/dev/tcp/$0/$1"', nome, porta], s) = 0;
end;

function Collegata(const APunto: string): Boolean;
var s: string;
begin
  Result := Uscita('/usr/bin/timeout', ['-k', '2', '25', 'stat', '-f', '-c', '%T', APunto + '/.'], s) = 0;
  Result := Result and MatchText(Trim(s), ['smb2', 'cifs', 'smb']);
end;

function Scollega(const APunto: string): Boolean;
var s: string;
begin
  Result := StartsStr(Sotto, APunto) and
    (Uscita(Trova('pkexec'), ['sh', '-c', DisfaiCollegamento, 'sh', APunto], s) = 0);
end;

{ --- la lettera --- }

function DiscoScritto(const ARadice: string): Char;
var s: string;
begin
  Result := #0;
  s := UpperCase(LeggiIni(ARadice + '/' + FileDisco, 'travaso', 'disco'));
  if (Length(s) = 1) and (s[1] in ['D'..'Y']) then Result := s[1];
end;

function ScriviDisco(const ARadice: string; ADisco: Char): Char;
var h: cint; t: string;
begin
  Result := DiscoScritto(ARadice);
  if Result <> #0 then Exit;
  t := '; Scritto da Travaso: con questa lettera i computer Linux vedono la cartella.'#13#10 +
    '[travaso]'#13#10'disco=' + ADisco + #13#10;
  h := fpOpen(ARadice + '/' + FileDisco, O_WRONLY or O_CREAT or O_EXCL, &644);
  if h >= 0 then
  begin
    fpWrite(h, t[1], Length(t));
    fpClose(h);
    Exit(ADisco);
  end;
  { Un altro computer ha fatto prima: vale la sua. }
  Sleep(500);
  Result := DiscoScritto(ARadice);
  if Result = #0 then Result := ADisco;
end;

function MettiDisco(const APrefix: string; ADisco: Char; const APunto: string; const R: TRete): Boolean;
var d, c: string;
begin
  d := APrefix + '/dosdevices/' + LowerCase(ADisco) + ':';
  c := fpReadLink(d);
  if (c <> '') and (c <> APunto) then Exit(False);
  if c = '' then fpSymlink(PChar(APunto), PChar(d));
  { Anche i percorsi \\server\cartella scritti dentro i programmi. }
  c := APrefix + '/dosdevices/unc/' + LowerCase(R.Server);
  ForceDirectories(c);
  c := c + '/' + LowerCase(R.Share);
  if fpReadLink(c) <> APunto then
  begin
    fpUnlink(c);
    fpSymlink(PChar(APunto), PChar(c));
  end;
  Result := fpReadLink(d) = APunto;
end;

procedure TogliDisco(const APrefix, APunto: string);
var c: Char; d: string;
begin
  for c := 'd' to 'y' do
  begin
    d := APrefix + '/dosdevices/' + c + ':';
    if fpReadLink(d) = APunto then fpUnlink(d);
  end;
end;

function InDisco(const AFile, APunto: string; ADisco: Char): string;
begin
  Result := ADisco + ':' + StringReplace(Copy(AFile, Length(APunto) + 1, MaxInt), '/', '\', [rfReplaceAll]);
end;

{ --- il server c'e'? --- }

function Dove(const AScheda: string): string;
begin
  Result := LeggiIni(AScheda + '/travaso.ini', 'rete', 'indirizzo');
  if Result = '' then Result := LeggiIni(AScheda + '/travaso.ini', 'rete', 'server');
end;

function ServerPronto(const AScheda: string; out ANome: string): Boolean;
begin
  ANome := LeggiIni(AScheda + '/travaso.ini', 'rete', 'server');
  Result := (ANome = '') or
    (Risponde(Dove(AScheda)) and Collegata(LeggiIni(AScheda + '/travaso.ini', 'rete', 'punto')));
end;

{ C'e' ancora un suo programma partito dal disco di rete? I servizi che ha installato
  (aggiornamenti, stampa...) partono da C: e possono restare per ore. }
function ProgrammaVivo(const AId, ADisco: string): Boolean;
var pid: Integer;
begin
  Result := False;
  if (AId = '') or (ADisco = '') then Exit;
  for pid in Processi do
    if (pid > 1) and HaId(pid, AId) and
      StartsText(ADisco + ':', LeggiProcTesto('/proc/' + IntToStr(pid) + '/cmdline')) then Exit(True);
end;

procedure Veglia(const AScheda: string; APid: Integer);
var nome, prog, stato, id: string; giu, i, porta: Integer; perso, primo: Boolean;

  procedure Di(const ATitolo, ATesto: string);
  var o: string;
  begin
    if Trova('notify-send') <> '' then
      RunCommand(Trova('notify-send'), ['-a', 'Travaso', '-u', 'critical', '-i', IconaTravaso, '--', ATitolo, ATesto], o);
  end;

begin
  nome := LeggiIni(AScheda + '/travaso.ini', 'rete', 'server');
  prog := LeggiIni(AScheda + '/travaso.ini', 'programma', 'nome');
  id := GetEnvironmentVariable('TRAVASO_ID');
  { Uno solo per programma: aperto due volte, avviserebbe due volte. }
  porta := fpOpen(AScheda + '/.veglia', O_RDWR or O_CREAT, &600);
  if (porta >= 0) and (fpFlock(porta, LOCK_EX or LOCK_NB) <> 0) then Exit;
  stato := '/proc/' + IntToStr(APid) + '/status';
  primo := True;               // quello avviato: spesso apre il programma vero e finisce
  giu := 0;
  perso := False;
  repeat
    for i := 1 to 10 do
    begin
      Sleep(1000);
      { Finito, anche se nessuno ne ha ancora preso atto. }
      if primo and ((fpKill(APid, 0) <> 0) or (Pos('State:'#9'Z', LeggiProcTesto(stato)) > 0)) then
        primo := False;
    end;
    if not primo and not ProgrammaVivo(id, LeggiIni(AScheda + '/travaso.ini', 'rete', 'disco')) then Exit;
    if Risponde(Dove(AScheda)) then
    begin
      if perso then Di(Tr('Il server «') + nome + Tr('» risponde di nuovo'),
        Tr('Se ') + prog + Tr(' mostra errori, chiudilo e riaprilo.'));
      perso := False;
      giu := 0;
    end
    else begin
      Inc(giu);
      if (giu = 2) and not perso then
      begin
        perso := True;
        Di(Tr('Il server «') + nome + Tr('» non risponde'), prog + Tr(' può restare fermo: aspetta che il server torni ' +
          'prima di continuare a lavorare.'));
      end;
    end;
  until False;
end;

end.
