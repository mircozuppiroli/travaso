unit upacchetti;
{ I pacchetti di Linux trascinati su Travaso. Un .deb si installa solo se la
  prova simulata di apt dice che si puo' senza togliere altro; un .rpm mai, e non
  si converte. Quando non va, si cerca lo stesso programma nel catalogo della
  distribuzione e su Flathub. }

{$mode objfpc}{$H+}

interface

uses ulinux;

type
  TPacco = (paNo, paDeb, paRpm);

{ Lo dice il contenuto del file, non il nome. }
function GenerePacco(const AFile: string): TPacco;
{ Il nome scritto nel pacchetto, o ''. }
function NomePacco(const AFile: string; AGenere: TPacco): string;
{ Che cosa si puo' fare: Modo = mFile, si installa quel file; un altro Modo, e'
  l'equivalente trovato; mNessuno, niente. Frase lo spiega. Legge e simula: non
  cambia niente e non chiede password. }
function EsaminaPacco(const AFile: string; AGenere: TPacco): TVersione;
{ La voce di menu messa da un pacchetto installato, o ''. }
function VoceDelPacchetto(const AId: string): string;

implementation

uses ulingua, Classes, SysUtils, StrUtils, Process, usistema;

type
  TDati = record
    Nome, Versione, Arch, Autore, Descr: string;
    Titolo, Icona, Tema: string;       // dalla sua voce di menu
    Voce: Boolean;
  end;

function GenerePacco(const AFile: string): TPacco;
var f: TFileStream; b: array[0..20] of Char;
begin
  Result := paNo;
  if DirectoryExists(AFile) then Exit;
  try
    f := TFileStream.Create(AFile, fmOpenRead or fmShareDenyNone);
    try
      if f.Read(b, SizeOf(b)) < SizeOf(b) then Exit;
      if b = '!<arch>'#10'debian-binary' then Result := paDeb
      else if Copy(b, 1, 4) = #$ED#$AB#$EE#$DB then Result := paRpm;
    finally
      f.Free;
    end;
  except
    on E: EStreamError do ;
  end;
end;

