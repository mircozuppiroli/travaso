unit uanalisi;
{ Legge un eseguibile Windows (.exe / .msi) senza avviarlo e dice che cos'e'
  e di quali librerie ha bisogno. Nessuna dipendenza esterna. }

{$mode objfpc}{$H+}

interface

uses ulingua, Classes, SysUtils;

type
  TGenere = (gSconosciuto, gPortatile, gInstaller, gMsi, gAppImage, gStore, gDeb, gRpm);

  TAnalisi = class
  public
    FilePath: string;
    Nome: string;            // nome da mostrare
    Azienda: string;         // chi lo ha fatto, se lo dichiara
    Genere: TGenere;
    Bit: Integer;            // 32, 64 oppure 0
    Terminale: Boolean;      // programma da riga di comando
    Access: Boolean;         // usa archivi di Microsoft Access (.mdb)
    Gioco: Boolean;          // un gioco, o il negozio che li installa
    Pesante: Boolean;        // disegna in 3D o fa calcoli con la scheda video
    DotNetFramework: Boolean;
    DotNetVero: Boolean;     // vuole il .NET di Microsoft: quello di Wine non basta
    DotNetModerno: string;   // es. '8.0' se serve il runtime .NET scaricabile
    DotNetDesktop: Boolean;
    Impossibile: string;     // motivo per cui non puo' funzionare, o ''
    Librerie: TStringList;   // librerie richieste e non presenti accanto
    Vicini: TStringList;     // file accanto che il programma nomina
    constructor Create;
    destructor Destroy; override;
    function Descrizione: string;
    procedure Leggi(const AFile: string);
  end;

{ Estrae l'icona dell'eseguibile in un file .ico. }
function EstraiIcona(const AExe, AIco: string): Boolean;

implementation

uses StrUtils, Math, fpjson, jsonparser, uappimage{$IFNDEF DARWIN}, upacchetti{$ENDIF}, usistema;

type
  TSezione = record VA, VSize, Raw, RawSize: Cardinal; end;

  { Lettura a richiesta: i setup possono pesare centinaia di MB. }
  TPE = class
  private
    F: TFileStream;
  public
    Valido: Boolean;
    Macchina, SottoSistema: Word;
    PE64: Boolean;
    Motivo: string;
    Sez: array of TSezione;
    Dir: array[0..15] of record RVA, Size: Cardinal; end;
    FineDati: Int64;
    constructor Create(const AFile: string);
    destructor Destroy; override;
    function Leggi(APos: Int64; out Buf; N: Integer): Boolean;
    function U16(APos: Int64): Word;
    function U32(APos: Int64): Cardinal;
    function U64(APos: Int64): QWord;
    function Off(RVA: Cardinal): Int64;
    function Stringa(APos: Int64): string;
    procedure Importazioni(L: TStrings);
    function Risorsa(Tipo, Id: Integer): TBytes;   // Id < 0 = la prima
  end;

constructor TPE.Create(const AFile: string);
var
  p, opt: Int64; i, n: Integer;
begin
  F := TFileStream.Create(AFile, fmOpenRead or fmShareDenyNone);
  if U16(0) <> $5A4D then begin Motivo := Tr('non è un programma Windows'); Exit; end;
  p := U32($3C);
  if (p <= 0) or (p > F.Size - 24) or (U32(p) <> $00004550) then
  begin
    Motivo := Tr('è un programma DOS o Windows a 16 bit, troppo vecchio per Wine a 64 bit');
    Exit;
  end;
  Macchina := U16(p + 4);
  n := U16(p + 6);
  opt := p + 24;
  PE64 := U16(opt) = $20B;
  SottoSistema := U16(opt + 68);
  if PE64 then i := 112 else i := 96;
  for n := 0 to 15 do
    if n < Integer(U32(opt + i - 4)) then
    begin
      Dir[n].RVA := U32(opt + i + n * 8);
      Dir[n].Size := U32(opt + i + n * 8 + 4);
    end;
  n := U16(p + 6);
  if n > 96 then begin Motivo := Tr('il file è danneggiato'); Exit; end;
  SetLength(Sez, n);
  opt := opt + U16(p + 20);
  for i := 0 to n - 1 do
  begin
    Sez[i].VSize := U32(opt + i * 40 + 8);
    Sez[i].VA := U32(opt + i * 40 + 12);
    Sez[i].RawSize := U32(opt + i * 40 + 16);
    Sez[i].Raw := U32(opt + i * 40 + 20);
    if Int64(Sez[i].Raw) + Sez[i].RawSize > FineDati then
      FineDati := Int64(Sez[i].Raw) + Sez[i].RawSize;
  end;
  Valido := True;
