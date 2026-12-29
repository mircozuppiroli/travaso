unit usfondo;
{ Travaso che resta vicino all'orologio (Linux): parte col computer, si accorge
  dei programmi che arrivano in Scaricati, ed e' uno solo per utente.
  A riposo c'e' un solo thread fermo su poll: niente Wine, niente IA, nessun
  controllo a tempo. Sul Mac le stesse cose le fa umac. }

{$mode objfpc}{$H+}

interface

uses Classes, SysUtils;

type
  TArrivo = procedure(const AFile: string) of object;
  { Un altro Travaso e' stato aperto: AFile e' '' o il file da preparare.
    Rende True se questo Travaso deve lasciare il posto (e' di una versione vecchia). }
  TRichiesta = function(const AFile: string; AStessa: Boolean): Boolean of object;

{ C'e' gia' un Travaso vicino all'orologio: gli passa il file. False = si va avanti. }
function PassaAlPrimo(const AFile: string): Boolean;
{ Comincia ad ascoltare. False se c'e' gia' un altro in ascolto. }
function Ascolta(ARichiesta: TRichiesta; AArrivo: TArrivo): Boolean;
procedure SmettiDiAscoltare;

function AvvioColComputer: Boolean;
procedure MettiAvvioColComputer(ASi: Boolean);
{ La prima volta lo accende; poi decide l'utente. }
procedure PrimoAvvio;
{ Il pacchetto e' stato appena messo, o sta per essere tolto (postinst e prerm). }
procedure Insediati;
procedure Congedati;

{ Una notifica col pulsante: chiama AScelto se l'utente lo preme. }
procedure Avvisa(const ATitolo, ATesto, APulsante, AFile: string; AScelto: TArrivo);

implementation

uses Process, BaseUnix, Unix, Sockets, Linux, StrUtils, usistema;

const
  IN_CLOSE_WRITE = $8;
  IN_MOVED_TO = $80;
  IN_NONBLOCK_ = $800;
  IN_CLOEXEC_ = $80000;

function inotify_init1(F: cint): cint; cdecl; external 'c';
function inotify_add_watch(Fd: cint; P: PChar; M: cuint32): cint; cdecl; external 'c';

type
  TGuardia = class(TThread)
  private
    FPorta, FOcchio: cint;
    FMenu: cint;               // il controllo sulla cartella del menu
    FSveglia: TFilDes;
    FCartella, FFile: string;
    FStessa, FVia: Boolean;
    FUltimi: TStringList;      // gia' annunciati: nome, grandezza e data
    FQuando: QWord;
    FQuanti: Integer;
    procedure ChiamaRichiesta;
    procedure ChiamaArrivo;
    procedure ChiamaDoppioni;
    procedure VoceNuova(const F: string);
    procedure Servi;
    procedure Guarda;
    function Nuovo(const F: string): Boolean;
  protected
    procedure Execute; override;
  public
    Richiesta: TRichiesta;
    Arrivo: TArrivo;
  end;

  TAvviso = class(TThread)
  private
    FTitolo, FTesto, FPulsante, FFile: string;
    FScelto: TArrivo;
    procedure Chiama;
  protected
    procedure Execute; override;
  end;

var
  Guardia: TGuardia;

{ --- uno solo per utente --- }

function Porta: string;
begin
  Result := GetEnvironmentVariable('XDG_RUNTIME_DIR');
  if (Result = '') or (fpAccess(Result, W_OK) <> 0) then Result := Dati + 'travaso';
  Result := Result + '/travaso.sock';
end;

{ Chi e' questo eseguibile: dopo un aggiornamento cambia. }
function Impronta: string;
var s: stat;
begin
  Result := '?';
  if fpStat(fpReadLink('/proc/self/exe'), s) = 0 then
    Result := IntToStr(s.st_ino) + '-' + IntToStr(s.st_size) + '-' + IntToStr(s.st_mtime);
end;

var
  Mia: string;      // letta all'avvio: dopo, il file potrebbe essere un altro

function Indirizzo(out A: sockaddr_un; const P: string): Boolean;
begin
  FillChar(A, SizeOf(A), 0);
  A.sun_family := AF_UNIX;
  Result := Length(P) < SizeOf(A.sun_path);
  if Result then Move(P[1], A.sun_path, Length(P));
end;

function Presa: cint;
begin
  Result := fpSocket(AF_UNIX, SOCK_STREAM or $80000, 0);
end;

{ Aspetta che ci sia da leggere, per un po'. }
function Pronto(H: cint; AMs: cint): Boolean;
var p: tpollfd;
begin
  p.fd := H; p.events := POLLIN; p.revents := 0;
  Result := fpPoll(@p, 1, AMs) > 0;
end;

function PassaAlPrimo(const AFile: string): Boolean;
var h: cint; a: sockaddr_un; s: string; b: array[0..15] of Char; n: Integer;
begin
  Result := False;
  if not Indirizzo(a, Porta) then Exit;
  h := Presa;
  if h < 0 then Exit;
  if fpConnect(h, @a, SizeOf(a)) = 0 then
  begin
    s := Mia + #10 + AFile + #10#0;
    if fpSend(h, @s[1], Length(s), MSG_NOSIGNAL) = Length(s) then
      { Se non risponde in tempo e' bloccato: meglio aprirne un altro. }
      if Pronto(h, 5000) then
      begin
        n := fpRecv(h, @b, SizeOf(b), 0);
        Result := (n >= 2) and (b[0] = 's');       // "si": ci pensa lui
        if (n >= 2) and (b[0] = 'v') then Sleep(300);   // "vado": lascia il posto
      end;
  end;
  fpClose(h);
end;

function Ascolta(ARichiesta: TRichiesta; AArrivo: TArrivo): Boolean;
var h, prova: cint; a: sockaddr_un; d: string;
begin
  if Guardia <> nil then Exit(True);
  Result := False;
  if not Indirizzo(a, Porta) then Exit;
  prova := Presa;
  if prova < 0 then Exit;
  if fpConnect(prova, @a, SizeOf(a)) = 0 then begin fpClose(prova); Exit; end;
  fpClose(prova);
  fpUnlink(Porta);           // resto di uno chiuso male
  h := Presa;
  if h < 0 then Exit;
  if (fpBind(h, @a, SizeOf(a)) <> 0) or (fpListen(h, 4) <> 0) then begin fpClose(h); Exit; end;
  fpChmod(Porta, &600);
  Guardia := TGuardia.Create(True, 256 * 1024);
  Guardia.Richiesta := ARichiesta;
  Guardia.Arrivo := AArrivo;
  Guardia.FPorta := h;
  Guardia.FUltimi := TStringList.Create;
  fpPipe(Guardia.FSveglia);
  fpFcntl(Guardia.FSveglia[0], F_SETFD, 1);
  fpFcntl(Guardia.FSveglia[1], F_SETFD, 1);
  if not RunCommand(Trova('xdg-user-dir'), ['DOWNLOAD'], d) then d := '';
  d := ExcludeTrailingPathDelimiter(Trim(d));
  { Senza una cartella Scaricati, xdg-user-dir da' la home: li' non si guarda. }
  if (d = '') or (d = ExcludeTrailingPathDelimiter(GetUserDir)) then d := '';
  Guardia.FCartella := d;
  Guardia.FMenu := -1;
  Guardia.FOcchio := inotify_init1(IN_NONBLOCK_ or IN_CLOEXEC_);
  if Guardia.FOcchio >= 0 then
  begin
    if d <> '' then inotify_add_watch(Guardia.FOcchio, PChar(d), IN_CLOSE_WRITE or IN_MOVED_TO);
    { Anche il menu: un'AppImage puo' aggiungere un doppione a ogni avvio. }
    d := Dati + 'applications';
    ForceDirectories(d);
    Guardia.FMenu := inotify_add_watch(Guardia.FOcchio, PChar(d), IN_CLOSE_WRITE or IN_MOVED_TO);
  end;
  Guardia.Start;
  Result := True;
end;

procedure SmettiDiAscoltare;
var c: Char;
begin
  if Guardia = nil then Exit;
  fpUnlink(Porta);
  Guardia.Terminate;
  c := 'x';
  fpWrite(Guardia.FSveglia[1], c, 1);
  { Se sta aspettando la finestra, Synchronize va servita da qui. }
  Guardia.WaitFor;
  fpClose(Guardia.FPorta);
  if Guardia.FOcchio >= 0 then fpClose(Guardia.FOcchio);
  fpClose(Guardia.FSveglia[0]);
  fpClose(Guardia.FSveglia[1]);
  Guardia.FUltimi.Free;
  FreeAndNil(Guardia);
end;

{ --- la guardia --- }

procedure TGuardia.ChiamaRichiesta;
begin
  FVia := Richiesta(FFile, FStessa);
end;

procedure TGuardia.ChiamaArrivo;
begin
  Arrivo(FFile);
end;

procedure TGuardia.ChiamaDoppioni;
begin
  TogliDoppioni;
end;

{ Solo se nomina un programma di Travaso; le voci di Travaso no. }
procedure TGuardia.VoceNuova(const F: string);
begin
  if not EndsStr('.desktop', F) or StartsStr('travaso', F) then Exit;
  if Pos(CartellaSchede, LeggiTutto(Dati + 'applications/' + F)) > 0 then Synchronize(@ChiamaDoppioni);
end;

procedure TGuardia.Servi;
var h: cint; b: array[0..4095] of Char; n: Integer; s, r: string;
begin
  h := fpAccept(FPorta, nil, nil);
  if h < 0 then Exit;
  s := '';
  while (Pos(#0, s) = 0) and (Length(s) < 16384) and Pronto(h, 1000) do
  begin
    n := fpRecv(h, @b, SizeOf(b), 0);
    if n <= 0 then Break;
    SetString(r, @b[0], n);
    s := s + r;
  end;
  { Senza la fine non e' un Travaso: era solo una prova se ci siamo. }
  if (Pos(#0, s) > 0) and not Terminated then
  begin
    n := Pos(#10, s);
    FStessa := Copy(s, 1, n - 1) = Mia;
    FFile := Copy(s, n + 1, Pos(#0, s) - n - 2);
    FVia := False;
    Synchronize(@ChiamaRichiesta);
    { Il posto si libera prima di rispondere, cosi' l'altro lo trova vuoto. }
    if FVia then begin r := 'vado'; fpUnlink(Porta); end else r := 'si';
    fpSend(h, @r[1], Length(r), MSG_NOSIGNAL);
  end;
  fpClose(h);
end;

{ E' davvero un programma, finito di scaricare e non ancora annunciato? }
function TGuardia.Nuovo(const F: string): Boolean;
var s: stat; h: cint; b: array[0..7] of Byte; k: string; ok: Boolean;
begin
  Result := False;
  if not MatchText(ExtractFileExt(F), ['.exe', '.msi', '.appimage']) then Exit;
  if (ExtractFileName(F) = '') or (ExtractFileName(F)[1] = '.') then Exit;
  { I browser mettono prima un segnaposto vuoto col nome giusto. }
  if (fpStat(F, s) <> 0) or not fpS_ISREG(s.st_mode) or (s.st_size < 1024) then Exit;
  h := fpOpen(F, O_RDONLY or O_CLOEXEC);
  if h < 0 then Exit;
  FillChar(b, SizeOf(b), 0);
  fpRead(h, b, SizeOf(b));
  fpClose(h);
  case LowerCase(ExtractFileExt(F)) of
    '.exe': ok := (b[0] = Ord('M')) and (b[1] = Ord('Z'));
    '.msi': ok := (b[0] = $D0) and (b[1] = $CF) and (b[2] = $11) and (b[3] = $E0);
  else
    ok := (b[0] = $7F) and (b[1] = Ord('E')) and (b[2] = Ord('L')) and (b[3] = Ord('F'));
  end;
  if not ok then Exit;
  k := F + '|' + IntToStr(s.st_size) + '|' + IntToStr(s.st_mtime);
  if FUltimi.IndexOf(k) >= 0 then Exit;
  if FUltimi.Count > 50 then FUltimi.Delete(0);
  FUltimi.Add(k);
  { Una cartella intera copiata li' non deve diventare una pioggia di avvisi. }
  if GetTickCount64 - FQuando > 10000 then begin FQuando := GetTickCount64; FQuanti := 0; end;
  Inc(FQuanti);
  Result := FQuanti <= 3;
end;

procedure TGuardia.Guarda;
type
  PEvento = ^TEvento;
  TEvento = packed record wd: cint; mask, cookie, len: cuint32; end;
var b: array[0..8191] of Byte; n, i: Integer; e: PEvento; f: string;
begin
  repeat
    n := fpRead(FOcchio, b, SizeOf(b));
    if n <= 0 then Exit;
    i := 0;
    while i + SizeOf(TEvento) <= n do
    begin
      e := @b[i];
      if e^.len > 0 then
      begin
        f := StrPas(PChar(@b[i + SizeOf(TEvento)]));
        if e^.wd = FMenu then
        begin
          if not Terminated then VoceNuova(f);
          Inc(i, SizeOf(TEvento) + e^.len);
          Continue;
        end;
        f := FCartella + '/' + f;
        if not Terminated and Nuovo(f) then
        begin
          FFile := f;
          Synchronize(@ChiamaArrivo);
        end;
      end;
      Inc(i, SizeOf(TEvento) + e^.len);
    end;
  until Terminated;
end;

procedure TGuardia.Execute;
var p: array[0..2] of tpollfd; n: Integer;
begin
  repeat
    p[0].fd := FPorta; p[1].fd := FSveglia[0]; p[2].fd := FOcchio;    // -1: poll lo salta
    for n := 0 to 2 do begin p[n].events := POLLIN; p[n].revents := 0; end;
    if fpPoll(@p, 3, -1) < 0 then Continue;
    if Terminated or (p[1].revents <> 0) then Exit;
    if p[0].revents <> 0 then Servi;
    if p[2].revents <> 0 then Guarda;
  until Terminated or FVia;
end;

{ --- notifiche --- }

procedure TAvviso.Chiama;
begin
  FScelto(FFile);
end;

procedure TAvviso.Execute;
var a, o: string;
begin
  if not RunCommand(Trova('notify-send'), ['--help'], a) then Exit;
  { Le notifiche col pulsante ci sono da libnotify 0.8. "default" e' il clic
    sulla notifica stessa. }
  if (FPulsante <> '') and (Pos('--action', a) > 0) then
  begin
    if RunCommand(Trova('notify-send'), ['-a', 'Travaso', '-i', IconaTravaso, '-A', 'default=' + FPulsante,
      '-A', 'si=' + FPulsante, '--', FTitolo, FTesto], o) and (Trim(o) <> '') then Synchronize(@Chiama);
  end
  else RunCommand(Trova('notify-send'), ['-a', 'Travaso', '-i', IconaTravaso, '--', FTitolo, FTesto], o);
end;

procedure Avvisa(const ATitolo, ATesto, APulsante, AFile: string; AScelto: TArrivo);
var t: TAvviso;
begin
  if Trova('notify-send') = '' then Exit;
  t := TAvviso.Create(True, 256 * 1024);
  t.FreeOnTerminate := True;
  t.FTitolo := ATitolo;
  { Il testo delle notifiche legge < e & come HTML. }
  t.FTesto := StringsReplace(ATesto, ['&', '<', '>'], ['&amp;', '&lt;', '&gt;'], [rfReplaceAll]);
  t.FPulsante := APulsante;
  t.FFile := AFile;
  t.FScelto := AScelto;
  t.Start;
end;

{ --- insieme al computer --- }

function VoceAvvio: string;
begin
  Result := GetEnvironmentVariable('XDG_CONFIG_HOME');
  if Result = '' then Result := GetUserDir + '.config';
  Result := Result + '/autostart/travaso.desktop';
end;

function AvvioColComputer: Boolean;
var t: string;
begin
  t := #10 + LeggiTutto(VoceAvvio);
  { L'utente puo' spegnerlo anche dalle "Applicazioni d'avvio" del sistema. }
  Result := (Pos(#10'Exec=', t) > 0) and (Pos(#10'Hidden=true', t) = 0) and
    (Pos(#10'X-GNOME-Autostart-enabled=false', t) = 0);
end;

procedure MettiAvvioColComputer(ASi: Boolean);
begin
  if ASi then
  begin
    ForceDirectories(ExtractFilePath(VoceAvvio));
    ScriviTutto(VoceAvvio, VocePerAvvio);
  end
  else DeleteFile(VoceAvvio);
end;

procedure PrimoAvvio;
var f: string;
begin
  if CopiaDiProva then Exit;
  f := Dati + 'travaso/travaso.ini';
  if LeggiIni(f, 'travaso', 'avvio') = '1' then
  begin
    { Travaso si e' spostato (dal .deb a un'altra copia, o viceversa). }
    if AvvioColComputer and (LeggiTutto(VoceAvvio) <> VocePerAvvio) then MettiAvvioColComputer(True);
    Exit;
  end;
  MettiAvvioColComputer(True);
  ForceDirectories(Dati + 'travaso');
  ScriviIniIn(f, 'travaso', 'avvio', '1');
end;

procedure Insediati;
begin
  { Chi non ha mai aperto Travaso non si tocca: fara' tutto la prima volta. }
  if not DirectoryExists(Dati + 'travaso') then Exit;
  RegistraTravaso('');
  PrimoAvvio;
end;

procedure Congedati;
var si: Boolean;
begin
  si := AvvioColComputer;
  CongedaTravaso(si);
  if FileExists(VoceAvvio) then DeleteFile(VoceAvvio);
end;

initialization
  Mia := Impronta;
end.
