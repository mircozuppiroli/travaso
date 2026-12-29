unit uappimage;
{ Riconosce un AppImage e ne legge nome e icona senza avviarlo. }

{$mode objfpc}{$H+}

interface

type
  TDatiApp = record
    Nome, Commento, Categorie, Mime, Classe, Argomenti: string;
    Versione: string;       // '' se non la dice
    Terminale: Boolean;
    HaVoce: Boolean;        // contiene la sua voce di menu
    Icona: string;          // file estratto (png o svg), o ''
  end;

{ '' se e' un AppImage adatto a questo computer, altrimenti il motivo.
  E = True se comunque si tratta di un AppImage o di un programma Linux. }
function ControllaAppImage(const AFile: string; out E: Boolean): string;

{ Legge i dati estraendo in ADir solo i pochi file che servono.
  AAvvia = False: mai eseguire nulla del file (prima che l'utente dica si'). }
function LeggiAppImage(const AFile, ADir: string; AAvvia: Boolean): TDatiApp;

implementation

uses ulingua, Classes, SysUtils, StrUtils, Process, BaseUnix, usistema;

function FileSize(const F: string): Int64;
var st: stat;
begin
  if fpStat(F, st) = 0 then Result := st.st_size else Result := 0;
end;

type
  TIntesta = array[0..63] of Byte;

function Intesta(const AFile: string; out B: TIntesta): Boolean;
var s: TFileStream;
begin
  FillChar(B, SizeOf(B), 0);
  Result := False;
  try
    s := TFileStream.Create(AFile, fmOpenRead or fmShareDenyNone);
    try
      Result := s.Read(B, SizeOf(B)) = SizeOf(B);
    finally
      s.Free;
    end;
  except
    on EStreamError do ;
  end;
end;

function ControllaAppImage(const AFile: string; out E: Boolean): string;
var b: TIntesta; m: Integer;
begin
  Result := '';
  E := Intesta(AFile, b) and (b[0] = $7F) and (b[1] = Ord('E')) and (b[2] = Ord('L')) and (b[3] = Ord('F'));
  if not E then Exit;
  if (b[8] <> Ord('A')) or (b[9] <> Ord('I')) or not (b[10] in [1, 2]) then
    Exit(Tr('è un programma Linux, ma non un AppImage: non so come installarlo'));
  m := b[18] or (b[19] shl 8);
  {$IFDEF CPUX86_64}
  if not (m in [$3E, $03]) then
  {$ELSE}
  if m <> $B7 then
  {$ENDIF}
    Result := Tr('è fatto per un processore diverso da quello di questo computer');
end;

{ Dove finisce l'avviatore e comincia l'archivio. }
function Inizio(const B: TIntesta): Int64;
begin
  if B[4] = 2 then
    Result := PInt64(@B[40])^ + Int64(PWord(@B[58])^) * PWord(@B[60])^
  else
    Result := Int64(PCardinal(@B[32])^) + Int64(PWord(@B[46])^) * PWord(@B[48])^;
end;

procedure Estrai(const AFile, ADir: string; AAvvia: Boolean; const APosto: Int64;
  const AModelli: array of string);
var c, m: string; o: AnsiString;
begin
  if Trova('unsquashfs') <> '' then
  begin
    c := 'exec unsquashfs -no-progress -no-xattrs -f -d ' + Quota(ADir + '/squashfs-root') + ' -o ' +
      IntToStr(APosto) + ' ' + Quota(AFile);
    for m in AModelli do c := c + ' ' + Quota(m);
    RunCommand('/bin/sh', ['-c', c + ' >/dev/null 2>&1'], o);
  end
  else if AAvvia then
    { L'avviatore dell'AppImage sa estrarre da solo, un modello alla volta. }
    for m in AModelli do
      RunCommand('/bin/sh', ['-c', 'cd ' + Quota(ADir) + ' && exec timeout 60 ' + Quota(AFile) +
        ' --appimage-extract ' + Quota(m) + ' >/dev/null 2>&1'], o);
end;