end;

destructor TPE.Destroy;
begin
  F.Free;
  inherited;
end;

function TPE.Leggi(APos: Int64; out Buf; N: Integer): Boolean;
begin
  FillChar(Buf, N, 0);
  Result := (APos >= 0) and (N >= 0) and (APos + N <= F.Size);
  if not Result then Exit;
  F.Position := APos;
  Result := F.Read(Buf, N) = N;
end;

function TPE.U16(APos: Int64): Word;
begin
  Leggi(APos, Result, 2);
end;

function TPE.U32(APos: Int64): Cardinal;
begin
  Leggi(APos, Result, 4);
end;

function TPE.U64(APos: Int64): QWord;
begin
  Leggi(APos, Result, 8);
end;

function TPE.Off(RVA: Cardinal): Int64;
var i: Integer; dim: Cardinal;
begin
  for i := 0 to High(Sez) do
  begin
    dim := Sez[i].RawSize;
    if (RVA >= Sez[i].VA) and (Int64(RVA) < Int64(Sez[i].VA) + dim) then
      Exit(Int64(Sez[i].Raw) + RVA - Sez[i].VA);
  end;
  Result := -1;
end;

function TPE.Stringa(APos: Int64): string;
var c: Char;
begin
  Result := '';
  if APos < 0 then Exit;
  while (Length(Result) < 260) and Leggi(APos, c, 1) and (c <> #0) do
  begin
    Result := Result + c;
    Inc(APos);
  end;
end;

procedure TPE.Importazioni(L: TStrings);
var
  p: Int64; r: Cardinal; giri: Integer;

  procedure Aggiungi(const S: string);
  begin
    if (S <> '') and (L.IndexOf(LowerCase(S)) < 0) then L.Add(LowerCase(S));
  end;

begin
  if Dir[1].RVA <> 0 then
  begin
    p := Off(Dir[1].RVA);
    for giri := 0 to 1000 do
    begin
      if p < 0 then Break;
      r := U32(p + 12);
      if r = 0 then Break;
      Aggiungi(Stringa(Off(r)));
      Inc(p, 20);
    end;
  end;
  { Le importazioni ritardate (Dir[13]) non bloccano l'avvio: si ignorano. }
end;

function TPE.Risorsa(Tipo, Id: Integer): TBytes;
var base: Int64;

  { Ritorna l'offset del figlio con quell'id (o del primo), senza il bit alto. }
  function Figlio(Nodo: Int64; Cerca: Integer): Int64;
  var n, i: Integer; e: Int64;
  begin
    Result := -1;
    n := U16(Nodo + 12) + U16(Nodo + 14);
    for i := 0 to n - 1 do
    begin
      e := Nodo + 16 + i * 8;
      if (Cerca < 0) or (U32(e) = Cardinal(Cerca)) then
        Exit(base + (U32(e + 4) and $7FFFFFFF));
    end;
  end;

var n: Int64; dim: Cardinal;
begin
  Result := nil;
  if Dir[2].RVA = 0 then Exit;
  base := Off(Dir[2].RVA);
  if base < 0 then Exit;
  n := Figlio(base, Tipo);
  if n < 0 then Exit;
  n := Figlio(n, Id);
  if n < 0 then Exit;
  n := Figlio(n, -1);
  if n < 0 then Exit;
  dim := U32(n + 4);
  if (dim = 0) or (dim > 4 * 1024 * 1024) then Exit;
  SetLength(Result, dim);
  if not Leggi(Off(U32(n)), Result[0], dim) then Result := nil;
end;

function EstraiIcona(const AExe, AIco: string): Boolean;
var
  pe: TPE; g, img: TBytes; n, i, id: Integer; o: TFileStream;
  testa, dati: TMemoryStream; pos: Cardinal;
begin
  Result := False;
  try
    pe := TPE.Create(AExe);
    testa := TMemoryStream.Create;
    dati := TMemoryStream.Create;
    try
      if not pe.Valido then Exit;
      g := pe.Risorsa(14, -1);
      if Length(g) < 20 then Exit;
      n := g[4] or (g[5] shl 8);
      if (n = 0) or (Length(g) < 6 + n * 14) then Exit;
      testa.Write(g[0], 6);
      for i := 0 to n - 1 do
      begin
        id := g[6 + i * 14 + 12] or (g[6 + i * 14 + 13] shl 8);
        img := pe.Risorsa(3, id);
        if img = nil then Exit;
        testa.Write(g[6 + i * 14], 8);
        pos := Length(img);
        testa.Write(pos, 4);
        pos := 6 + n * 16 + dati.Size;
        testa.Write(pos, 4);
        dati.Write(img[0], Length(img));
      end;
      o := TFileStream.Create(AIco, fmCreate);
      try
        testa.Position := 0; dati.Position := 0;
        o.CopyFrom(testa, testa.Size);
        o.CopyFrom(dati, dati.Size);
      finally
        o.Free;
      end;
      Result := True;
    finally
      dati.Free; testa.Free; pe.Free;
    end;
  except
    Result := False;
  end;
end;

{ Cerca una coppia nella risorsa di versione (testo UTF-16). }
function ValoreVersione(const R: TBytes; const Chiave: string): string;
var k: RawByteString; s: RawByteString; i, p: Integer; w: UnicodeString; c: Word;
begin
  Result := '';
  if Length(R) = 0 then Exit;
  SetString(s, PAnsiChar(@R[0]), Length(R));
  k := '';
  for i := 1 to Length(Chiave) do k := k + Chiave[i] + #0;
  p := Pos(k + #0#0, s);
  if p = 0 then Exit;
  p := p - 1 + Length(k) + 2;
  while (p + 1 < Length(R)) and (R[p] = 0) and (R[p + 1] = 0) do Inc(p, 2);
  w := '';
  while p + 1 < Length(R) do
  begin
    c := R[p] or (R[p + 1] shl 8);
    if c = 0 then Break;
    w := w + WideChar(c);
    Inc(p, 2);
  end;
  { Un campo vuoto farebbe leggere l'intestazione della voce dopo. }
  for i := 1 to Length(w) do if Ord(w[i]) < 32 then Exit('');
  Result := Trim(UTF8Encode(w));
end;

function MatchDll(const N: string): Boolean;
begin
  Result := (ExtractFileExt(N) = '.dll') or (ExtractFileExt(N) = '.exe');
end;

constructor TAnalisi.Create;
begin
  Librerie := TStringList.Create;
  Librerie.Sorted := True;
  Librerie.Duplicates := dupIgnore;
  Vicini := TStringList.Create;
end;

destructor TAnalisi.Destroy;
begin
  Vicini.Free;
  Librerie.Free;
  inherited;
end;

function TAnalisi.Descrizione: string;
begin
  case Genere of
    gAppImage: Result := 'AppImage';
    gDeb: Result := Tr('Pacchetto .deb per Linux');
    gRpm: Result := Tr('Pacchetto .rpm per Linux');
    gStore: Result := Tr('Pacchetto del Microsoft Store');
    gMsi: Result := Tr('Pacchetto di installazione Windows');
    gInstaller: Result := Tr('Programma di installazione');
    gPortatile:
      if Terminale then Result := Tr('Programma da terminale')
      else Result := Tr('Programma pronto all''uso');
  else
    Result := Tr('File non riconosciuto');
  end;
  if (Genere in [gInstaller, gPortatile]) and (Bit > 0) then
    Result := Result + ' a ' + IntToStr(Bit) + ' bit';
  if DotNetFramework or DotNetVero or (DotNetModerno <> '') then Result := Result + ', .NET';
end;

{ Il motore degli archivi Access esiste solo a 32 bit. Il programma lo nomina,
  oppure ha i suoi archivi accanto (chi lo avvia puo' essere un altro .exe). }
function UsaAccess(const AFile: string): Boolean;
const
  Nomi: array[0..3] of string = ('dao360.dll', 'dao350.dll', 'dao.dbengine', 'microsoft.jet.oledb');
  { DAO.DBEngine.36, come lo scrive Visual Basic }
  Classe = #0#1#0#0#0#0#$10#0#$80#0#0#$AA#0#$6D#$2E#$A4;

  function Dentro: Boolean;
  var t: RawByteString; s, w: string; c: Char;
  begin
    t := LeggiTutto(AFile);
    if Pos(Classe, t) > 0 then Exit(True);
    t := LowerCase(t);
    for s in Nomi do
    begin
      w := '';
      for c in s do w := w + c + #0;      // lo stesso nome in UTF-16
      if (Pos(s, t) > 0) or (Pos(w, t) > 0) then Exit(True);
    end;
    Result := False;
  end;

  function Accanto(const D: string; Prof: Integer): Boolean;
  var sr: TSearchRec; n: Integer; f: TFileStream; b: string[19];
  begin
    Result := False;
    n := 0;
    if FindFirst(D + '*', faAnyFile or faSymLink, sr) = 0 then
    repeat
      Inc(n);
      if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink) <> 0) then Continue;
      if (sr.Attr and faDirectory) <> 0 then
      begin
        if Prof > 0 then Result := Accanto(D + sr.Name + '/', Prof - 1);
      end
      else if SameText(ExtractFileExt(sr.Name), '.mdb') then
        try
          f := TFileStream.Create(D + sr.Name, fmOpenRead or fmShareDenyNone);
          try
            SetLength(b, 19);
            Result := (f.Read(b[1], 19) = 19) and (Copy(b, 5, 15) = 'Standard Jet DB');
          finally
            f.Free;
          end;
        except
          on EStreamError do ;
        end;
    until Result or (n > 3000) or (FindNext(sr) <> 0);
    FindClose(sr);
  end;

begin
  Result := Dentro or (not CartellaComune(ExtractFilePath(AFile)) and Accanto(ExtractFilePath(AFile), 1));
end;

{ Le librerie del 3D. Le usano anche i programmi fatti come un browser, per
  disegnare le loro finestre: quelli non sono pesanti, salvo che abbiano anche
  un pezzo che calcola con la scheda. }
function LibreriaPesante(const N: string; ABrowser: Boolean): Boolean;
const
  Sempre: array[0..5] of string = ('d3d12.', 'd3d12core.', 'nvcuda.', 'nvencodeapi', 'opencl.', 'unityplayer.');
  Tre: array[0..8] of string = ('d3d8.', 'd3d9.', 'd3d10.', 'd3d10_1.', 'd3d11.', 'd3dx', 'vulkan-1.', 'opengl32.', 'ddraw.');
var s: string;
begin
  Result := False;
  for s in Sempre do if StartsText(s, N) then Exit(True);
  if ABrowser then Exit;
  for s in Tre do if StartsText(s, N) then Exit(True);
end;

{ Un gioco si riconosce dal nome del suo negozio, o dal motore che ha accanto. }
function PareGioco(const ANomi: string; AAccanto, ALibrerie: TStrings): Boolean;
const
  Negozi: array[0..12] of string = ('battle.net', 'battlenet', 'blizzard', 'epic games', 'epicinstaller',
    'epicgames', 'gog galaxy', 'gog.com', 'ubisoft', 'eaappinstaller', 'eadesktop', 'rockstar games', 'amazon games');
  Motori: array[0..7] of string = ('unityplayer.dll', 'gameassembly.dll', 'steam_api.dll', 'steam_api64.dll',
    'eossdk-win64-shipping.dll', 'eossdk-win32-shipping.dll', 'galaxy.dll', 'galaxy64.dll');
var s, n: string;
begin
  Result := True;
  n := LowerCase(ANomi);
  for s in Negozi do if Pos(s, n) > 0 then Exit;
  if Pos('-win64-shipping.exe', n) > 0 then Exit;          // Unreal
  for s in Motori do if (AAccanto.IndexOf(s) >= 0) or (ALibrerie.IndexOf(s) >= 0) then Exit;
  Result := False;
end;

procedure TAnalisi.Leggi(const AFile: string);
var
  pe: TPE; ver: TBytes; acc, veri: TStringList; cart, s, desc: string; sr: TSearchRec;

  { Tutti i file accanto al programma. }
  procedure ElencaAccanto;
  begin
    acc.Sorted := True;
    acc.Duplicates := dupIgnore;
    if FindFirst(cart + '*', faAnyFile, sr) = 0 then
    repeat
      if ((sr.Attr and faDirectory) = 0) and not SameText(sr.Name, ExtractFileName(AFile)) then
      begin
        acc.Add(LowerCase(sr.Name));
        veri.Values[LowerCase(sr.Name)] := sr.Name;
      end;
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;

  { Molti programmi caricano le librerie (o lanciano altri .exe) a mano, senza
    dichiararlo: il nome del file accanto pero' e' scritto dentro il programma. }
  procedure CitateDentro(P: TPE; L: TStrings);
  var t: RawByteString; n: Int64;

    { A ogni punto ricostruisce il nome di file che gli sta intorno e lo cerca
      fra i vicini. Passo 1 = testo semplice, 2 = UTF-16. }
    procedure Passata(Passo: Integer);
    var i, a, z, q: Integer; pre, est: string; k: Integer;

      function Car(X: Integer): Char;
      begin
        if (X < 1) or (X > n) or ((Passo = 2) and ((X = n) or (t[X + 1] <> #0))) then Exit(#0);
        Result := t[X];
        if Result in ['A'..'Z'] then Result := Chr(Ord(Result) + 32);
      end;

    begin
      for i := 1 to n do
      begin
        if t[i] <> '.' then Continue;
        est := '.';
        z := i + Passo;
        while (Length(est) < 9) and (Car(z) in ['a'..'z', '0'..'9', '_']) do
        begin
          est := est + Car(z);
          Inc(z, Passo);
        end;
        if Length(est) < 2 then Continue;
        pre := '';
        a := i - Passo;
        while (Length(pre) < 80) and
          (Car(a) in ['a'..'z', '0'..'9', ' ', '_', '-', '.', '(', ')', '+']) do
        begin
          pre := Car(a) + pre;
          Dec(a, Passo);
          if acc.Find(pre + est, k) then
          begin
            q := L.IndexOf(acc[k]);
            if (q < 0) and MatchDll(acc[k]) then L.Add(acc[k]);
            if Vicini.IndexOf(veri.Values[acc[k]]) < 0 then Vicini.Add(veri.Values[acc[k]]);
          end;
        end;
      end;
    end;

  begin
    n := P.F.Size;
    if n > 64 * 1024 * 1024 then n := 64 * 1024 * 1024;
    if (acc.Count = 0) or (n <= 0) then Exit;
    SetLength(t, n);
    if not P.Leggi(0, t[1], n) then Exit;
    Passata(1);
    Passata(2);
  end;

  { Segue la catena: programma -> DLL accanto -> altre DLL. Solo quelle
    davvero richieste, cosi' una cartella Scaricati piena non disturba. }
  procedure Segui(P: TPE);
  var imp: TStringList; i, j, k: Integer; sub: TPE; fatte: TStringList;
  begin
    imp := TStringList.Create;
    fatte := TStringList.Create;
    try
      P.Importazioni(imp);
      CitateDentro(P, imp);
      i := 0;
      while (i < imp.Count) and (i < 400) do
      begin
        k := -1;
        for j := 0 to acc.Count - 1 do
          if SameText(acc[j], imp[i]) then k := j;
        if k < 0 then Librerie.Add(imp[i])
        else if fatte.IndexOf(imp[i]) < 0 then
        begin
          fatte.Add(imp[i]);
          try
            if Vicini.IndexOf(veri.Values[acc[k]]) < 0 then Vicini.Add(veri.Values[acc[k]]);
            sub := TPE.Create(cart + veri.Values[acc[k]]);
            try
              if sub.Valido then sub.Importazioni(imp);
            finally
              sub.Free;
            end;
          except
            on E: EStreamError do ;
          end;
        end;
        Inc(i);
      end;
    finally
      fatte.Free; imp.Free;
    end;
  end;

  function UsaScheda: Boolean;
  var i, k: Integer; browser: Boolean;
  begin
    Result := True;
    browser := acc.Find('libcef.dll', k) or acc.Find('icudtl.dat', k) or acc.Find('chrome_100_percent.pak', k);
    for i := 0 to Librerie.Count - 1 do if LibreriaPesante(Librerie[i], browser) then Exit;
    if acc.Find('unityplayer.dll', k) then Exit;
    Result := False;
  end;

  { Setup riconosciuti dalle firme nel file, poi dal nome. }
  { Un programma vecchio che ne chiama uno .NET: lo dice solo il file
    di configurazione accanto, con lo stesso nome e a volte un'altra estensione.
    Lo chiama come un componente di Windows: solo il .NET originale lo registra. }
  function PartiDotNet: Boolean;
  var r: TSearchRec; b, c: string;
  begin
    Result := False;
    b := LowerCase(ChangeFileExt(ExtractFileName(AFile), '.'));
    if FindFirst(ExtractFilePath(AFile) + '*', faAnyFile, r) = 0 then
      repeat
        if not (StartsStr(b, LowerCase(r.Name)) and EndsStr('.config', LowerCase(r.Name))) then Continue;
        c := LeggiTutto(ExtractFilePath(AFile) + r.Name);
        Result := (Pos('schemas-microsoft-com:asm', c) > 0) or (Pos('supportedRuntime', c) > 0);
      until Result or (FindNext(r) <> 0);
    FindClose(r);
  end;

  { Come lo scrive Windows: due byte per lettera. }
  function Largo(const S: string): RawByteString;
  var c: Char;
  begin
    Result := '';
    for c in S do Result := Result + c + #0;
  end;

  function PareInstaller: Boolean;
  const
    Firme: array[0..5] of string = ('Inno Setup', 'Nullsoft', 'InstallShield',
      'WixBundle', '.wixburn', 'InstallAware');
  var b: TBytes; t: RawByteString; n: Int64; i: Integer; nome: string;

    function Blocco(APos: Int64; ADim: Integer): Boolean;
    var h: Integer;
    begin
      Result := False;
      if APos < 0 then APos := 0;
      if APos + ADim > n then ADim := n - APos;
      if ADim <= 0 then Exit;
      SetLength(b, ADim);
      if not pe.Leggi(APos, b[0], ADim) then Exit;
      SetString(t, PAnsiChar(@b[0]), ADim);
      for h := 0 to High(Firme) do
        if Pos(Firme[h], t) > 0 then Exit(True);
    end;

  begin
    n := pe.F.Size;
    nome := LowerCase(ExtractFileName(AFile));
    for i := 0 to High(Firme) do
      if Pos(LowerCase(Firme[i]), LowerCase(desc)) > 0 then Exit(True);
    { Le firme da sole ingannano (un compilatore di setup le contiene):
      servono dati in coda, o il nome. }
    Result := (Pos('setup', nome) > 0) or (Pos('install', nome) > 0)
      or (Pos('redist', nome) > 0) or (Pos('setup', LowerCase(desc)) > 0)
      or (Pos('installer', LowerCase(desc)) > 0);
    if (not Result) and (n - pe.FineDati > 200 * 1024) then
      Result := Blocco(0, 1024 * 1024);
    { CapCut e simili hanno un installatore fatto in casa: quasi tutto il file e'
      roba in coda, e dentro c'e' la voce da scrivere tra i programmi installati. }
    if (not Result) and (n - pe.FineDati > 20 * 1024 * 1024) and (n - pe.FineDati > n div 2) then
    begin
      SetLength(b, Min(pe.FineDati, 8 * 1024 * 1024));
      if (Length(b) > 0) and pe.Leggi(0, b[0], Length(b)) then
      begin
        SetString(t, PAnsiChar(@b[0]), Length(b));
        Result := (Pos('CurrentVersion\Uninstall', t) > 0) or
          (Pos(Largo('CurrentVersion\Uninstall'), t) > 0);
      end;
    end;
  end;

  procedure CercaDotNetModerno;
  var j: TJSONData; o: TJSONObject; st: TStringList; a: TJSONArray; i: Integer;

    procedure Voce(D: TJSONData);
    var v: string;
    begin
      if not (D is TJSONObject) then Exit;
      v := TJSONObject(D).Get('version', '');
      if v = '' then Exit;
      if Pos('WindowsDesktop', TJSONObject(D).Get('name', '')) > 0 then
        DotNetDesktop := True;
      i := Pos('.', v);
      if i > 0 then DotNetModerno := Copy(v, 1, i) + Copy(v, i + 1, 1);
    end;

  var x, y: Integer;
  begin
    s := ChangeFileExt(AFile, '.runtimeconfig.json');
    if not FileExists(s) then Exit;
    st := TStringList.Create;
    j := nil;
    try
      try
        st.LoadFromFile(s);
        j := GetJSON(st.Text);
        if not (j is TJSONObject) then Exit;
        o := TJSONObject(j).Get('runtimeOptions', TJSONObject(nil));
        if o = nil then Exit;
        Voce(o.Find('framework'));
        a := o.Get('frameworks', TJSONArray(nil));
        if a <> nil then
        begin
          y := a.Count;
          for x := 0 to y - 1 do Voce(a[x]);
        end;
      except
        on E: Exception do ;
      end;
    finally
      j.Free; st.Free;
    end;
  end;

const
  MagicOLE: array[0..7] of Byte = ($D0, $CF, $11, $E0, $A1, $B1, $1A, $E1);
var m: array[0..7] of Byte; linux: Boolean;
begin
  FilePath := AFile;
  Nome := ChangeFileExt(ExtractFileName(AFile), '');
  cart := ExtractFilePath(AFile);
  if DirectoryExists(AFile) then
  begin
    Impossibile := Tr('è una cartella: trascina il programma che c''è dentro');
    Exit;
  end;
  Impossibile := ControllaAppImage(AFile, linux);
  if linux then
  begin
    Genere := gAppImage;
    Bit := 64;
    Exit;
  end;
  {$IFNDEF DARWIN}
  if GenerePacco(AFile) <> paNo then
  begin
    Genere := gDeb;
    if GenerePacco(AFile) = paRpm then Genere := gRpm;
    Bit := 64;
    s := NomePacco(AFile, GenerePacco(AFile));
    if s <> '' then Nome := s;
    Exit;
  end;
  {$ENDIF}
  pe := nil;
  acc := TStringList.Create;
  veri := TStringList.Create;
  try
    try
      pe := TPE.Create(AFile);
    except
      on E: EStreamError do
      begin
        Impossibile := Tr('non riesco ad aprire il file');
        Exit;
      end;
    end;
    pe.Leggi(0, m, 8);
    if CompareByte(m, MagicOLE, 8) = 0 then
    begin
      if LowerCase(ExtractFileExt(AFile)) = '.msi' then
      begin
        Genere := gMsi;
        Gioco := PareGioco(ExtractFileName(AFile), acc, Librerie);
      end
      else Impossibile := Tr('non è un programma Windows');
      Exit;
    end;
    { I pacchetti del Microsoft Store: Wine non li sa aprire. }
    s := LowerCase(ExtractFileExt(AFile));
    if (m[0] = Ord('P')) and (m[1] = Ord('K')) and
      ((s = '.msix') or (s = '.msixbundle') or (s = '.appx') or (s = '.appxbundle')) then
    begin
      Genere := gStore;
      Bit := 64;
      if Pos('_', Nome) > 0 then Nome := Copy(Nome, 1, Pos('_', Nome) - 1);
      Exit;
    end;
    if not pe.Valido then begin Impossibile := pe.Motivo; Exit; end;
    if LowerCase(ExtractFileExt(AFile)) = '.dll' then
    begin
      Impossibile := Tr('è una libreria, non un programma: trascina il file .exe');
      Exit;
    end;
    case pe.Macchina of
      $014C: Bit := 32;
      $8664: Bit := 64;
      $AA64, $01C4: Impossibile := Tr('è fatto per computer ARM: cerca la versione x64');
    else
      Impossibile := Tr('è fatto per un processore diverso da quello di questo computer');
    end;
    if pe.SottoSistema = 1 then Impossibile := Tr('è un driver di Windows, non un programma');
    if Impossibile <> '' then Exit;

    Terminale := pe.SottoSistema = 3;
    DotNetFramework := pe.Dir[14].RVA <> 0;
    ver := pe.Risorsa(16, -1);
    desc := ValoreVersione(ver, 'FileDescription') + ' ' + ValoreVersione(ver, 'Comments') +
      ' ' + ValoreVersione(ver, 'InternalName') + ' ' + ValoreVersione(ver, 'OriginalFilename');
    Azienda := ValoreVersione(ver, 'CompanyName');
    s := ValoreVersione(ver, 'ProductName');
    if (s = '') or (Length(s) > 60) then s := ValoreVersione(ver, 'FileDescription');
    { Un nome che non dice nulla: meglio quello del file. }
    if (s <> '') and (Length(s) <= 60) and not AnsiMatchText(s, ['Loader', 'Launcher', 'Application',
      'Project1', 'Progetto1']) then Nome := s;

    if PareInstaller then Genere := gInstaller else Genere := gPortatile;
    ElencaAccanto;
    Segui(pe);
    Pesante := (Genere = gPortatile) and UsaScheda;
    { Accanto a un setup c'e' di tutto: li' conta solo il nome. }
    if Genere = gInstaller then acc.Clear;
    Gioco := PareGioco(Nome + '|' + Azienda + '|' + desc + '|' + ExtractFileName(AFile), acc, Librerie);
    CercaDotNetModerno;
    if DotNetModerno <> '' then DotNetFramework := False;
    if (Genere = gPortatile) and (DotNetModerno = '') and not DotNetFramework then
      DotNetVero := PartiDotNet;
    Access := (Genere = gPortatile) and (Bit = 32) and UsaAccess(AFile);
  finally
    veri.Free;
    acc.Free;
    pe.Free;
  end;
end;

end.
