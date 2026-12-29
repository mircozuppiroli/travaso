unit ufinestre;
{ Controlla se un programma Wine ha aperto una finestra: via X11 su Linux, con
  l'elenco delle finestre del sistema su macOS.
  Usa una connessione X propria, quindi si puo' chiamare da un altro thread. }

{$mode objfpc}{$H+}

interface

type
  TEsitoFinestra = (efNessuna, efAperta, efErrore);

{ Finestre visibili dei programmi avviati con TRAVASO_ID = AId.
  Con AExe conta solo quelle di quel programma. }
function FinestraDi(const AId: string; out ATitolo: string;
  const AExe: string = ''): TEsitoFinestra;

{ La finestra a parte (il desktop di Wine) di quella scheda: 0 non c'e',
  1 e' vuota, 2 dentro c'e' il programma. }
function StatoDesktop(const AId: string): Integer;
{ Chiede a ogni finestra del programma di chiudersi, come la sua X. Rende a
  quante l'ha chiesto. }
function ChiediChiusura(const AId: string): Integer;

var
  { Quante finestre ha contato l'ultima FinestraDi. }
  FinestreViste: Integer = 0;

function LeggiProc(const F: string): RawByteString;
{ I processi in corso, e il nome di uno. }
type TProcessi = array of Integer;
function Processi: TProcessi;
function NomeProcesso(APid: Integer): string;
{ Il processo e' stato avviato (anche indirettamente) da quella scheda? }
function HaId(APid: Integer; const AId: string): Boolean;
{ Come e' stato avviato, argomenti separati da spazi. }
function RigaComando(APid: Integer): string;
{$IFDEF DARWIN}
{ Una variabile d'ambiente di quel processo, o ''. }
function Variabile(APid: Integer; const ANome: string): string;
{ Il file che gira davvero: per i programmi Windows, il caricatore di Wine. }
function FileProcesso(APid: Integer): string;
{$ENDIF}

implementation

uses Classes, SysUtils
  {$IFDEF LCLGtk3}, ctypes, x, xlib, xatom, xutil{$ENDIF}
  {$IFDEF DARWIN}, ctypes, BaseUnix, CGWindow, CGGeometry, CFArray, CFDictionary, CFNumber, CFString, CFBase{$ENDIF};

function LeggiProc(const F: string): RawByteString;
var s: TFileStream; b: array[0..65535] of Char; n: Integer;
begin
  Result := '';
  try
    s := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
    try
      n := s.Read(b, SizeOf(b));
      if n > 0 then SetString(Result, PChar(@b[0]), n);
    finally
      s.Free;
    end;
  except
    on E: EStreamError do Result := '';   // processo finito o di un altro utente
  end;
end;

{$IFDEF DARWIN}

{ macOS non ha /proc: argomenti e ambiente di un processo li da' sysctl. }
function sysctl(name: pcint; namelen: cuint; oldp: Pointer; oldlenp: psize_t;
  newp: Pointer; newlen: size_t): cint; cdecl; external 'c' name 'sysctl';
function proc_listallpids(buffer: Pointer; size: cint): cint; cdecl; external 'c' name 'proc_listallpids';

function Argomenti(APid: Integer): RawByteString;
const CTL_KERN = 1; KERN_PROCARGS2 = 49;
var m: array[0..2] of cint; n: size_t;
begin
  Result := '';
  m[0] := CTL_KERN; m[1] := KERN_PROCARGS2; m[2] := APid;
  n := 1024 * 1024;                 // il massimo che il sistema concede
  SetLength(Result, n);
  if (sysctl(@m[0], 3, @Result[1], @n, nil, 0) <> 0) or (n <= SizeOf(cint)) then Exit('');
  SetLength(Result, n);
end;

function Processi: TProcessi;
var n: Integer;
begin
  Result := nil;
  n := proc_listallpids(nil, 0);
  if n <= 0 then Exit;
  SetLength(Result, n + 64);        // qualcuno puo' nascere intanto
  n := proc_listallpids(@Result[0], Length(Result) * SizeOf(Integer));
  if n < 0 then n := 0;
  if n < Length(Result) then SetLength(Result, n);
end;

function proc_pidpath(pid: cint; buffer: Pointer; size: cuint32): cint; cdecl; external 'c' name 'proc_pidpath';

function FileProcesso(APid: Integer): string;
var b: array[0..4095] of Char;
begin
  FillChar(b, SizeOf(b), 0);
  if proc_pidpath(APid, @b[0], SizeOf(b)) > 0 then Result := StrPas(@b[0]) else Result := '';
end;

function Variabile(APid: Integer; const ANome: string): string;
var a: RawByteString; i, k: Integer;
begin
  Result := '';
  a := Argomenti(APid);
  i := Pos(#0 + ANome + '=', a);
  if i = 0 then Exit;
  Inc(i, Length(ANome) + 2);
  k := i;
  while (k <= Length(a)) and (a[k] <> #0) do Inc(k);
  Result := Copy(a, i, k - i);
end;

{ Dopo gli argomenti il sistema mette le variabili d'ambiente: li' ci si ferma. }
function RigaComando(APid: Integer): string;
var a: RawByteString; i, n: Integer; s: string;

  function EVariabile: Boolean;
  var k: Integer;
  begin
    k := 1;
    while (k <= Length(s)) and (s[k] in ['A'..'Z', '_', '0'..'9']) do Inc(k);
    Result := (k > 1) and (k <= Length(s)) and (s[k] = '=');
  end;

begin
  Result := '';
  a := Argomenti(APid);
  i := SizeOf(cint) + 1;
  while (i <= Length(a)) and (a[i] <> #0) do Inc(i);     // percorso del file
  while (i <= Length(a)) and (a[i] = #0) do Inc(i);
  for n := 1 to 20 do
  begin
    s := '';
    while (i <= Length(a)) and (a[i] <> #0) do begin s := s + a[i]; Inc(i); end;
    Inc(i);
    if (s = '') or EVariabile then Break;
    if Result <> '' then Result := Result + ' ';
    Result := Result + s;
  end;
end;

{ Il nome del programma Windows, preso dal primo argomento: per il sistema
  sono tutti "wine". }
function NomeProcesso(APid: Integer): string;
var a: RawByteString; i: Integer;
begin
  Result := '';
  a := Argomenti(APid);
  i := SizeOf(cint) + 1;
  while (i <= Length(a)) and (a[i] <> #0) do Inc(i);     // percorso del file
  while (i <= Length(a)) and (a[i] = #0) do Inc(i);
  while (i <= Length(a)) and (a[i] <> #0) do begin Result := Result + a[i]; Inc(i); end;
  i := LastDelimiter('/\', Result);
  Result := Trim(Copy(Result, i + 1, MaxInt));
end;

function HaId(APid: Integer; const AId: string): Boolean;
begin
  Result := Pos(#0'TRAVASO_ID=' + AId + #0, Argomenti(APid) + #0) > 0;
end;

{$ELSE}

function Processi: TProcessi;
var sr: TSearchRec; n: Integer;
begin
  Result := nil;
  if FindFirst('/proc/*', faDirectory, sr) = 0 then
  repeat
    n := StrToIntDef(sr.Name, 0);
    if n <= 0 then Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := n;
  until FindNext(sr) <> 0;
  FindClose(sr);
end;

function NomeProcesso(APid: Integer): string;
begin
  Result := Trim(LeggiProc('/proc/' + IntToStr(APid) + '/comm'));
end;

function RigaComando(APid: Integer): string;
begin
  Result := Trim(StringReplace(LeggiProc('/proc/' + IntToStr(APid) + '/cmdline'), #0, ' ', [rfReplaceAll]));
end;

function HaId(APid: Integer; const AId: string): Boolean;
begin
  Result := Pos(#0'TRAVASO_ID=' + AId + #0,
    #0 + LeggiProc('/proc/' + IntToStr(APid) + '/environ') + #0) > 0;
end;

{$ENDIF}

{$IFDEF LCLGtk3}

function NessunErrore(D: PDisplay; E: PXErrorEvent): cint; cdecl;
begin
  Result := 0;   // una finestra puo' chiudersi mentre la guardo
end;

{ Nel desktop di Wine le finestre del programma stanno dentro quella di
  explorer.exe: si guarda se ce n'e' una vera. }
function DentroDesktop(D: PDisplay; W: TWindow; const AExe: string; out ATitolo: string): TEsitoFinestra;
var r, p: TWindow; f: PWindow; n, i: cuint; at: TXWindowAttributes; ch: TXClassHint; cls: string; t: PChar;
begin
  Result := efNessuna;
  ATitolo := '';
  f := nil; n := 0;
  if (XQueryTree(D, W, @r, @p, @f, @n) = 0) or (f = nil) then Exit;
  if n > 0 then
  for i := 0 to n - 1 do
  begin
    FillChar(at, SizeOf(at), 0);
    if (XGetWindowAttributes(D, f[i], @at) = 0) or (at.map_state <> IsViewable) or
      (at.width < 150) or (at.height < 60) then Continue;
    cls := '';
    FillChar(ch, SizeOf(ch), 0);
    if XGetClassHint(D, f[i], @ch) <> 0 then
    begin
      cls := LowerCase(ch.res_class);
      if ch.res_name <> nil then XFree(ch.res_name);
      if ch.res_class <> nil then XFree(ch.res_class);
    end;
    if (cls = '') or (cls = 'explorer.exe') or ((AExe <> '') and (cls <> LowerCase(AExe))) then Continue;
    if cls = 'winedbg.exe' then begin Result := efErrore; Break; end;
    Result := efAperta;
    Inc(FinestreViste);
    t := nil;
    if (XFetchName(D, f[i], @t) <> 0) and (t <> nil) then begin ATitolo := t; XFree(t); end;
  end;
  XFree(f);
end;

function FinestraDi(const AId: string; out ATitolo: string;
  const AExe: string = ''): TEsitoFinestra;
var
  e: TEsitoFinestra; t: string;
  d: PDisplay; tipo: TAtom; fmt: cint; n, resto, k: culong; dati, dpid, nome: Pcuchar;
  aLista, aPid, aNome, aUtf: TAtom; w: TWindow; ch: TXClassHint; cls: string;
  vecchio: TXErrorHandler;
begin
  Result := efNessuna;
  FinestreViste := 0;
  ATitolo := '';
  d := XOpenDisplay(nil);
  if d = nil then Exit;
  vecchio := XSetErrorHandler(@NessunErrore);
  try
    aLista := XInternAtom(d, '_NET_CLIENT_LIST', 0);
    aPid := XInternAtom(d, '_NET_WM_PID', 0);
    aNome := XInternAtom(d, '_NET_WM_NAME', 0);
    aUtf := XInternAtom(d, 'UTF8_STRING', 0);
    dati := nil;
    if (XGetWindowProperty(d, XDefaultRootWindow(d), aLista, 0, 4096, 0, XA_WINDOW,
      @tipo, @fmt, @n, @resto, @dati) <> 0) or (dati = nil) then Exit;
    if n > 0 then
    for k := 0 to n - 1 do
    begin
      w := PWindow(dati)[k];
      dpid := nil;
      if (XGetWindowProperty(d, w, aPid, 0, 1, 0, XA_CARDINAL, @tipo, @fmt,
        @resto, @resto, @dpid) <> 0) or (dpid = nil) then Continue;
      if (tipo <> XA_CARDINAL) or not HaId(Pculong(dpid)^ and $7FFFFFFF, AId) then
      begin
        XFree(dpid);
        Continue;
      end;
      XFree(dpid);
      cls := '';
      FillChar(ch, SizeOf(ch), 0);
      if XGetClassHint(d, w, @ch) <> 0 then
      begin
        cls := LowerCase(ch.res_class);
        if ch.res_name <> nil then XFree(ch.res_name);
        if ch.res_class <> nil then XFree(ch.res_class);
      end;
      if cls = 'explorer.exe' then
      begin
        e := DentroDesktop(d, w, AExe, t);
        if e = efErrore then Exit(e);
        if e = efAperta then begin Result := e; ATitolo := t; end;
        Continue;
      end;
      if (AExe <> '') and (cls <> LowerCase(AExe)) then Continue;
      nome := nil;
      if (XGetWindowProperty(d, w, aNome, 0, 256, 0, aUtf, @tipo, @fmt, @resto,
        @resto, @nome) = 0) and (nome <> nil) then
      begin
        ATitolo := PChar(nome);
        XFree(nome);
      end;
      if cls = 'winedbg.exe' then Exit(efErrore);
      Result := efAperta;
      Inc(FinestreViste);
    end;
  finally
    if dati <> nil then XFree(dati);
    XSync(d, 0);
    XSetErrorHandler(vecchio);
    XCloseDisplay(d);
  end;
end;

{ Le finestre in primo piano di quella scheda, e la classe di ognuna. }
type
  TFinestre = array of record W: TWindow; Classe: string; end;

function FinestreDi(D: PDisplay; const AId: string): TFinestre;
var tipo: TAtom; fmt: cint; n, resto, k: culong; dati, dpid: Pcuchar; w: TWindow; ch: TXClassHint; suo: Boolean;
begin
  Result := nil;
  dati := nil;
  if (XGetWindowProperty(D, XDefaultRootWindow(D), XInternAtom(D, '_NET_CLIENT_LIST', 0), 0, 4096, 0, XA_WINDOW,
    @tipo, @fmt, @n, @resto, @dati) <> 0) or (dati = nil) then Exit;
  if n > 0 then
  for k := 0 to n - 1 do
  begin
    w := PWindow(dati)[k];
    dpid := nil;
    if (XGetWindowProperty(D, w, XInternAtom(D, '_NET_WM_PID', 0), 0, 1, 0, XA_CARDINAL, @tipo, @fmt,
      @resto, @resto, @dpid) <> 0) or (dpid = nil) then Continue;
    suo := (tipo = XA_CARDINAL) and HaId(Pculong(dpid)^ and $7FFFFFFF, AId);
    XFree(dpid);
    if not suo then Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].W := w;
    FillChar(ch, SizeOf(ch), 0);
    if XGetClassHint(D, w, @ch) <> 0 then
    begin
      Result[High(Result)].Classe := LowerCase(ch.res_class);
      if ch.res_name <> nil then XFree(ch.res_name);
      if ch.res_class <> nil then XFree(ch.res_class);
    end;
  end;
  XFree(dati);
end;

function StatoDesktop(const AId: string): Integer;
var d: PDisplay; f: TFinestre; i: Integer; t: string; vecchio: TXErrorHandler;
begin
  Result := 0;
  d := XOpenDisplay(nil);
  if d = nil then Exit;
  vecchio := XSetErrorHandler(@NessunErrore);
  try
    f := FinestreDi(d, AId);
    for i := 0 to High(f) do
      if f[i].Classe = 'explorer.exe' then
        if DentroDesktop(d, f[i].W, '', t) <> efNessuna then Result := 2
        else if Result = 0 then Result := 1;
  finally
    XSync(d, 0);
    XSetErrorHandler(vecchio);
    XCloseDisplay(d);
  end;
end;

function ChiediChiusura(const AId: string): Integer;
var d: PDisplay; vecchio: TXErrorHandler; f: TFinestre; i: Integer; dentro: PWindow; r, p: TWindow; n, k: cuint;
  at: TXWindowAttributes;

  procedure Chiedi(W: TWindow);
  var e: TXEvent;
  begin
    FillChar(e, SizeOf(e), 0);
    e.xclient._type := ClientMessage;
    e.xclient.window := W;
    e.xclient.message_type := XInternAtom(d, 'WM_PROTOCOLS', 0);
    e.xclient.format := 32;
    e.xclient.data.l[0] := XInternAtom(d, 'WM_DELETE_WINDOW', 0);
    e.xclient.data.l[1] := CurrentTime;
    XSendEvent(d, W, 0, NoEventMask, @e);
    Inc(Result);
  end;

begin
  Result := 0;
  d := XOpenDisplay(nil);
  if d = nil then Exit;
  vecchio := XSetErrorHandler(@NessunErrore);
  try
    f := FinestreDi(d, AId);
    for i := 0 to High(f) do
      if f[i].Classe <> 'explorer.exe' then Chiedi(f[i].W)
      else begin
        { Alla finestra a parte no: chiuderla spegnerebbe anche gli altri
          programmi dello stesso ambiente. Si chiede a quelle dentro. }
        dentro := nil; n := 0;
        if (XQueryTree(d, f[i].W, @r, @p, @dentro, @n) = 0) or (dentro = nil) then Continue;
        if n > 0 then
          for k := 0 to n - 1 do
            if (XGetWindowAttributes(d, dentro[k], @at) <> 0) and (at.map_state = IsViewable) and
              (at.width >= 150) and (at.height >= 60) then Chiedi(dentro[k]);
        XFree(dentro);
      end;
  finally
    XSync(d, 0);
    XSetErrorHandler(vecchio);
    XCloseDisplay(d);
  end;
end;

{$ELSE}

{$IFDEF DARWIN}

{ Le finestre visibili le elenca il sistema, con il processo a cui appartengono.
  Il titolo no: per leggerlo macOS vorrebbe il permesso di registrare lo schermo. }
function FinestraDi(const AId: string; out ATitolo: string;
  const AExe: string = ''): TEsitoFinestra;

  function Numero(D: CFDictionaryRef; K: CFStringRef): Integer;
  var v: cint; p: Pointer;
  begin
    v := 0;
    p := CFDictionaryGetValue(D, K);
    if p <> nil then CFNumberGetValue(CFNumberRef(p), kCFNumberSInt32Type, @v);
    Result := v;
  end;

var l: CFArrayRef; d: CFDictionaryRef; b: Pointer; r: CGRect; i: Integer; pid: Integer; n: string;
begin
  Result := efNessuna;
  FinestreViste := 0;
  ATitolo := '';
  l := CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly or kCGWindowListExcludeDesktopElements, kCGNullWindowID);
  if l = nil then Exit;
  try
    for i := 0 to CFArrayGetCount(l) - 1 do
    begin
      d := CFDictionaryRef(CFArrayGetValueAtIndex(l, i));
      if Numero(d, kCGWindowLayer) <> 0 then Continue;
      pid := Numero(d, kCGWindowOwnerPID);
      if (pid <= 0) or not HaId(pid, AId) then Continue;
      b := CFDictionaryGetValue(d, kCGWindowBounds);
      { Alcuni programmi tengono finestre di servizio di pochi punti. }
      if (b <> nil) and (CGRectMakeWithDictionaryRepresentation(CFDictionaryRef(b), r) <> 0) and
        ((r.size.width < 40) or (r.size.height < 20)) then Continue;
      n := LowerCase(NomeProcesso(pid));
      if (n = 'explorer.exe') or ((AExe <> '') and (n <> LowerCase(AExe))) then Continue;
      if n = 'winedbg.exe' then Exit(efErrore);
      Result := efAperta;
      Inc(FinestreViste);
    end;
  finally
    CFRelease(l);
  end;
end;

{$ELSE}

{ Nessun modo di guardare le finestre. }
function FinestraDi(const AId: string; out ATitolo: string;
  const AExe: string = ''): TEsitoFinestra;
begin
  FinestreViste := 0;
  ATitolo := '';
  Result := efNessuna;
end;

{$ENDIF}

function StatoDesktop(const AId: string): Integer;
begin
  Result := 0;
end;

function ChiediChiusura(const AId: string): Integer;
begin
  Result := 0;
end;

{$ENDIF}

end.
