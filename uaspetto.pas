unit uaspetto;
{ I programmi Windows prendono carattere, simboli, colori, misure e cartelle
  del desktop Linux. Si rifa' a ogni avvio (travaso --aspetto <ambiente>), ma
  Wine viene toccato solo se nel frattempo il tema e' cambiato. }

{$mode objfpc}{$H+}

interface

{ Da chiamare prima di Application.Initialize. Falso = lasciato com'era. }
function Aspetto(const APrefix: string): Boolean;
{ Documenti, Scaricati... del programma sono quelli dell'utente. }
procedure CollegaCartelle(const APrefix: string);
{ Durante un'installazione la Scrivania e' finta: i collegamenti che i setup
  ci lasciano non devono finire su quella vera. }
procedure ScrivaniaFinta(const APrefix: string);

implementation

{$IF defined(LCLGtk3) or defined(DARWIN)}

uses Classes, SysUtils, StrUtils, Math, BaseUnix, Process, usistema
  {$IFDEF LCLGtk3}, LazGLib2, LazGObject2, LazGdk3, LazPango1, LazGtk3{$ENDIF};

type
  TColore = record R, G, B: Double; end;

  TTema = record
    Carattere: string;
    Punti: Double;
    Dpi: Integer;
    Largo: Boolean;        // piu' largo di quello di Windows: le scritte uscirebbero
    Fondo, Testo, Base, TestoBase, Scelto, TestoScelto: TColore;
  end;

const
  {$IFDEF DARWIN}
  Simboli = 'Apple Symbols';
  Normale = 'Arial';           // misure uguali a quelle che i programmi si aspettano
  {$ELSE}
  G_TYPE_INT = TGType(6 shl 2);
  G_TYPE_STRING = TGType(16 shl 2);
  Simboli = 'DejaVu Sans';
  Normale = 'Liberation Sans';
  {$ENDIF}

{$IFDEF DARWIN}
type
  TGUserDirectory = (G_USER_DIRECTORY_DESKTOP, G_USER_DIRECTORY_DOCUMENTS,
    G_USER_DIRECTORY_DOWNLOAD, G_USER_DIRECTORY_MUSIC, G_USER_DIRECTORY_PICTURES,
    G_USER_DIRECTORY_VIDEOS);

function g_get_user_special_dir(ACartella: TGUserDirectory): string;
const Nomi: array[TGUserDirectory] of string = ('Desktop', 'Documents', 'Downloads',
  'Music', 'Pictures', 'Movies');
begin
  Result := GetEnvironmentVariable('HOME') + '/' + Nomi[ACartella];
end;
{$ENDIF}

function Rgb(R, G, B: Double): TColore;
begin
  Result.R := R; Result.G := G; Result.B := B;
end;

function Mescola(const A, B: TColore; Q: Double): TColore;
begin
  Result := Rgb(A.R + (B.R - A.R) * Q, A.G + (B.G - A.G) * Q, A.B + (B.B - A.B) * Q);
end;

function Luce(const C: TColore): Double;
begin
  Result := 0.299 * C.R + 0.587 * C.G + 0.114 * C.B;
end;

function Scritto(const C: TColore): string;
begin
  Result := Format('%d %d %d', [Round(EnsureRange(C.R, 0, 1) * 255),
    Round(EnsureRange(C.G, 0, 1) * 255), Round(EnsureRange(C.B, 0, 1) * 255)]);
end;

{$IFDEF DARWIN}
{ I colori di macOS, chiaro o scuro. Il carattere di sistema del Mac non e'
  offerto ai programmi Windows: Helvetica Neue e' il piu' vicino. }
function LeggiTema(var T: TTema): Boolean;
var o: string;
begin
  Result := True;
  T.Carattere := 'Helvetica Neue';
  T.Punti := 10;
  T.Dpi := 96;
  T.Largo := False;
  T.TestoScelto := Rgb(1, 1, 1);
  if RunCommand('/usr/bin/defaults', ['read', '-g', 'AppleInterfaceStyle'], o, [poStderrToOutPut])
    and (Trim(o) = 'Dark') then
  begin
    T.Fondo := Rgb(0.196, 0.196, 0.196); T.Testo := Rgb(0.88, 0.88, 0.88);
    T.Base := Rgb(0.118, 0.118, 0.118); T.TestoBase := T.Testo;
    T.Scelto := Rgb(0, 0.345, 0.816);
  end
  else
  begin
    T.Fondo := Rgb(0.925, 0.925, 0.925); T.Testo := Rgb(0, 0, 0);
    T.Base := Rgb(1, 1, 1); T.TestoBase := T.Testo;
    T.Scelto := Rgb(0, 0.388, 0.882);
  end;
end;
{$ELSE}
function LeggiTema(var T: TTema): Boolean;
var w: PGtkWidget; ctx: PGtkStyleContext; s: PGtkSettings; v: TGValue; d: PPangoFontDescription;

  function Colore(const N: string; const ASeNo: TColore): TColore;
  var c: TGdkRGBA;
  begin
    Result := ASeNo;
    if gtk_style_context_lookup_color(ctx, Pgchar(PChar(N)), @c) and (c.alpha > 0.5) then
      Result := Rgb(c.red, c.green, c.blue);
  end;

  function Larghezza(const AFont: string): Integer;
  var l: PPangoLayout; f: PPangoFontDescription; h: gint;
  begin
    l := gtk_widget_create_pango_layout(w, 'Impostazioni generali, Numero di telefono: Annulla Salva');
    f := pango_font_description_from_string(Pgchar(AFont + ' 60'));
    pango_layout_set_font_description(l, f);
    pango_layout_get_pixel_size(l, @Result, @h);
    pango_font_description_free(f);
    g_object_unref(PGObject(l));
  end;

begin
  Result := gtk_init_check(nil, nil);
  if not Result then Exit;
  s := gtk_settings_get_default;
  if s = nil then Exit(False);
  w := PGtkWidget(gtk_window_new(GTK_WINDOW_TOPLEVEL));
  ctx := gtk_widget_get_style_context(w);

  FillChar(v, SizeOf(v), 0);
  g_value_init(@v, G_TYPE_STRING);
  g_object_get_property(PGObject(s), 'gtk-font-name', @v);
  d := pango_font_description_from_string(g_value_get_string(@v));
  T.Carattere := pango_font_description_get_family(d);
  if Pos(',', T.Carattere) > 0 then T.Carattere := Copy(T.Carattere, 1, Pos(',', T.Carattere) - 1);
  T.Punti := pango_font_description_get_size(d) / PANGO_SCALE;
  pango_font_description_free(d);
  g_value_unset(@v);

  FillChar(v, SizeOf(v), 0);
  g_value_init(@v, G_TYPE_INT);
  g_object_get_property(PGObject(s), 'gtk-xft-dpi', @v);
  T.Dpi := Round(g_value_get_int(@v) / 1024);
  g_value_unset(@v);
  if T.Dpi < 72 then T.Dpi := 96;
  T.Dpi := EnsureRange(T.Dpi * Max(1, gtk_widget_get_scale_factor(w)), 96, 384);

  if T.Carattere <> '' then
    T.Largo := Larghezza(T.Carattere) > Larghezza(Normale) * 1.04;

  T.Fondo := Colore('theme_bg_color', Rgb(0.96, 0.96, 0.96));
  T.Testo := Colore('theme_fg_color', Rgb(0, 0, 0));
  T.Base := Colore('theme_base_color', Rgb(1, 1, 1));
  T.TestoBase := Colore('theme_text_color', T.Testo);
  T.Scelto := Colore('theme_selected_bg_color', Rgb(0.21, 0.52, 0.89));
  T.TestoScelto := Colore('theme_selected_fg_color', Rgb(1, 1, 1));
  { Un tema fatto male non deve rendere i programmi illeggibili. }
  if (Abs(Luce(T.Fondo) - Luce(T.Testo)) < 0.35) or (Abs(Luce(T.Base) - Luce(T.TestoBase)) < 0.35) then
  begin
    T.Fondo := Rgb(0.96, 0.96, 0.96); T.Base := Rgb(1, 1, 1);
    T.Testo := Rgb(0, 0, 0); T.TestoBase := T.Testo;
  end;
  if Abs(Luce(T.Scelto) - Luce(T.TestoScelto)) < 0.25 then
    if Luce(T.Scelto) > 0.6 then T.TestoScelto := Rgb(0, 0, 0) else T.TestoScelto := Rgb(1, 1, 1);
  gtk_widget_destroy(w);
end;
{$ENDIF}

function Esa(const AByte: RawByteString): string;
var i: Integer;
begin
  Result := '';
  for i := 1 to Length(AByte) do
    Result := Result + IfThen(i > 1, ',') + LowerCase(IntToHex(Ord(AByte[i]), 2));
end;

function Largo16(const S: string): RawByteString;
var u: UnicodeString;
begin
  u := UTF8Decode(S);
  SetLength(Result, Length(u) * 2);
  if u <> '' then Move(u[1], Result[1], Length(Result));
end;

{ La struttura LOGFONTW, com'e' nel registro di Windows. }
function LogFont(const ANome: string; APixel: Integer): string;
var b: RawByteString; h, p: LongInt;
begin
  SetLength(b, 28);
  FillChar(b[1], 28, 0);
  h := -APixel;
  p := 400;
  Move(h, b[1], 4);
  Move(p, b[17], 4);
  b[24] := #1;                       // tutti gli alfabeti
  b[27] := #5;                       // scritte lisce
  b := b + Copy(Largo16(ANome), 1, 62);
  while Length(b) < 92 do b := b + #0;
  Result := 'hex:' + Esa(b);
end;

function Registro(const T: TTema): string;
{ Elenchi con SplitString: FPC 3.2 in "for s in ['ab', 'abc']" taglia ogni voce
  alla lunghezza della prima. }
const NL = #13#10;
var s, n, stretto: string; px: Integer; scuro: Boolean; rilievo, ombra, spento: TColore;

  procedure Chiave(const K: string);
  begin
    s := s + NL + '[' + K + ']' + NL;
  end;

  procedure Voce(const K, V: string);
  begin
    s := s + '"' + K + '"="' + V + '"' + NL;
  end;

  procedure Numero(const K: string; V: Integer);
  begin
    s := s + '"' + K + '"=dword:' + LowerCase(IntToHex(V, 8)) + NL;
  end;

  { I segni che il carattere non ha si prendono da questi. }
  procedure Collegati(const N: string);
  begin
    s := s + '"' + N + '"=hex(7):' + Esa(Largo16(
      {$IFDEF DARWIN}
      'Apple Symbols.ttf,Apple Symbols'#0 +
      'Arial Unicode.ttf,Arial Unicode MS'#0#0
      {$ELSE}
      'DejaVuSans.ttf,DejaVu Sans'#0 +
      'NotoSansSymbols2-Regular.ttf,Noto Sans Symbols2'#0 +
      'NotoSansSymbols-Regular.ttf,Noto Sans Symbols'#0#0
      {$ENDIF})) + NL;
  end;

begin
  s := 'Windows Registry Editor Version 5.00' + NL;
  { Caratteri. Le finestre vecchie hanno spazi su misura: li' un carattere
    largo non si mette. }
  stretto := T.Carattere;
  if T.Largo then stretto := Normale;
  Chiave('HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\FontSubstitutes');
  for n in SplitString('Tahoma|MS Shell Dlg|MS Shell Dlg 2|MS Sans Serif|Microsoft Sans Serif', '|') do
    Voce(n, stretto);
  for n in SplitString('Segoe UI|Segoe UI Variable', '|') do Voce(n, T.Carattere);
  { Simboli: Linux non ha quelli di Windows, ma questi hanno gli stessi segni. }
  for n in SplitString('Segoe UI Symbol|Segoe UI Emoji|Lucida Sans Unicode', '|') do Voce(n, Simboli);
  Chiave('HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\FontLink\SystemLink');
  { Wine cerca il nome completo, che per molti caratteri e' "Ubuntu Regular". }
  for n in SplitString('| Regular| Bold| Medium| Book', '|') do Collegati(T.Carattere + n);
  Collegati(Normale + ' Bold');
  Collegati(Normale);
  Collegati(Simboli);

  { Misure: quelle del desktop, ma vicine a quelle che il programma si aspetta. }
  { Wine ingrandisce da se': qui la misura e' quella a schermo normale. }
  px := Round(EnsureRange(T.Punti, 9, 10) * 96 / 72);
  Chiave('HKEY_CURRENT_USER\Control Panel\Desktop');
  Numero('LogPixels', T.Dpi);
  Voce('FontSmoothing', '2');
  Numero('FontSmoothingType', 2);
  Chiave('HKEY_CURRENT_USER\Control Panel\Desktop\WindowMetrics');
  Numero('AppliedDPI', T.Dpi);
  for n in SplitString('MessageFont|MenuFont|StatusFont|CaptionFont|SmCaptionFont|IconFont', '|') do
    s := s + '"' + n + '"=' + LogFont(T.Carattere, px) + NL;
  Voce('MenuHeight', '-330');
  Voce('MenuWidth', '-330');

  { Colori. }
  scuro := Luce(T.Fondo) < 0.5;
  if scuro then rilievo := Mescola(T.Fondo, T.Testo, 0.12) else rilievo := Rgb(1, 1, 1);
  ombra := Mescola(T.Fondo, T.Testo, 0.32);
  spento := Mescola(T.Fondo, T.Testo, 0.5);
  Chiave('HKEY_CURRENT_USER\Control Panel\Colors');
  for n in SplitString('ButtonFace|ButtonAlternateFace|MenuBar|ActiveBorder|InactiveBorder', '|') do
    Voce(n, Scritto(T.Fondo));
  for n in SplitString('ButtonText|MenuText|InfoText|TitleText', '|') do Voce(n, Scritto(T.Testo));
  for n in SplitString('Window|Menu|InfoWindow', '|') do Voce(n, Scritto(T.Base));
  Voce('WindowText', Scritto(T.TestoBase));
  for n in SplitString('Hilight|MenuHilight', '|') do Voce(n, Scritto(T.Scelto));
  Voce('HilightText', Scritto(T.TestoScelto));
  { La barra dei pannellini, che Wine disegna da se'. }
  for n in SplitString('ActiveTitle|GradientActiveTitle|InactiveTitle|GradientInactiveTitle', '|') do
    Voce(n, Scritto(T.Fondo));
  Voce('InactiveTitleText', Scritto(spento));
  Voce('ButtonHilight', Scritto(rilievo));
  Voce('ButtonLight', Scritto(Mescola(T.Fondo, T.Testo, 0.08)));
  Voce('ButtonShadow', Scritto(ombra));
  Voce('ButtonDkShadow', Scritto(Mescola(T.Fondo, T.Testo, IfThen(scuro, 0.2, 0.55))));
  Voce('WindowFrame', Scritto(ombra));
  Voce('GrayText', Scritto(spento));
  Voce('Scrollbar', Scritto(Mescola(T.Fondo, T.Testo, 0.05)));
  Voce('AppWorkSpace', Scritto(Mescola(T.Fondo, T.Testo, 0.15)));
  { I pulsanti disegnati di Wine esistono solo chiari: al buio si usano quelli
    semplici, che seguono i colori. }
  Chiave('HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\ThemeManager');
  Voce('ThemeActive', IfThen(scuro, '0', '1'));
  Chiave('HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize');
  Numero('AppsUseLightTheme', Ord(not scuro));
  Numero('SystemUsesLightTheme', Ord(not scuro));
  Result := s;
end;

function Utenti(const APrefix: string): TStringArray;
var u: string; sr: TSearchRec;
begin
  Result := nil;
  u := APrefix + '/drive_c/users/';
  if FindFirst(u + '*', faDirectory, sr) = 0 then
  repeat
    if (sr.Name <> '.') and (sr.Name <> '..') and not SameText(sr.Name, 'Public') then
      Insert(u + sr.Name + '/', Result, Length(Result));
  until FindNext(sr) <> 0;
  FindClose(sr);
end;

const Finta = 'Desktop.travaso';

procedure Collega(const AUtente, ANome: string; ACartella: TGUserDirectory);
var vera, l: string; st: stat;
begin
  vera := g_get_user_special_dir(ACartella);
  if (vera = '') or not DirectoryExists(vera) then Exit;
  l := AUtente + ANome;
  if fpLStat(l, st) = 0 then
    if fpS_ISLNK(st.st_mode) then
    begin
      if fpReadLink(l) = vera then Exit;
      fpUnlink(l);
    end
    { Una cartella vera: se e' vuota si puo' sostituire, se no resta. }
    else if fpRmdir(l) <> 0 then
    begin
      if (ANome <> 'Desktop') or DirectoryExists(AUtente + Finta) then Exit;
      if fpRename(l, AUtente + Finta) <> 0 then Exit;
    end;
  fpSymlink(PChar(vera), PChar(l));
end;

{ Nelle finestre "Apri" e "Salva", sotto Preferiti, con il nome che hanno qui. }
procedure Preferita(const AUtente: string; ACartella: TGUserDirectory);
var vera, l: string;
begin
  vera := ExcludeTrailingPathDelimiter(g_get_user_special_dir(ACartella));
  if (vera = '') or (vera = GetUserDir) or not DirectoryExists(vera) then Exit;
  l := AUtente + 'Favorites/' + ExtractFileName(vera);
  if fpReadLink(l) = vera then Exit;
  if fpReadLink(l) <> '' then fpUnlink(l);
  ForceDirectories(AUtente + 'Favorites');
  fpSymlink(PChar(vera), PChar(l));
end;

procedure CollegaCartelle(const APrefix: string);
var u, m: string;
begin
  { Il segno di un'installazione interrotta a meta' non vale per sempre. }
  m := APrefix + '/installazione';
  if FileExists(m) and (Now - FileDateToDateTime(FileAge(m)) > 3 / 24) then DeleteFile(m);
  for u in Utenti(APrefix) do
  begin
    Collega(u, 'Documents', G_USER_DIRECTORY_DOCUMENTS);
    Collega(u, 'Downloads', G_USER_DIRECTORY_DOWNLOAD);
    Collega(u, 'Pictures', G_USER_DIRECTORY_PICTURES);
    Collega(u, 'Music', G_USER_DIRECTORY_MUSIC);
    Collega(u, 'Videos', G_USER_DIRECTORY_VIDEOS);
    Preferita(u, G_USER_DIRECTORY_DOCUMENTS);
    Preferita(u, G_USER_DIRECTORY_DOWNLOAD);
    Preferita(u, G_USER_DIRECTORY_PICTURES);
    Preferita(u, G_USER_DIRECTORY_MUSIC);
    Preferita(u, G_USER_DIRECTORY_VIDEOS);
    if not FileExists(m) then Collega(u, 'Desktop', G_USER_DIRECTORY_DESKTOP);
  end;
end;

procedure ScrivaniaFinta(const APrefix: string);
var u: string;
begin
  for u in Utenti(APrefix) do
  begin
    if fpReadLink(u + 'Desktop') <> '' then fpUnlink(u + 'Desktop');
    if DirectoryExists(u + 'Desktop') then Continue;
    if fpRename(u + Finta, u + 'Desktop') <> 0 then CreateDir(u + 'Desktop');
  end;
end;

var t: TTema;

function Aspetto(const APrefix: string): Boolean;
var s, f, w: string; p: TProcess; i: Integer;
begin
  Result := False;
  if not DirectoryExists(APrefix + '/drive_c/windows') then Exit;
  CollegaCartelle(APrefix);
  w := TrovaWine(VersioneDi(APrefix));
  if (w = '') or not LeggiTema(t) or (t.Carattere = '') then Exit;
  { L'ha scelto l'utente in "Valuta Malfunzionamenti". }
  if FileExists(APrefix + '/caratteri_semplici') then t.Carattere := Normale;
  s := Registro(t);
  f := APrefix + '/aspetto.reg';
  if LeggiTutto(f) = #$FF#$FE + Largo16(s) then Exit(True);
  ScriviTutto(f + '.nuovo', #$FF#$FE + Largo16(s));
  p := TProcess.Create(nil);
  try
    p.Executable := w;
    p.Parameters.Add('regedit');
    p.Parameters.Add('/S');
    p.Parameters.Add('Z:' + StringReplace(f + '.nuovo', '/', '\', [rfReplaceAll]));
    for i := 1 to GetEnvironmentVariableCount do
      if not StartsStr('WINE', GetEnvironmentString(i)) then p.Environment.Add(GetEnvironmentString(i));
    p.Environment.Add('WINEPREFIX=' + APrefix);
    p.Environment.Add('WINEARCH=win64');
    p.Environment.Add('WINEDEBUG=-all');
    p.Environment.Add('WINEDLLOVERRIDES=winemenubuilder.exe=d');
    p.Options := [poWaitOnExit];
    p.Execute;
    Result := p.ExitStatus = 0;
  finally
    p.Free;
  end;
  if Result then fpRename(f + '.nuovo', f) else DeleteFile(f + '.nuovo');
end;

{$ELSE}

{ Queste routine leggono e applicano il tema GTK del desktop Linux. Su altri
  sistemi non sono applicabili; manteniamo le entry point per i chiamanti. }
function Aspetto(const APrefix: string): Boolean;
begin
  Result := False;
end;

procedure CollegaCartelle(const APrefix: string);
begin
end;

procedure ScrivaniaFinta(const APrefix: string);
begin
end;

{$ENDIF}

end.