{ I collegamenti si saltano: potrebbero puntare fuori dalla cartella. }
procedure FileVeri(const D: string; L: TStrings; Prof: Integer = 0);
var r: TSearchRec; st: stat;
begin
  if Prof > 12 then Exit;
  if FindFirst(D + '*', faAnyFile or faSymLink, r) = 0 then
  repeat
    if (r.Name = '.') or (r.Name = '..') then Continue;
    if fpLStat(D + r.Name, st) <> 0 then Continue;
    if fpS_ISDIR(st.st_mode) then FileVeri(D + r.Name + '/', L, Prof + 1)
    else if fpS_ISREG(st.st_mode) then L.Add(D + r.Name);
  until FindNext(r) <> 0;
  FindClose(r);
end;

function LeggiAppImage(const AFile, ADir: string; AAvvia: Boolean): TDatiApp;
var b: TIntesta; l, d: TStringList; f, s, ico, lin: string; dentro: Boolean; peso, meglio: Int64;
  posto: Int64;

  function Valore(const K: string): string;
  begin
    Result := '';
    if d.IndexOfName(K) >= 0 then Result := Trim(d.Values[K]);
  end;

begin
  Result := Default(TDatiApp);
  Result.Nome := ChangeFileExt(ExtractFileName(AFile), '');
  if not Intesta(AFile, b) then Exit;
  posto := Inizio(b);
  ForceDirectories(ADir);
  Estrai(AFile, ADir, AAvvia, posto, ['*.desktop']);
  l := TStringList.Create;
  d := TStringList.Create;
  try
    FileVeri(ADir + '/squashfs-root/', l);
    for f in l do
      if SameText(ExtractFileExt(f), '.desktop') then
      begin
        dentro := False;
        Result.HaVoce := True;
        for s in SplitString(LeggiTutto(f), #10) do
        begin
          if StartsStr('[', s) then dentro := Trim(s) = '[Desktop Entry]'
          else if dentro and (Pos('=', s) > 1) then d.Add(Trim(Copy(s, 1, Pos('=', s) - 1)) + '=' + Trim(Copy(s, Pos('=', s) + 1, 2000)));
        end;
        Break;
      end;
    { Nella lingua dell'utente, se c'e'. }
    lin := IfThen(Inglese, 'en', 'it');
    if Valore('Name') <> '' then Result.Nome := Valore('Name');
    if Valore('Name[' + lin + ']') <> '' then Result.Nome := Valore('Name[' + lin + ']');
    Result.Commento := Valore('Comment');
    if Valore('Comment[' + lin + ']') <> '' then Result.Commento := Valore('Comment[' + lin + ']');
    Result.Categorie := Valore('Categories');
    Result.Mime := Valore('MimeType');
    Result.Versione := Valore('X-AppImage-Version');
    Result.Classe := Valore('StartupWMClass');
    Result.Terminale := SameText(Valore('Terminal'), 'true');
    { Exec=nome --opzione %U: tengo solo le opzioni. }
    s := Valore('Exec');
    if StartsStr('"', s) then Delete(s, 1, PosEx('"', s, 2)) else
      if Pos(' ', s) > 0 then Delete(s, 1, Pos(' ', s)) else s := '';
    for f in SplitString(s, ' ') do
      if (f <> '') and (f[1] <> '%') then Result.Argomenti := Trim(Result.Argomenti + ' ' + f);
    ico := ChangeFileExt(ExtractFileName(Valore('Icon')), '');
    if MatchText(ExtractFileExt(Valore('Icon')), ['.png', '.svg']) = False then ico := ExtractFileName(Valore('Icon'));

    if ico <> '' then
      Estrai(AFile, ADir, AAvvia, posto, ['.DirIcon', ico + '.png', ico + '.svg', 'usr/share/icons', 'usr/share/pixmaps'])
    else
      Estrai(AFile, ADir, AAvvia, posto, ['.DirIcon']);
    l.Clear;
    FileVeri(ADir + '/squashfs-root/', l);
    { La piu' grande fra i PNG con quel nome; se no SVG; se no .DirIcon. }
    meglio := 0;
    for f in l do
    begin
      peso := 0;
      s := ExtractFileName(f);
      if (ico <> '') and SameText(s, ico + '.png') then peso := 1000 + FileSize(f)
      else if (ico <> '') and SameText(s, ico + '.svg') then peso := 900
      else if s = '.DirIcon' then peso := 500;
      if peso > meglio then begin meglio := peso; Result.Icona := f; end;
    end;
  finally
    d.Free; l.Free;
  end;
end;

end.
