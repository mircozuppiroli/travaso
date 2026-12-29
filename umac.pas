unit umac;
{ L'integrazione con il Mac: un'app per ogni programma, "Apri con", doppio clic
  sui .exe, avanzamento nel Dock, notifiche e avvio insieme al Mac.
  Si compila solo sul Mac. }

{$mode objfpc}{$H+}
{$linkframework Cocoa}
{$linkframework CoreServices}
{$linkframework UserNotifications}

interface

uses ulingua, Classes, SysUtils, usistema;

{ Un'app vera in ~/Applications/Travaso: Spotlight, Dock, "Apri con". Si puo'
  chiamare da un thread. }
function CreaApp(const ADir, ANome, APng, AExe, AWine: string): Boolean;
procedure TogliApp(const AId: string);

{ L'app di Travaso installata dal dmg, o '' se gira in altro modo (da Lazarus,
  o dal dmg ancora montato): alcune cose hanno senso solo per quella. }
function AppInstallata: string;

function DoppioClicMio: Boolean;
{ False se non si puo' tornare al programma di prima, perche' non c'era. }
function MettiDoppioClic(ASi: Boolean): Boolean;

function AvvioColMac: Boolean;
procedure MettiAvvioColMac(ASi: Boolean);

procedure AvanzaDock(AQuanto: Double);     // 0..1; negativo = togli
procedure ChiediNotifiche;                 // il permesso, prima che serva
procedure Notifica(const ATitolo, ATesto: string);
procedure RichiamaAttenzione;              // l'icona nel Dock saltella
procedure NelDock(ASi: Boolean);           // finestra aperta: anche nel Dock
procedure IconaBarra(AHandle: PtrUInt);    // il bicchiere nella barra in alto
{ Chiamata quando l'utente riapre Travaso dal Dock, da Spotlight o dal Finder. }
procedure QuandoRiaperto(AChiama: TProcedure);

implementation

uses Process, BaseUnix, StrUtils, uanalisi;

const
  Mio = 'it.demicons.travaso';
  Segno = '/Contents/Resources/travaso.id';
  LsRegister = '/System/Library/Frameworks/CoreServices.framework/Frameworks/' +
    'LaunchServices.framework/Support/lsregister';

{ --- Objective-C --- }

type
  TDue = record X, Y: Double; end;
  TRett = record X, Y, W, H: Double; end;
  TF0 = function(O, S: Pointer): Pointer; cdecl;
  TF1 = function(O, S, A: Pointer): Pointer; cdecl;
  TF2 = function(O, S, A, B: Pointer): Pointer; cdecl;
  TPInt = procedure(O, S: Pointer; I: PtrInt); cdecl;
  TPBool = procedure(O, S: Pointer; B: ByteBool); cdecl;
  TPDbl = procedure(O, S: Pointer; D: Double); cdecl;
  TFDue = function(O, S: Pointer; X, Y: Double): Pointer; cdecl;
  TFRett = function(O, S: Pointer; R: TRett): Pointer; cdecl;
  TPCurva = procedure(O, S: Pointer; X, Y, X1, Y1, X2, Y2: Double); cdecl;
  TPBlocco = procedure(O, S: Pointer; Opz: PtrUInt; B: Pointer); cdecl;

procedure objc_msgSend; cdecl; external 'objc';
function sel_registerName(N: PChar): Pointer; cdecl; external 'objc';
function objc_getClass(N: PChar): Pointer; cdecl; external 'objc';
function object_getClass(O: Pointer): Pointer; cdecl; external 'objc';
function class_addMethod(C, S, F: Pointer; T: PChar): ByteBool; cdecl; external 'objc';
function object_getInstanceVariable(O: Pointer; N: PChar; out V: Pointer): Pointer; cdecl; external 'objc';

function S(const N: string): Pointer;
begin
  Result := sel_registerName(PChar(N));
end;

function C(const N: string): Pointer;
begin
  Result := objc_getClass(PChar(N));
end;

function M(O: Pointer; const N: string): Pointer;
begin
  Result := TF0(@objc_msgSend)(O, S(N));
end;

function M1(O: Pointer; const N: string; A: Pointer): Pointer;
begin
  Result := TF1(@objc_msgSend)(O, S(N), A);
end;

function Str(const T: string): Pointer;
begin
  Result := M1(C('NSString'), 'stringWithUTF8String:', PChar(T));
end;

function DaStr(O: Pointer): string;
begin
  if O = nil then Exit('');
  Result := PChar(M(O, 'UTF8String'));
end;

function App: Pointer;
begin
  Result := M(C('NSApplication'), 'sharedApplication');
end;

{ --- Chi sono --- }

function AppInstallata: string;
var b: Pointer;
begin
  b := M(C('NSBundle'), 'mainBundle');
  Result := DaStr(M(b, 'bundlePath'));
  if (DaStr(M(b, 'bundleIdentifier')) <> Mio) or not EndsStr('.app', Result) or
    StartsStr('/Volumes/', Result) or (Pos('/AppTranslocation/', Result) > 0) then Result := '';
end;

{ --- Le app dei programmi --- }

function CartellaApp: string;
begin
  Result := GetUserDir + 'Applications/Travaso/';
end;

function Riuscito(const AProg: string; const A: array of string): Boolean;
begin
  Result := FileExists(AProg) and Lancia(AProg, A);
end;

{ Tutte le app fatte da noi per quel programma, anche se rinominate. }
procedure TogliApp(const AId: string);
var r: TSearchRec; d: string;
begin
  if AId = '' then Exit;
  if FindFirst(CartellaApp + '*.app', faDirectory, r) = 0 then
  try
    repeat
      d := CartellaApp + r.Name;
      if Trim(LeggiTutto(d + Segno)) <> AId then Continue;
      Riuscito(LsRegister, ['-u', d]);
      Lancia('/bin/rm', ['-rf', '-x', '--', d]);
    until FindNext(r) <> 0;
  finally
    FindClose(r);
  end;
  fpRmdir(ExcludeTrailingPathDelimiter(CartellaApp));    // solo se e' vuota
end;

function NomePulito(const T: string): string;
var k: Char;
begin
  Result := '';
  for k in T do
    if k in ['/', ':', '\'] then Result := Result + '-'
    else if k >= ' ' then Result := Result + k;
  Result := Trim(Result);
  while StartsStr('.', Result) do Delete(Result, 1, 1);
  if Result = '' then Result := Tr('Programma');
end;

{ I tipi di file che il programma ha detto a Windows di saper aprire. }
function Estensioni(const AExe, AWine: string): TStringList;
const Mai = '|.exe|.msi|.lnk|.dll|.bat|.cmd|.com|.reg|.url|.scr|.ico|.sys|';
var
  f, chiave, exe, nome, r, v, o: string; k: Integer; t, progid, coppie: TStringList; u: UnicodeString;
  raw: RawByteString;

  procedure Metti(E: string);
  var k: Integer;
  begin
    E := LowerCase(E);
    if (Length(E) < 2) or (E[1] <> '.') or (Pos('|' + E + '|', Mai) > 0) then Exit;
    for k := 2 to Length(E) do if not (E[k] in ['a'..'z', '0'..'9', '_', '-', '+']) then Exit;
    Result.Add(Copy(E, 2, MaxInt));
  end;

begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  k := Pos('/drive_c/', AExe);
  if (k = 0) or (TrovaWine(AWine) = '') then Exit;
  exe := LowerCase('c:\' + StringReplace(Copy(AExe, k + 9, MaxInt), '/', '\', [rfReplaceAll]));
  nome := LowerCase(ExtractFileName(AExe));
  f := NomeTemporaneo;
  t := TStringList.Create; progid := TStringList.Create; coppie := TStringList.Create;
  try
    RunCommand('/usr/bin/env', ['WINEPREFIX=' + Copy(AExe, 1, Pos('/drive_c/', AExe) - 1), 'WINEDEBUG=-all',
      'WINEDLLOVERRIDES=winemenubuilder.exe=d', TrovaWine(AWine), 'reg', 'export',
      'HKEY_CLASSES_ROOT', 'Z:' + StringReplace(f, '/', '\', [rfReplaceAll]), '/y'], o);
    raw := LeggiTutto(f);
    if Length(raw) < 4 then Exit;
    SetLength(u, Length(raw) div 2 - 1);
    Move(raw[3], u[1], Length(u) * 2);                  // UTF-16, dopo il segno iniziale
    t.Text := UTF8Encode(u);
    chiave := '';
    for r in t do
    begin
      if StartsStr('[HKEY_CLASSES_ROOT\', r) then
      begin
        chiave := LowerCase(Copy(r, 20, Length(r) - 20));
        Continue;
      end;
      if StartsStr('@="', r) then
      begin
        v := LowerCase(StringReplace(Copy(r, 4, Length(r) - 4), '\\', '\', [rfReplaceAll]));
        k := Pos('\shell\', chiave);
        if (k > 0) and EndsStr('\command', chiave) and (Pos(exe, v) > 0) then
          progid.Add(Copy(chiave, 1, k - 1))
        else if StartsStr('.', chiave) and (Pos('\', chiave) = 0) then
          coppie.Add(chiave + '=' + v);
      end
      else if StartsStr('"', r) then
      begin
        v := LowerCase(Copy(r, 2, Pos('"=', r) - 2));
        if chiave = 'applications\' + nome + '\supportedtypes' then Metti(v)
        else if StartsStr('.', chiave) and EndsStr('\openwithprogids', chiave) then
          coppie.Add(Copy(chiave, 1, Pos('\', chiave) - 1) + '=' + v);
      end;
    end;
    for r in coppie do
    begin
      k := Pos('=', r);
      if progid.IndexOf(Copy(r, k + 1, MaxInt)) >= 0 then Metti(Copy(r, 1, k - 1));
    end;
  finally
    DeleteFile(f);
    t.Free; progid.Free; coppie.Free;
  end;
end;

function CreaApp(const ADir, ANome, APng, AExe, AWine: string): Boolean;
var d, a, p, id, nome, dest, tipi, x, avvia: string; e: TStringList; n: Integer;

  function Plist(const AChiave, ATipo, AValore: string): Boolean;
  begin
    Result := Riuscito('/usr/bin/plutil', ['-replace', AChiave, ATipo, AValore, p]);
  end;

begin
  Result := False;
  id := ExtractFileName(ExcludeTrailingPathDelimiter(ADir));
  avvia := ExcludeTrailingPathDelimiter(ADir) + '/avvia.sh';
  if (id = '') or not FileExists(avvia) then Exit;
  d := NomeTemporaneo;
  if not ForceDirectories(d) then Exit;
  try
    a := d + '/app.app';
    p := a + '/Contents/Info.plist';
    { L'app non fa altro che avviare il programma, e passargli i documenti. }
    x := StringReplace(StringReplace(avvia, '\', '\\', [rfReplaceAll]), '"', '\"', [rfReplaceAll]);
    ScriviTutto(d + '/avvio.applescript',
      'on run'#10'  avvia({})'#10'end run'#10 +
      'on open i_file'#10'  avvia(i_file)'#10'end open'#10 +
      'on avvia(i_file)'#10 +
      '  set c to quoted form of "' + x + '"'#10 +
      '  try'#10'    do shell script "test -x " & c'#10 +
      '  on error'#10 +
      '    display alert "' + Tr('Questo programma non è più installato.') + '" message "' + Tr('Aprilo da Travaso, oppure sposta questa app nel cestino.') + '"'#10 +
      '    return'#10'  end try'#10 +
      '  repeat with f in i_file'#10 +
      '    set c to c & " " & quoted form of POSIX path of f'#10 +
      '  end repeat'#10 +
      '  do shell script c & " >/dev/null 2>&1 </dev/null &"'#10 +
      'end avvia'#10);
    if not Riuscito('/usr/bin/osacompile', ['-o', a, d + '/avvio.applescript']) then Exit;
    { Il catalogo delle icone vincerebbe sulla nostra. }
    DeleteFile(a + '/Contents/Resources/Assets.car');
    Riuscito('/usr/bin/plutil', ['-remove', 'CFBundleIconName', p]);
    if FileExists(APng) and Riuscito('/usr/bin/sips', ['-z', '256', '256', APng, '--out', d + '/i.png']) then
      Riuscito('/usr/bin/sips', ['-s', 'format', 'icns', d + '/i.png', '--out', a + '/Contents/Resources/droplet.icns']);
    e := Estensioni(AExe, AWine);
    try
      tipi := '';
      for x in e do tipi := tipi + IfThen(tipi <> '', ',') + '"' + x + '"';
      if tipi <> '' then
        tipi := '{"CFBundleTypeName":"Documento","CFBundleTypeRole":"Viewer","LSHandlerRank":"Alternate",' +
          '"CFBundleTypeExtensions":[' + tipi + ']},';
    finally
      e.Free;
    end;
    { Qualsiasi file si puo' trascinare sull'icona, ma senza comparire ovunque. }
    tipi := '[' + tipi + '{"CFBundleTypeName":"File","CFBundleTypeRole":"Viewer","LSHandlerRank":"None",' +
      '"LSItemContentTypes":["public.data"]}]';
    nome := NomePulito(ANome);
    if not (Plist('CFBundleIdentifier', '-string', Mio + '.programma.' + id) and
      Plist('CFBundleName', '-string', nome) and Plist('CFBundleDisplayName', '-string', nome) and
      Plist('CFBundleDocumentTypes', '-json', tipi) and Plist('LSUIElement', '-bool', 'YES')) then Exit;
    Plist('NSMicrophoneUsageDescription', '-string', Tr('Lo chiede il programma Windows.'));
    Plist('NSCameraUsageDescription', '-string', Tr('Lo chiede il programma Windows.'));
    ScriviTutto(a + Segno, id + #10);
    if not Riuscito('/usr/bin/codesign', ['--force', '-s', '-', a]) then Exit;
    TogliApp(id);
    if not ForceDirectories(CartellaApp) then Exit;
    dest := CartellaApp + nome + '.app';
    n := 2;
    while DirectoryExists(dest) do
    begin
      dest := CartellaApp + nome + ' ' + IntToStr(n) + '.app';
      Inc(n);
    end;
    Result := Lancia('/bin/mv', [a, dest]);
    if Result then Riuscito(LsRegister, ['-f', dest]);
  finally
    TogliTemporanea(d);
  end;
end;

{ --- Doppio clic sui file di Windows --- }

function UTTypeCreatePreferredIdentifierForTag(AClasse, ATag, ADi: Pointer): Pointer; cdecl; external;
function LSCopyDefaultRoleHandlerForContentType(ATipo: Pointer; ARuolo: LongWord): Pointer; cdecl; external;
function LSSetDefaultRoleHandlerForContentType(ATipo: Pointer; ARuolo: LongWord; AChi: Pointer): LongInt; cdecl; external;

const
  Tutti = $FFFFFFFF;
  Exe = 'exe';

function Tipo(const AEst: string): Pointer;
begin
  Result := UTTypeCreatePreferredIdentifierForTag(Str('public.filename-extension'), Str(AEst), nil);
end;

function ChiApre(const AEst: string): string;
begin
  Result := DaStr(LSCopyDefaultRoleHandlerForContentType(Tipo(AEst), Tutti));
end;

function DoppioClicMio: Boolean;
begin
  Result := SameText(ChiApre(Exe), Mio);
end;

{ Solo i .exe: per il Mac i .msi non sono un tipo conosciuto, e li apre gia'
  Travaso perche' e' l'unico a dichiararli. }
function MettiDoppioClic(ASi: Boolean): Boolean;
var prima, ini: string; n: LongInt;
begin
  ini := Dati + 'travaso/travaso.ini';
  prima := Mio;
  if ASi then
  begin
    ForceDirectories(Dati + 'travaso');
    ScriviIniIn(ini, 'travaso', 'prima_exe', ChiApre(Exe));
  end
  else begin
    prima := LeggiIni(ini, 'travaso', 'prima_exe');
    if prima = '' then Exit(False);
  end;
  n := LSSetDefaultRoleHandlerForContentType(Tipo(Exe), Tutti, Str(prima));
  if n <> 0 then WriteLn(StdErr, 'Doppio clic sui .exe: errore ', n);
  Result := True;
end;

{ --- Avvio insieme al Mac --- }

function FileAvvio: string;
begin
  Result := GetUserDir + 'Library/LaunchAgents/' + Mio + '.plist';
end;

function AvvioColMac: Boolean;
begin
  Result := FileExists(FileAvvio);
end;

function Xml(const T: string): string;
begin
  Result := StringReplace(StringReplace(T, '&', '&amp;', [rfReplaceAll]), '<', '&lt;', [rfReplaceAll]);
end;

procedure MettiAvvioColMac(ASi: Boolean);
begin
  if not ASi then begin DeleteFile(FileAvvio); Exit; end;
  if AppInstallata = '' then Exit;
  ForceDirectories(ExtractFilePath(FileAvvio));
  ScriviTutto(FileAvvio, '<?xml version="1.0" encoding="UTF-8"?>'#10 +
    '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'#10 +
    '<plist version="1.0"><dict>'#10'<key>Label</key><string>' + Mio + '</string>'#10 +
    '<key>ProgramArguments</key><array><string>/usr/bin/open</string><string>-gj</string><string>-a</string><string>' +
    Xml(AppInstallata) + '</string><string>--args</string><string>--nascosto</string></array>'#10 +
    '<key>RunAtLoad</key><true/>'#10'</dict></plist>'#10);
end;

{ --- Dock, notifiche, barra in alto --- }

var
  BarraDock: Pointer = nil;

procedure AvanzaDock(AQuanto: Double);
var t, v: Pointer; r: TRett; d: TDue;
begin
  t := M(App, 'dockTile');
  if AQuanto < 0 then
  begin
    if BarraDock = nil then Exit;
    M1(t, 'setContentView:', nil);
    M(t, 'display');
    BarraDock := nil;
    Exit;
  end;
  if BarraDock = nil then
  begin
    d.X := 128; d.Y := 128;
    r.X := 0; r.Y := 0; r.W := d.X; r.H := d.Y;
    v := TFRett(@objc_msgSend)(M(C('NSImageView'), 'alloc'), S('initWithFrame:'), r);
    M1(v, 'setImage:', M(App, 'applicationIconImage'));
    r.X := 10; r.Y := 6; r.W := 108; r.H := 20;
    BarraDock := TFRett(@objc_msgSend)(M(C('NSProgressIndicator'), 'alloc'), S('initWithFrame:'), r);
    TPBool(@objc_msgSend)(BarraDock, S('setIndeterminate:'), False);
    TPDbl(@objc_msgSend)(BarraDock, S('setMaxValue:'), 1);
    M1(v, 'addSubview:', BarraDock);
    M1(t, 'setContentView:', v);
    M(BarraDock, 'release');
    M(v, 'release');
  end;
  TPDbl(@objc_msgSend)(BarraDock, S('setDoubleValue:'), AQuanto);
  M(t, 'display');
end;

{ Il sistema pretende un blocco a cui rispondere: resta solo nel registro. }
type
  TDescrizione = record Riservato, Grande: PtrUInt; end;
  TBlocco = record
    Isa: Pointer; Segni, Riservato: LongInt; Fai: Pointer; Descr: ^TDescrizione;
  end;
var
  ClasseBlocco: Pointer; external name '__NSConcreteGlobalBlock';
  Descr: TDescrizione = (Riservato: 0; Grande: SizeOf(TBlocco));
  Blocco: TBlocco;

procedure Risposta(ABlocco: Pointer; ASi: ByteBool; AErrore: Pointer); cdecl;
begin
  if AErrore <> nil then WriteLn(StdErr, 'Notifiche: ', DaStr(M(AErrore, 'localizedDescription')));
end;

procedure ChiediNotifiche;
begin
  { Fuori da un'app firmata questa chiamata farebbe cadere il programma. }
  if AppInstallata = '' then Exit;
  Blocco.Isa := @ClasseBlocco;
  Blocco.Segni := 1 shl 28;
  Blocco.Fai := @Risposta;
  Blocco.Descr := @Descr;
  TPBlocco(@objc_msgSend)(M(C('UNUserNotificationCenter'), 'currentNotificationCenter'),
    S('requestAuthorizationWithOptions:completionHandler:'), 7, @Blocco);
end;

procedure Notifica(const ATitolo, ATesto: string);
type TF3 = function(O, S, A, B, C: Pointer): Pointer; cdecl;
var n, r: Pointer;
begin
  if AppInstallata = '' then Exit;
  n := M(M(C('UNMutableNotificationContent'), 'new'), 'autorelease');
  M1(n, 'setTitle:', Str(ATitolo));
  M1(n, 'setBody:', Str(ATesto));
  M1(n, 'setSound:', M(C('UNNotificationSound'), 'defaultSound'));
  r := TF3(@objc_msgSend)(C('UNNotificationRequest'), S('requestWithIdentifier:content:trigger:'),
    Str('travaso'), n, nil);
  TF2(@objc_msgSend)(M(C('UNUserNotificationCenter'), 'currentNotificationCenter'),
    S('addNotificationRequest:withCompletionHandler:'), r, nil);
end;

procedure RichiamaAttenzione;
begin
  TPInt(@objc_msgSend)(App, S('requestUserAttention:'), 10);
end;

procedure NelDock(ASi: Boolean);
begin
  TPInt(@objc_msgSend)(App, S('setActivationPolicy:'), Ord(not ASi));
  if ASi then TPBool(@objc_msgSend)(App, S('activateIgnoringOtherApps:'), True);
end;

{ Un bicchiere disegnato a tratto: il Mac lo colora da se', chiaro o scuro. }
procedure IconaBarra(AHandle: PtrUInt);
var i, b, voce: Pointer;

  procedure Vai(X, Y: Double);
  begin
    TFDue(@objc_msgSend)(b, S('moveToPoint:'), X, Y);
  end;

  procedure Linea(X, Y: Double);
  begin
    TFDue(@objc_msgSend)(b, S('lineToPoint:'), X, Y);
  end;

  procedure Curva(X, Y, X1, Y1, X2, Y2: Double);
  begin
    TPCurva(@objc_msgSend)(b, S('curveToPoint:controlPoint1:controlPoint2:'), X, Y, X1, Y1, X2, Y2);
  end;

begin
  if (AHandle = 0) or (object_getInstanceVariable(Pointer(AHandle), 'statusitem', voce) = nil) or (voce = nil) then Exit;
  i := TFDue(@objc_msgSend)(M(C('NSImage'), 'alloc'), S('initWithSize:'), 18, 18);
  M(i, 'lockFocus');
  M(M(C('NSColor'), 'blackColor'), 'set');
  b := M(C('NSBezierPath'), 'bezierPath');
  TPDbl(@objc_msgSend)(b, S('setLineWidth:'), 1.4);
  TPInt(@objc_msgSend)(b, S('setLineCapStyle:'), 1);
  Vai(4.5, 16);                                          // la coppa
  Curva(9, 6.5, 4, 10, 5.5, 6.5);
  Curva(13.5, 16, 12.5, 6.5, 14, 10);
  Linea(4.5, 16);
  Vai(9, 6.5); Linea(9, 2);                              // il gambo e la base
  Vai(5.5, 2); Linea(12.5, 2);
  M(b, 'stroke');
  b := M(C('NSBezierPath'), 'bezierPath');               // il vino
  Vai(5, 11.5);
  Curva(9, 7, 5.4, 8.5, 6.8, 7);
  Curva(13, 11.5, 11.2, 7, 12.6, 8.5);
  M(b, 'closePath');
  M(b, 'fill');
  M(i, 'unlockFocus');
  TPBool(@objc_msgSend)(i, S('setTemplate:'), True);
  b := M(voce, 'button');
  M1(b, 'setImage:', i);
  M1(b, 'setToolTip:', Str('Travaso'));
  M(i, 'release');
end;

var
  Riaperto: TProcedure = nil;

function Riapri(ASelf, ASel, AApp: Pointer; AVisibili: ByteBool): ByteBool; cdecl;
begin
  if Assigned(Riaperto) then Riaperto();
  Result := False;
end;

procedure QuandoRiaperto(AChiama: TProcedure);
var d: Pointer;
begin
  Riaperto := AChiama;
  d := M(App, 'delegate');
  if d = nil then Exit;
  class_addMethod(object_getClass(d), S('applicationShouldHandleReopen:hasVisibleWindows:'), @Riapri, 'c@:@c');
  M1(App, 'setDelegate:', nil);                          // AppKit si segna i metodi che trova
  M1(App, 'setDelegate:', d);
end;

end.