function Righe(const S: string): TStringArray;
begin
  Result := SplitString(S, #10);
end;

{ Un comando con i messaggi in inglese, per leggerli. AUscita: tutto insieme. }
function Chiede(const AProg: string; const AArgs: array of string; out AUscita: string): Integer;
var p: TProcess; a: string; i, n: Integer; b: array[0..8191] of Char;
begin
  Result := 127;
  AUscita := '';
  if Trova(AProg) = '' then Exit;
  p := TProcess.Create(nil);
  try
    p.Executable := Trova(AProg);
    for a in AArgs do p.Parameters.Add(a);
    for i := 1 to GetEnvironmentVariableCount do
      if not StartsStr('LC_', GetEnvironmentString(i)) and not StartsStr('LANG', GetEnvironmentString(i)) then
        p.Environment.Add(GetEnvironmentString(i));
    p.Environment.Add('LC_ALL=C.UTF-8');
    p.Options := [poUsePipes, poStderrToOutPut];
    try
      p.Execute;
      p.CloseInput;
      repeat
        n := p.Output.Read(b, SizeOf(b));
        if n > 0 then begin SetString(a, PChar(@b[0]), n); AUscita := AUscita + a; end;
      until n <= 0;
      p.WaitOnExit;
      { ExitCode qui direbbe quasi sempre 0. }
      Result := p.ExitStatus;
      if Result > 255 then Result := Result shr 8;
    except
      on E: EProcess do ;
    end;
  finally
    p.Free;
  end;
end;

{ Il valore di "Campo: valore". }
function Campo(const S, ACampo: string): string;
var r: string;
begin
  Result := '';
  for r in Righe(S) do
    if StartsStr(ACampo + ': ', r) then Exit(Trim(Copy(r, Length(ACampo) + 3, MaxInt)));
end;

{ Gli rpm si leggono qui: su un sistema a .deb il programma rpm di solito manca.
  Dopo 96 byte c'e' la firma, poi i dati, con lo stesso formato. }
function DatiRpm(const AFile: string; out D: TDati): Boolean;
var f: TFileStream; giro, k, n, lung: Integer; t: array of Byte; e: array[0..3] of Cardinal; m: Cardinal; s: string;

  function Testo(P: Cardinal): string;
  begin
    Result := '';
    while (P < Cardinal(Length(t))) and (t[P] <> 0) and (Length(Result) < 300) do begin Result := Result + Chr(t[P]); Inc(P); end;
  end;

begin
  Result := False;
  D := Default(TDati);
  try
    f := TFileStream.Create(AFile, fmOpenRead or fmShareDenyNone);
    try
      f.Position := 96;
      for giro := 1 to 2 do
      begin
        f.ReadBuffer(m, 4);
        if BEtoN(m) <> $8EADE801 then Exit;
        f.ReadBuffer(m, 4);
        f.ReadBuffer(m, 4); n := Integer(BEtoN(m));
        f.ReadBuffer(m, 4); lung := Integer(BEtoN(m));
        if (n < 0) or (n > 100000) or (lung < 0) or (lung > 64000000) then Exit;
        if giro = 1 then
        begin
          f.Position := (f.Position + n * 16 + lung + 7) and not Int64(7);
          Continue;
        end;
        SetLength(t, lung);
        k := f.Position;
        f.Position := k + n * 16;
        if lung > 0 then f.ReadBuffer(t[0], lung);
        f.Position := k;
        for k := 1 to n do
        begin
          f.ReadBuffer(e, 16);
          if not (BEtoN(e[1]) in [6, 9]) then Continue;
          s := Testo(BEtoN(e[2]));
          case BEtoN(e[0]) of
            1000: D.Nome := s;
            1001: D.Versione := s;
            1004: D.Descr := s;
            1011: D.Autore := s;
            1022: D.Arch := s;
          end;
        end;
      end;
      Result := D.Nome <> '';
    finally
      f.Free;
    end;
  except
    on E: EStreamError do ;
  end;
end;

function DatiDeb(const AFile: string; out D: TDati): Boolean;
var o: string;
begin
  D := Default(TDati);
  Result := Chiede('dpkg-deb', ['-f', AFile, 'Package', 'Version', 'Architecture', 'Maintainer', 'Description'], o) = 0;
  if not Result then Exit;
  D.Nome := Campo(o, 'Package');
  D.Versione := Campo(o, 'Version');
  D.Arch := Campo(o, 'Architecture');
  D.Autore := Campo(o, 'Maintainer');
  D.Descr := Campo(o, 'Description');
  Result := D.Nome <> '';
end;

{ Le voci di menu con dentro la cartella. Quelle nascoste no. }
procedure CercaVoci(const ADir: string; L: TStrings);
var r: TSearchRec; t: string;
begin
  if FindFirst(ADir + '/*.desktop', faAnyFile, r) = 0 then
  repeat
    t := #10 + LeggiTutto(ADir + '/' + r.Name);
    if (Pos(#10'NoDisplay=true', t) = 0) and (Pos(#10'Hidden=true', t) = 0) and (Pos(#10'Exec=', t) > 0) then
      L.Add(ADir + '/' + r.Name);
  until FindNext(r) <> 0;
  FindClose(r);
end;

function DaVoce(const AFile, AChiave: string): string;
var s: string;
begin
  for s in Righe(LeggiTutto(AFile)) do
    if StartsStr(AChiave + '=', s) then Exit(Trim(Copy(s, Length(AChiave) + 2, MaxInt)));
  Result := '';
end;

{ Nome e icona veri, dalla voce di menu dentro il .deb. Si aprono solo quei file,
  in una cartella temporanea; se il pacchetto e' enorme si rinuncia. }
procedure Vetrina(const AFile: string; var D: TDati);
var dir, o, i, x: string; l: TStringList;
begin
  dir := NomeTemporaneo;
  if not CreateDir(dir) then Exit;
  l := TStringList.Create;
  try
    Chiede('timeout', ['15', '/bin/sh', '-c', 'dpkg-deb --fsys-tarfile "$1" | tar -x -C "$2" --no-same-owner --no-same-permissions ' +
      '--wildcards "./usr/share/applications/*.desktop" "./usr/share/icons/hicolor/*/apps/*" "./usr/share/pixmaps/*"', 'sh', AFile, dir], o);
    CercaVoci(dir + '/usr/share/applications', l);
    if l.Count = 0 then Exit;
    l.Sort;
    D.Voce := True;
    D.Titolo := DaVoce(l[0], 'Name');
    i := ExtractFileName(DaVoce(l[0], 'Icon'));
    if i = '' then Exit;
    D.Tema := i;
    for x in SplitString('128x128|256x256|512x512|96x96|64x64|48x48|scalable', '|') do
      for o in SplitString('.png|.svg', '|') do
        if (D.Icona = '') and FileExists(dir + '/usr/share/icons/hicolor/' + x + '/apps/' + i + o) then
          D.Icona := dir + '/usr/share/icons/hicolor/' + x + '/apps/' + i + o;
    for o in SplitString('|.png|.svg', '|') do
      if (D.Icona = '') and FileExists(dir + '/usr/share/pixmaps/' + i + o) then D.Icona := dir + '/usr/share/pixmaps/' + i + o;
    { Un collegamento porterebbe fuori dalla cartella. }
    if (D.Icona <> '') and (FileGetAttr(D.Icona) >= 0) and ((FileGetAttr(D.Icona) and faSymLink) = 0) then
    begin
      ForceDirectories(Cache);
      x := Cache + 'icona-pacchetto' + ExtractFileExt(D.Icona);
      ScriviTutto(x, LeggiTutto(D.Icona));
      D.Icona := x;
    end
    else D.Icona := '';
  finally
    l.Free;
    TogliTemporanea(dir);
  end;
end;

function NomePacco(const AFile: string; AGenere: TPacco): string;
var d: TDati;
begin
  if AGenere = paRpm then DatiRpm(AFile, d) else DatiDeb(AFile, d);
  Result := d.Nome;
end;

function VoceDelPacchetto(const AId: string): string;
var o, s: string; l: TStringList; t: string;
begin
  Result := '';
  if Chiede('dpkg', ['-L', AId], o) <> 0 then Exit;
  l := TStringList.Create;
  try
    for s in Righe(o) do
      if EndsStr('.desktop', s) and (Pos('/applications/', s) > 0) and FileExists(s) then
      begin
        t := #10 + LeggiTutto(s);
        if (Pos(#10'NoDisplay=true', t) = 0) and (Pos(#10'Hidden=true', t) = 0) and (Pos(#10'Exec=', t) > 0) then l.Add(s);
      end;
    { Certi la voce la creano mentre si installano: e' quella che apre un loro file. }
    if (l.Count = 0) and (Pos(#10'/opt/', o) > 0) then
    begin
      CercaVoci('/usr/share/applications', l);
      for s in Righe(o) do
        if StartsStr('/opt/', s) and (s <> '/opt/') then begin t := s; Break; end;
      while (l.Count > 0) and (Pos(t, DaVoce(l[0], 'Exec')) = 0) do l.Delete(0);
    end;
    l.Sort;
    if l.Count > 0 then Result := l[0];
  finally
    l.Free;
  end;
end;

{ I primi nomi, separati da virgole, e quanti ne restano. }
function Elenco(L: TStrings; AMax: Integer = 4): string;
var i: Integer;
begin
  Result := '';
  for i := 0 to L.Count - 1 do
    if i < AMax then Result := Result + IfThen(i > 0, ', ') + L[i];
  if L.Count > AMax then Result := Result + Format(Tr(' e altri %d'), [L.Count - AMax]);
end;

{ Lo stesso programma, dove si puo' prendere bene. }
function Equivalente(const D: TDati; ARpm: Boolean): TVersione;
var n, s: string;
begin
  { Il nome del pacchetto e' lo stesso quasi dappertutto: e' il piu' sicuro. }
  Result := CercaPacchetto(D.Nome);
  if Result.Modo <> mNessuno then Exit;
  n := D.Nome;
  for s in SplitString('-stable|-desktop|-bin|-client|-browser|-app', '|') do
    if EndsStr(s, n) then n := Copy(n, 1, Length(n) - Length(s));
  for s in SplitString(D.Titolo + '|' + n + '|' + D.Nome, '|') do
  begin
    if s = '' then Continue;
    Result := CercaVersione(StringReplace(s, '-', ' ', [rfReplaceAll]), D.Autore, '');
    { Il sito di chi lo fa serve a chi ha un rpm: li' c'e' il .deb. }
    if (Result.Modo in [mFlatpak, mPacchetto, mWeb, mPresente]) or (ARpm and (Result.Modo = mUfficiale)) then Exit;
  end;
  Result := Default(TVersione);
end;

{ Il motivo, e subito dopo che cosa si puo' fare. }
function Proponi(const AMotivo: string; const D: TDati; ARpm: Boolean): TVersione;
begin
  Result := Equivalente(D, ARpm);
  if Result.Modo = mNessuno then
    Result.Frase := AMotivo + ' ' + Tr('Non trovo lo stesso programma nei cataloghi: guarda sul sito di chi lo fa se c''è un .deb per Ubuntu o Debian, un Flatpak o un''AppImage.')
  else if Result.Presente <> '' then
    Result.Frase := AMotivo + LineEnding + Format(Tr('Hai però già «%s»: apro quello?'), [Result.Nome])
  else if Result.Modo = mUfficiale then
    Result.Frase := AMotivo + LineEnding + Format(Tr('La versione giusta di «%s» è sul sito di chi lo fa. Ti apro la pagina?'), [Result.Nome])
  else begin
    if Result.Modo = mFlatpak then Result.Frase := Tr('Su Flathub c''è «%s»')
    else if Result.Modo = mWeb then Result.Frase := Tr('Si può usare online «%s»')
    else Result.Frase := StringReplace(Tr('Nel catalogo di @ c''è «%s»'), '@', NomeDistro, []);
    Result.Frase := AMotivo + LineEnding + Format(Result.Frase, [Result.Nome]) +
      IfThen(Result.Autore <> '', Tr(', di ') + Result.Autore) + Tr(': installo quello?');
    if Result.Modo = mPacchetto then Result.Frase := Result.Frase + Tr(' Ti chiederò la password del computer.');
  end;
end;

{ Fatto da chi prepara una distribuzione, e non e' nel catalogo di questa. }
function DiUnAltraDistro(const D: TDati): Boolean;
var s, o: string;
begin
  Result := False;
  for s in SplitString('debian.org|ubuntu.com|kali.org|raspberrypi.com|raspberrypi.org|parrotsec.org|deepin.org|deepin.com', '|') do
    if (Pos('@' + s, LowerCase(D.Autore)) > 0) or (Pos('.' + s, LowerCase(D.Autore)) > 0) then Result := True;
  if Result and (Chiede('apt-cache', ['show', D.Nome + '=' + D.Versione], o) = 0) and (Campo(o, 'Package') = D.Nome) then
    Result := False;
end;

function EsaminaDeb(const AFile: string): TVersione;
var d: TDati; o, s, v, arch: string; e, k: Integer; toglie, mette, manca: TStringList; f: TVersione;

  function PrimaDi(const R: string; const ADa: Integer): string;
  begin
    Result := ExtractWord(ADa, R, [' ', '(', ')', ',', #9]);
  end;

begin
  Result := Default(TVersione);
  if (Trova('apt-get') = '') or (Trova('dpkg-deb') = '') or (Trova('pkexec') = '') then
  begin
    Result.Frase := Format(Tr('I file .deb sono per Debian, Ubuntu, Mint e simili: su %s non si possono installare.'), [NomeDistro]);
    Exit;
  end;
  if not DatiDeb(AFile, d) then
  begin
    Result.Frase := Tr('Questo .deb è rovinato o scaricato a metà: scaricalo di nuovo.');
    Exit;
  end;
  Vetrina(AFile, d);
  if d.Titolo = '' then d.Titolo := d.Nome;

  Chiede('dpkg', ['--print-architecture'], arch);
  Chiede('dpkg', ['--print-foreign-architectures'], o);
  if (d.Arch <> 'all') and (Pos(#10 + d.Arch + #10, #10 + arch + #10 + o + #10) = 0) then
    Exit(Proponi(Tr('Questo .deb è fatto per un processore diverso da quello di questo computer, quindi non lo installo.'), d, False));

  { C'e' gia'? }
  v := '';
  if (Chiede('dpkg-query', ['-W', '-f=${db:Status-Abbrev}|${Version}', d.Nome], o) = 0) and StartsStr('ii', o) then
    v := Trim(ExtractWord(2, o, ['|']));
  if v = d.Versione then
  begin
    Result.Presente := VoceDelPacchetto(d.Nome);
    Result.Frase := Format(Tr('Hai già installato proprio questa versione, la %s.'), [v]);
    if Result.Presente <> '' then Result.Modo := mPresente;
    Result.Nome := d.Titolo;
    Result.Id := d.Nome;
    Result.Icona := d.Icona;
    Exit;
  end;
  if (v <> '') and (Chiede('dpkg', ['--compare-versions', v, 'gt', d.Versione], o) = 0) then
  begin
    Result.Frase := Format(Tr('Hai già una versione più nuova, la %s: questo file contiene la %s. Non lo installo.'), [v, d.Versione]);
    Exit;
  end;

  if DiUnAltraDistro(d) then
    Exit(Proponi(Format(Tr('Questo .deb viene dal catalogo di un''altra distribuzione, o di un''altra versione di questa: su %s può creare problemi, quindi non lo installo.'), [NomeDistro]), d, False));

  toglie := TStringList.Create;
  mette := TStringList.Create;
  manca := TStringList.Create;
  try
    { La prova: apt dice tutto quello che farebbe, senza farlo. }
    e := Chiede('apt-get', ['-s', 'install', '--', AFile], o);
    for s in Righe(o) do
    begin
      if StartsStr('Remv ', s) then toglie.Add(PrimaDi(s, 2))
      else if StartsStr('Inst ', s) and (PrimaDi(s, 2) <> d.Nome) then mette.Add(PrimaDi(s, 2));
      if e <> 0 then
        for v in SplitString('Depends: |Conflicts: |Breaks: ', '|') do
        begin
          k := Pos(v, s);
          if (k > 0) and (manca.IndexOf(PrimaDi(Copy(s, k, MaxInt), 2)) < 0) then manca.Add(PrimaDi(Copy(s, k, MaxInt), 2));
        end;
    end;
    if e <> 0 then
    begin
      { Magari il guaio c'era gia' prima, e questo file non c'entra. }
      if Chiede('apt-get', ['-s', 'install'], o) <> 0 then
      begin
        Result.Frase := Tr('Nel sistema c''è un''installazione rimasta a metà. Apri il Gestore aggiornamenti, sistemala, poi riprova.');
        Exit;
      end;
      if manca.Count > 0 then
        s := Format(Tr('Questo .deb è fatto per un''altra distribuzione, o per un''altra versione di questa: su %s manca quello che gli serve (%s). Non lo installo.'), [NomeDistro, Elenco(manca)])
      else s := Format(Tr('Ho provato a simulare l''installazione e su %s questo .deb non si può mettere. Non lo installo.'), [NomeDistro]);
      Exit(Proponi(s, d, False));
    end;
    if toglie.Count > 0 then
      Exit(Proponi(Format(Tr('Per installare questo .deb il sistema dovrebbe togliere altri pacchetti: %s. Non lo installo.'), [Elenco(toglie)]), d, False));

    v := '';
    if Chiede('dpkg-query', ['-W', '-f=${db:Status-Abbrev}|${Version}', d.Nome], o) = 0 then
      if StartsStr('ii', o) then v := Trim(ExtractWord(2, o, ['|']));
    f := Default(TVersione);
    f.Modo := mFile;
    f.Id := d.Nome;
    f.Nome := d.Titolo;
    f.Url := AFile;
    f.Autore := d.Autore;
    f.Descr := d.Descr;
    f.Icona := d.Icona;
    { Se e' un aggiornamento, l'icona del programma c'e' gia' nel sistema. }
    f.Tema := d.Tema;
    f.Aggiorna := v <> '';
    if v <> '' then f.Frase := Format(Tr('Aggiorno la versione %s alla %s'), [v, d.Versione])
    else f.Frase := Format(Tr('Versione %s'), [d.Versione]);
    k := Pos('<', d.Autore);
    if k > 1 then f.Autore := Trim(Copy(d.Autore, 1, k - 1));
    if f.Autore <> '' then f.Frase := f.Frase + Tr(', di ') + f.Autore;
    f.Frase := f.Frase + '. ' + Tr('Ho simulato l''installazione: si può fare, e non toglie niente.');
    if mette.Count > 0 then
      f.Frase := f.Frase + ' ' + Format(Tr('Dal catalogo arriva anche quello che gli serve: %s.'), [Elenco(mette)]);
    if not d.Voce then f.Frase := f.Frase + ' ' + Tr('Non ha una voce di menu: di solito si usa dal terminale o serve ad altri programmi.');
    f.Frase := f.Frase + LineEnding + Tr('Un .deb può modificare tutto il sistema: installalo solo se ti fidi di chi l''ha fatto. Ti chiederò la password del computer.');
    Result := f;
  finally
    toglie.Free;
    mette.Free;
    manca.Free;
  end;
end;

function EsaminaPacco(const AFile: string; AGenere: TPacco): TVersione;
var d: TDati;
begin
  if AGenere = paDeb then Exit(EsaminaDeb(AFile));
  DatiRpm(AFile, d);
  if d.Nome = '' then d.Nome := ChangeFileExt(ExtractFileName(AFile), '');
  Result := Proponi(Format(Tr('I file .rpm sono per Fedora, openSUSE e simili, non per %s. Convertirlo può rovinare il sistema, quindi non lo faccio.'), [NomeDistro]), d, True);
end;

end.
