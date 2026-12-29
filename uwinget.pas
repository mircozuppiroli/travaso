unit uwinget;

{ Il catalogo pubblico di winget (Microsoft): dove si scarica ogni programma
  per Windows e l'impronta che il file deve avere.
  Le impronte sono una catena: il catalogo ha quella della scheda del programma,
  la scheda quella del manifesto, il manifesto quella dell'installatore. Se un
  anello non torna, non si apre niente. }

{$mode objfpc}{$H+}

interface

uses ulingua, Classes, SysUtils, ulinux;

type
  TTrovato = record
    Id, Nome, Versione, Autore: string;
    Impronta: string;        // della scheda
    Voto: Integer;           // 0 = e' proprio lui
  end;
  TTrovati = array of TTrovato;

  TScheda = record
    Id, Nome, Versione, Autore: string;
    Url, Impronta, Tipo: string;
    Dentro: string;          // file da aprire, se arriva in uno zip
  end;

  EWinget = class(Exception);
  { Fatti e totale in byte. Falso = l'utente ha annullato. }
  TAvanza = function(AFatti, ATotale: Int64): Boolean of object;

{ Scarica il catalogo se manca o e' vecchio di un giorno. Falso se non c'e'. }
function CatalogoPronto: Boolean;
function CercaWinget(const ANome: string): TTrovati;
{ Le versioni per Linux e quelle per Windows. }
procedure CercaTutto(const ANome: string; ACatalogo: Boolean; out ALinux: TVersioni; out ATrovati: TTrovati);
{ In che ordine mostrarli: chi si chiama proprio cosi' sta in cima.
  i >= 0 = ATrovati[i]; i < 0 = ALinux[-1 - i]. }
function OrdineTrovati(const ANome: string; const ALinux: TVersioni; const ATrovati: TTrovati): TBoundArray;
function LeggiScheda(const T: TTrovato): TScheda;
{ Rende il file da aprire, gia' controllato. '' se annullato. }
function ScaricaVerificato(const S: TScheda; AAvanza: TAvanza): string;
{ Cio' che si e' scaricato per i programmi: si puo' sempre riscaricare. }
function CartellaScaricati: string;

implementation

uses StrUtils, Math, DateUtils, Process, BaseUnix, Unix, zstream, sqlite3dyn, usistema;

const
  Vecchio = 24;  // ore

function Base: string;
begin
  Result := GetEnvironmentVariable('TRAVASO_WINGET');   // per le prove
  if Result = '' then Result := 'https://cdn.winget.microsoft.com/cache/';
end;

function Cartella: string;
begin
  Result := Cache + 'winget/';
end;

function CartellaScaricati: string;
begin
  Result := Cache + 'scaricati/';
end;

function ImprontaDi(const F: string): string;
var o: string;
begin
  Result := '';
  { Dallo standard input: un nome strano non cambia la risposta. }
  if RunCommand('/bin/sh', ['-c', 'sha256sum < ' + Quota(F)], o) then
    Result := LowerCase(Copy(Trim(o), 1, 64));
  if Length(Result) <> 64 then Result := '';
end;

function LeggiInizio(const F: string; N: Integer): string;
var s: TFileStream;
begin
  Result := '';
  if not FileExists(F) then Exit;
  s := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, N);
    SetLength(Result, s.Read(Result[1], N));
  finally
    s.Free;
  end;
end;

function Libero(const D: string): Int64;
var st: TStatFS;
begin
  if fpStatFS(D, @st) = 0 then Result := Int64(st.bavail) * st.bsize else Result := High(Int64);
end;

{ Windows non distingue le maiuscole, Linux si'. }
function StessoNome(const ADir, ANome: string): string;
var o, r: string;
begin
  Result := '';
  if RunCommand('/usr/bin/find', [ADir, '-type', 'f'], o) then
    for r in SplitString(o, #10) do
      if SameText(r, ADir + ANome) then Exit(r);
end;

function Prendi(const AUrl, AFile: string; ASecondi: Integer): Boolean;
var o: string;
begin
  if Trova('curl') = '' then
    raise EWinget.Create(Tr('Per cercare i programmi serve curl. Installalo dal gestore dei programmi.'));
  Result := RunCommand(Trova('curl'), ['-fsSL', '--max-time', IntToStr(ASecondi), '-o', AFile, '--', AUrl], o);
  if not Result then DeleteFile(AFile);
end;

function CatalogoPronto: Boolean;
var f, z, o: string;
begin
  f := Cartella + 'index.db';
  if FileExists(f) and (HoursBetween(Now, FileDateToDateTime(FileAge(f))) < Vecchio) then Exit(True);
  ForceDirectories(Cartella);
  z := Cartella + 'catalogo.' + IntToStr(GetProcessID);
  { unzip esce con 1 per semplici avvisi: conta che il file sia sano. }
  if Prendi(Base + 'source2.msix', z, 60) then
  begin
    RunCommand('/bin/sh', ['-c', 'unzip -p ' + Quota(z) + ' Public/index.db > ' + Quota(z + '.db')], o);
    if Copy(LeggiInizio(z + '.db', 16), 1, 15) = 'SQLite format 3' then RenameFile(z + '.db', f);
  end;
  DeleteFile(z);
  DeleteFile(z + '.db');
  Result := FileExists(f);     // senza rete va bene anche quello vecchio
end;

{ "Mozilla Firefox (af)" e "(en-US)" sono lo stesso programma. }
function SenzaLingua(const ANome, AId: string): string;
var p: Integer; l: string;
begin
  Result := ANome;
  p := RPos('(', ANome);
  if (p < 3) or (ANome[Length(ANome)] <> ')') then Exit;
  l := Copy(ANome, p + 1, Length(ANome) - p - 1);
  if EndsText('.' + l, AId) or SameText(l, 'en-US') then Result := Trim(Copy(ANome, 1, p - 1));
end;

function Voto(const Q, ANome, AMoniker, AId: string): Integer;
var n, u: string;
begin
  n := Prodotto(ANome);
  u := Prodotto(Copy(AId, RPos('.', AId) + 1, MaxInt));
  { Con tre parti ("Tizio.Cosa.Word") l'ultima e' di chi si appoggia a un altro. }
  if (n = Q) or (Prodotto(AMoniker) = Q) or ((u = Q) and (WordCount(AId, ['.']) = 2)) then Result := 0
  else if StartsStr(Q, n) then Result := 1
  else if Pos(Q, n) > 0 then Result := 2
  else Result := 9;
  if n = Q then Exit;
  { Le versioni di prova dopo quella normale. }
  if (Result < 9) and not MatchStr(Q, ['beta', 'nightly', 'preview']) then
    for u in SplitString('beta|nightly|preview|canary|insider|.dev|alpha|.rc|unstable|testing', '|') do
      if Pos(u, LowerCase(ANome + '|' + AId)) > 0 then begin Inc(Result, 3); Break; end;
end;

function CercaWinget(const ANome: string): TTrovati;
var db: psqlite3; st: psqlite3_stmt; q, parola: string; t: TTrovato; i, k: Integer; doppio: Boolean;

  function Campo(C: Integer): string;
  begin
    Result := sqlite3_column_text(st, C);
  end;

  function Peso(const T: TTrovato): Integer;
  begin
    Result := T.Voto * 2000 + Min(Length(T.Nome), 999);
    if Prodotto(T.Nome) <> q then Inc(Result, 1000);
  end;

begin
  Result := nil;
  q := Prodotto(ANome);
  if q = '' then Exit;
  parola := StringReplace(ExtractWord(1, LowerCase(ANome), [' ']), '%', '', [rfReplaceAll]);
  if InitializeSqlite({$IFDEF DARWIN}'/usr/lib/libsqlite3.dylib'{$ELSE}'libsqlite3.so.0'{$ENDIF}) = 0 then
    raise EWinget.Create(Tr('Non riesco a leggere il catalogo dei programmi.'));
  db := nil;
  if sqlite3_open_v2(PChar(Cartella + 'index.db'), @db, SQLITE_OPEN_READONLY, nil) <> SQLITE_OK then
  begin
    sqlite3_close(db);
    raise EWinget.Create(Tr('Non riesco a leggere il catalogo dei programmi.'));
  end;
  try
    if sqlite3_prepare_v2(db, 'select p.id, p.name, p.moniker, p.latest_version, lower(hex(p.hash)), ' +
      '(select norm_publisher from norm_publishers2 where package = p.rowid limit 1) from packages p ' +
      'where p.name like ?1 or p.id like ?1 or p.moniker like ?1 or p.rowid in ' +
      '(select package from norm_names2 where norm_name = ?2)', -1, @st, nil) <> SQLITE_OK then
      raise EWinget.Create(Tr('Il catalogo dei programmi è cambiato: serve un Travaso più nuovo.'));
    try
      sqlite3_bind_text(st, 1, PChar('%' + parola + '%'), -1, sqlite3_destructor_type(-1));
      sqlite3_bind_text(st, 2, PChar(q), -1, sqlite3_destructor_type(-1));
      while sqlite3_step(st) = SQLITE_ROW do
      begin
        t := Default(TTrovato);
        t.Id := Campo(0); t.Nome := Campo(1); t.Versione := Campo(3);
        t.Impronta := Campo(4); t.Autore := Campo(5);
        t.Voto := Voto(q, SenzaLingua(t.Nome, t.Id), Campo(2), t.Id);
        t.Nome := SenzaLingua(t.Nome, t.Id);
        if (t.Voto >= 9) or (Length(t.Impronta) <> 64) then Continue;
        { Stesso nome e stesso editore: resta quello con l'Id piu' corto, che
          segue sempre l'ultima versione. }
        doppio := False;
        for i := 0 to High(Result) do
          if SameText(Result[i].Nome, t.Nome) and
            SameText(ExtractWord(1, Result[i].Id, ['.']), ExtractWord(1, t.Id, ['.'])) then
          begin
            if EndsText('.it', t.Id) or ((Length(t.Id) < Length(Result[i].Id)) and
              not EndsText('.it', Result[i].Id)) then
            begin
              if t.Voto > Result[i].Voto then t.Voto := Result[i].Voto;
              Result[i] := t;
            end;
            doppio := True;
          end;
        if doppio then Continue;
        { In ordine: chi si chiama proprio cosi', voto, poi il nome piu' corto. }
        i := Length(Result);
        SetLength(Result, i + 1);
        while (i > 0) and (Peso(Result[i - 1]) > Peso(t)) do
        begin
          Result[i] := Result[i - 1];
          Dec(i);
        end;
        Result[i] := t;
      end;
    finally
      sqlite3_finalize(st);
    end;
  finally
    sqlite3_close(db);
  end;
  { Se si e' trovato proprio lui, le somiglianze lontane sono rumore. }
  k := 5;
  if (Result <> nil) and (Result[0].Voto = 0) then
    for i := 0 to High(Result) do if Result[i].Voto > 1 then begin if i < k then k := i; Break; end;
  if Length(Result) > k then SetLength(Result, k);
end;

procedure CercaTutto(const ANome: string; ACatalogo: Boolean; out ALinux: TVersioni; out ATrovati: TTrovati);
var i, k: Integer; v: TVersione; l: TVersioni; id: string;
begin
  ALinux := nil; ATrovati := nil;
  if Indirizzo(ANome, id) <> inNo then
  begin
    v := FlatpakDi(id);
    if v.Modo <> mNessuno then begin SetLength(ALinux, 1); ALinux[0] := v; end;
    Exit;
  end;
  if ACatalogo then ATrovati := CercaWinget(ANome);
  { Con il nome per esteso e l'autore si riconosce meglio la versione Linux. }
  v := Default(TVersione);
  if (ATrovati <> nil) and (ATrovati[0].Voto = 0) then
    v := CercaVersione(ATrovati[0].Nome, ATrovati[0].Autore, '');
  if (v.Modo = mNessuno) or v.Dubbio then v := CercaVersione(ANome, '', '');
  { Poi quelli che c'entrano: un pezzo del nome, o la descrizione. }
  l := CercaPerParole(ANome);
  if v.Modo <> mNessuno then
  begin
    { Se e' anche fra questi, si prende di qui: c'e' la versione, e il deb accanto. }
    k := -1;
    for i := 0 to High(l) do
      if (k < 0) and (l[i].Modo = v.Modo) and (l[i].Id = v.Id) then k := i;
    if k >= 0 then
    begin
      l[k].Dubbio := v.Dubbio;
      l[k].Frase := v.Frase;
      if l[k].Gemella then Dec(k);
      l[k].Sicura := not v.Dubbio;
      ALinux := Copy(l, k, 1);
      if (k < High(l)) and l[k + 1].Gemella then ALinux := Copy(l, k, 2);
      Delete(l, k, Length(ALinux));
    end
    else begin
      v.Sicura := not v.Dubbio;
      ALinux := [v];
      { Stesso nome: di solito e' lui, gia' installato o dal suo sito. }
      if v.Modo in [mWeb, mPresente, mUfficiale] then
        for i := High(l) downto 0 do if Prodotto(l[i].Nome) = Prodotto(v.Nome) then Delete(l, i, 1);
    end;
  end;
  ALinux := Concat(ALinux, l);
  { Trovato proprio lui per Linux: i nomi solo simili per Windows sono rumore. }
  k := 3;
  for v in ALinux do if v.Sicura or (Prodotto(v.Nome) = Prodotto(ANome)) then k := 0;
  for i := 0 to High(ATrovati) do
    if ATrovati[i].Voto > 0 then
    begin
      if i + k < Length(ATrovati) then SetLength(ATrovati, i + k);
      Break;
    end;
end;

function OrdineTrovati(const ANome: string; const ALinux: TVersioni; const ATrovati: TTrovati): TBoundArray;
var q: string; g, i: Integer;

  { Prima Linux, poi Windows. In cima a tutti chi si chiama proprio cosi': se
    e' solo per Windows, l'utente cercava lui. }
  function Gruppo(I: Integer): Integer;
  var i2: Integer;
  begin
    if I >= 0 then
    begin
      if Prodotto(ATrovati[I].Nome) = q then Exit(0);
      { Il soprannome, come "word": in cima solo se per Linux non c'e' lui. }
      for i2 := 0 to High(ALinux) do if Gruppo(-1 - i2) = 0 then Exit(2);
      Exit(IfThen(ATrovati[I].Voto = 0, 0, 2));
    end;
    { Certi nomi veri stanno solo nell'Id: org.gimp.GIMP. }
    with ALinux[-1 - I] do
      Result := IfThen(Sicura or (Prodotto(Nome) = q) or EndsText('.' + Trim(ANome), Id), 0, 1);
  end;

begin
  Result := nil;
  q := Prodotto(ANome);
  for g := 0 to 2 do
  begin
    for i := 0 to High(ALinux) do
      if not ALinux[i].Gemella and (Gruppo(-1 - i) = g) then Insert(-1 - i, Result, Length(Result));
    for i := 0 to High(ATrovati) do if Gruppo(i) = g then Insert(i, Result, Length(Result));
  end;
end;

{ MSZIP: blocchi da 32 KB. Nel primo c'e' l'ultima versione, che e' quella
  che serve. }
function PrimoBlocco(const S: RawByteString): string;
var p, n: Integer; m: TStringStream; d: TDecompressionStream; b: array[0..32767] of Byte;
begin
  Result := '';
  p := Pos('CK', S);
  if p = 0 then Exit;
  m := TStringStream.Create(Copy(S, p + 2, MaxInt));
  try
    d := TDecompressionStream.Create(m, True);
    try
      n := 0;
      try
        repeat
          p := d.Read(b[n], SizeOf(b) - n);
          if p > 0 then Inc(n, p);
        until (p <= 0) or (n = SizeOf(b));
      except
        on E: Exception do ;
      end;
      SetString(Result, PChar(@b[0]), n);
    finally
      d.Free;
    end;
  finally
    m.Free;
  end;
end;

{ Un valore YAML su una riga: con o senza virgolette. }
function Valore(const S: string): string;
var i, c: Integer; h: string;
begin
  Result := Trim(S);
  if Length(Result) < 2 then Exit;
  if (Result[1] = '''') and (Result[Length(Result)] = '''') then
    Exit(StringReplace(Copy(Result, 2, Length(Result) - 2), '''''', '''', [rfReplaceAll]));
  if (Result[1] <> '"') or (Result[Length(Result)] <> '"') then Exit;
  h := Copy(Result, 2, Length(Result) - 2);
  Result := '';
  i := 1;
  while i <= Length(h) do
  begin
    if (h[i] = '\') and (i < Length(h)) then
    begin
      Inc(i);
      c := -1;
      if h[i] = 'x' then begin c := StrToIntDef('$' + Copy(h, i + 1, 2), 63); Inc(i, 2); end
      else if h[i] = 'u' then begin c := StrToIntDef('$' + Copy(h, i + 1, 4), 63); Inc(i, 4); end
      else Result := Result + h[i];
      if c >= 0 then Result := Result + UTF8Encode(UnicodeString(WideChar(c)));
    end
    else Result := Result + h[i];
    Inc(i);
  end;
end;

type
  TVoci = class(TStringList)   // chiave=valore; la prima vince
    procedure Metti(const ARiga: string);
  end;

procedure TVoci.Metti(const ARiga: string);
var p: Integer; k: string;
begin
  p := Pos(':', ARiga);
  if p < 2 then Exit;
  k := Trim(Copy(ARiga, 1, p - 1));
  if IndexOfName(k) < 0 then Add(k + '=' + Valore(Copy(ARiga, p + 1, MaxInt)));
end;

function SoloStore(const ATipo: string): Boolean;
begin
  Result := MatchText(ATipo, ['msix', 'appx', 'msstore', 'pwa', 'font']);
end;

{ Il migliore fra gli installatori: 64 bit, poi 32; in italiano se c'e'. }
procedure ScegliInstaller(const AManifesto: string; var S: TScheda);
var righe: TStringList; cima, voce: TVoci; r, dentro: string; inst, store: Boolean; meglio, i: Integer;

  function Cerca(const K: string): string;
  begin
    Result := voce.Values[K];
    if Result = '' then Result := cima.Values[K];
  end;

  procedure Valuta;
  var v: Integer; a, tipo, nid, d: string;
  begin
    if voce.Count = 0 then Exit;
    a := LowerCase(voce.Values['Architecture']);
    tipo := LowerCase(Cerca('InstallerType'));
    nid := LowerCase(Cerca('NestedInstallerType'));
    d := voce.Values['*dentro'];
    if d = '' then d := dentro;
    voce.Values['*dentro'] := '';
    if a = 'x64' then v := 30 else if a = 'neutral' then v := 20 else if a = 'x86' then v := 10 else v := -100;
    if SoloStore(tipo) or SoloStore(nid) then begin store := True; v := -100; end;
    if (tipo = 'zip') and ((d = '') or (Pos('..', d) > 0)) then v := -100;
    if tipo = 'zip' then Dec(v, 3);
    if tipo = 'portable' then Dec(v, 2);
    if StartsText(IfThen(Inglese, 'en', 'it'), voce.Values['InstallerLocale']) then Inc(v, 5)
    else if (voce.Values['InstallerLocale'] <> '') and not StartsText('en', voce.Values['InstallerLocale']) then Dec(v, 5);
    if (Length(voce.Values['InstallerSha256']) <> 64) or
      not (StartsText('https://', voce.Values['InstallerUrl']) or StartsText('http://', voce.Values['InstallerUrl'])) then v := -100;
    if v > meglio then
    begin
      meglio := v;
      S.Url := voce.Values['InstallerUrl'];
      S.Impronta := LowerCase(voce.Values['InstallerSha256']);
      S.Tipo := tipo;
      if tipo = 'zip' then S.Dentro := StringReplace(d, '\', '/', [rfReplaceAll]) else S.Dentro := '';
    end;
  end;

begin
  righe := TStringList.Create;
  cima := TVoci.Create;
  voce := TVoci.Create;
  try
    righe.Text := AManifesto;
    { Due giri: i valori comuni possono stare dopo l'elenco. }
    inst := False;
    dentro := '';
    for r in righe do
      if (r <> '') and not (r[1] in [' ', '-', '#']) then
      begin
        inst := StartsStr('Installers:', r);
        cima.Metti(r);
      end
      else if (not inst) and StartsStr('- RelativeFilePath:', r) and (dentro = '') then
        dentro := Valore(Copy(r, 20, MaxInt));
    inst := False;
    store := False;
    meglio := -50;
    for i := 0 to righe.Count - 1 do
    begin
      r := righe[i];
      if (r <> '') and not (r[1] in [' ', '-', '#']) then
      begin
        inst := StartsStr('Installers:', r);
        Continue;
      end;
      if not inst then Continue;
      if StartsStr('- ', r) then begin Valuta; voce.Clear; r[1] := ' '; end;
      if StartsStr('RelativeFilePath:', TrimLeft(StringReplace(r, '-', '', []))) and (voce.Values['*dentro'] = '') then
        voce.Add('*dentro=' + Valore(Copy(r, Pos(':', r) + 1, MaxInt)))
      else if (Length(r) > 3) and StartsStr('  ', r) and not (r[3] in [' ', '-']) then voce.Metti(r);
    end;
    Valuta;
    if cima.Values['Publisher'] <> '' then S.Autore := cima.Values['Publisher'];
  finally
    righe.Free; cima.Free; voce.Free;
  end;
  if S.Url = '' then
    if store then raise EWinget.Create(Tr('«') + S.Nome + Tr('» si distribuisce solo per il Microsoft Store: su Linux non si può installare.'))
    else raise EWinget.Create(Tr('«') + S.Nome + Tr('» non ha un installatore adatto a questo computer.'));
end;

function LeggiScheda(const T: TTrovato): TScheda;
const Rete = 'Non riesco a leggere il catalogo dei programmi. Controlla la connessione.';
  Rotto = 'Le informazioni su questo programma non sono quelle previste: per sicurezza mi fermo.';
var f, y, via, imp, r: string; preso: Boolean;
begin
  Result := Default(TScheda);
  Result.Id := T.Id; Result.Nome := T.Nome; Result.Versione := T.Versione;
  ForceDirectories(Cartella);
  f := Cartella + 'scheda.' + IntToStr(GetProcessID);
  try
    if not Prendi(Base + 'packages/' + T.Id + '/' + Copy(T.Impronta, 1, 8) + '/versionData.mszyml', f, 30) then
      raise EWinget.Create(Tr(Rete));
    if ImprontaDi(f) <> T.Impronta then raise EWinget.Create(Tr(Rotto));
    y := PrimoBlocco(LeggiTutto(f));
    via := ''; imp := '';
    preso := False;
    for r in SplitString(y, #10) do
    begin
      if StartsStr('- v:', r) then
      begin
        if preso then Break;
        preso := True;
        Result.Versione := Valore(Copy(r, 5, MaxInt));
      end
      else if StartsStr('  rP:', r) then via := Valore(Copy(r, 6, MaxInt))
      else if StartsStr('  s256H:', r) then imp := LowerCase(Valore(Copy(r, 9, MaxInt)));
    end;
    if (via = '') or (Length(imp) <> 64) then raise EWinget.Create(Tr(Rotto));
    if not Prendi(Base + via, f, 30) then raise EWinget.Create(Tr(Rete));
    if ImprontaDi(f) <> imp then raise EWinget.Create(Tr(Rotto));
    ScegliInstaller(LeggiTutto(f), Result);
  finally
    DeleteFile(f);
  end;
end;

function Pulito(const S: string): string;
var c: Char;
begin
  Result := '';
  for c in S do if c in ['a'..'z', 'A'..'Z', '0'..'9', '-', '_', '.'] then Result := Result + c else Result := Result + '_';
end;

function ScaricaVerificato(const S: TScheda; AAvanza: TAvanza): string;
var dir, f, est, o, r: string; p: TProcess; tot, fatti: Int64; sr: TSearchRec; vivo: Boolean;
begin
  Result := '';
  if Trova('curl') = '' then
    raise EWinget.Create(Tr('Per scaricare i programmi serve curl. Installalo dal gestore dei programmi.'));
  { Una cartella per ciascuno: Travaso copia anche i file accanto. }
  dir := CartellaScaricati + Pulito(S.Id) + '/';
  EliminaPerSempre(ExcludeTrailingPathDelimiter(dir));
  ForceDirectories(dir);
  if MatchStr(S.Tipo, ['msi', 'wix']) then est := '.msi' else if S.Tipo = 'zip' then est := '.zip' else est := '.exe';
  f := dir + Pulito(S.Nome) + est;
  tot := 0;
  if RunCommand(Trova('curl'), ['-fsSIL', '--max-time', '15', '--', S.Url], o) then
    for r in SplitString(o, #10) do
      if StartsText('content-length:', r) then tot := StrToInt64Def(Trim(Copy(r, 16, MaxInt)), 0);
  if (tot > 0) and (Libero(dir) < tot * 3) then
    raise EWinget.Create(Tr('Non c''è abbastanza spazio sul disco per scaricare «') + S.Nome + Tr('».'));
  p := TProcess.Create(nil);
  try
    p.Executable := Trova('curl');
    p.Parameters.AddStrings(['-fsSL', '--retry', '3', '--connect-timeout', '20',
      '--speed-limit', '1000', '--speed-time', '60', '-o', f, '--', S.Url]);
    p.Execute;
    repeat
      Sleep(200);
      vivo := p.Running;
      fatti := 0;
      if FindFirst(f, faAnyFile, sr) = 0 then begin fatti := sr.Size; FindClose(sr); end;
      if Assigned(AAvanza) and not AAvanza(fatti, tot) then
      begin
        p.Terminate(1);
        p.WaitOnExit;
        EliminaPerSempre(ExcludeTrailingPathDelimiter(dir));
        Exit;
      end;
    until not vivo;
    if (p.ExitCode <> 0) or not FileExists(f) then
    begin
      EliminaPerSempre(ExcludeTrailingPathDelimiter(dir));
      raise EWinget.Create(Tr('Non riesco a scaricare «') + S.Nome + Tr('» dal sito di chi lo pubblica. Riprova più tardi.'));
    end;
  finally
    p.Free;
  end;
  if ImprontaDi(f) <> S.Impronta then
  begin
    EliminaPerSempre(ExcludeTrailingPathDelimiter(dir));
    raise EWinget.Create(Tr('Il file scaricato non è quello previsto dal catalogo: per sicurezza non lo apro e l''ho tolto.'));
  end;
  if S.Tipo = 'zip' then
  begin
    ForceDirectories(dir + 'file');
    RunCommand('/bin/sh', ['-c', 'unzip -qo ' + Quota(f) + ' -d ' + Quota(dir + 'file') + ' </dev/null'], o);
    DeleteFile(f);
    f := dir + 'file/' + S.Dentro;
    if not FileExists(f) then f := StessoNome(dir + 'file/', S.Dentro);
    if f = '' then
    begin
      EliminaPerSempre(ExcludeTrailingPathDelimiter(dir));
      raise EWinget.Create(Tr('Dentro il file scaricato non trovo il programma.'));
    end;
  end;
  Result := f;
end;

end.
