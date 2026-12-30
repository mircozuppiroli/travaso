unit umotore;
{ Ogni versione di Wine ha un suo ambiente, comune ai programmi che la usano; un
  programma resta sulla versione con cui ha funzionato. Installa quello che serve, avvia
  il programma, controlla che si apra e lo mette nel menu. I rimedi valgono solo
  per il programma che li chiede. }

{$mode objfpc}{$H+}

interface

uses ulingua, uprogrammi, Classes, SysUtils, Graphics, uanalisi, usistema, uappimage, ulinux, uaspetto, uweb{$IFNDEF DARWIN}, urete{$ENDIF};

type
  TStato = (stAttesa, stInCorso, stFatto, stErrore);
  TTipoPasso = (tpWine, tpAmbiente, tpCopia, tpComponente, tpRicetta, tpAccess, tpNetVero, tpInstalla, tpProva, tpMenu, tpLinux, tpValuta, tpRete);

  TPasso = record
    Tipo: TTipoPasso;
    Testo: string;
    Comp: Integer;
    Stato: TStato;
    Nota: string;            // nell'elenco dei passi
    Spiega: string;          // che cosa sta facendo e perche', per la barra
  end;

  TCopia = (cpNo, cpTutta, cpVicini);

  TCambio = procedure of object;
  { Una domanda all'utente; chiamata dal thread di lavoro. }
  TChiedi = function(const S, ASi, ANo: string): Boolean of object;
  { Il programma e' aperto: va meglio? }
  TMeglio = (mgSi, mgNo, mgBasta);
  TChiediMeglio = function: TMeglio of object;

  {$IFNDEF DARWIN}
  { Nome, password e lettera per una cartella di rete. False = lascia stare. }
  TChiediRete = function(var D: TDatiRete): Boolean of object;
  {$ENDIF}

  TMotore = class
  private
    FPunto: string;          // programma su un server: dove e' collegato
    FDisco: Char;
    {$IFNDEF DARWIN}
    FRete: TRete;
    {$ENDIF}
    FA: TAnalisi;
    FWine, FLog, FErroriOCX: string;
    FBase: string;           // versione di Wine bloccata per questo programma
    FSintomo: TSintomo;      // quello che si sta valutando
    FProvataIA: Boolean;
    FCure: string;           // quelle gia' provate dall'IA, tra spazi
    FCercato: Boolean;       // si e' guardato anche sul web
    FPagina: Int64;          // quando si e' chiesta l'ultima pagina
    FPrefix: string;         // ambiente in uso: quello comune, o uno privato
    FPresi, FTotale: Int64;  // scarico in piu' pezzi: gia' presi e totale
    FDir: string;            // scheda di questo programma
    FInizio: Int64;          // quando e' partita l'installazione
    FPrimaDis: string;       // programmi disinstallabili prima del setup
    FCambio: TCambio;
    FExe, FArgs, FCartella: string;
    FCopia: TCopia;
    FApp: TDatiApp;
    FImmagine: string;
    FSenzaProton: Boolean;    // l'utente ha preferito il Wine normale
    FNvidia, FNvidiaPrima, FPesante: Boolean;  // usa la scheda NVIDIA
    FErroreAtteso: Boolean;       // si e' gia' aspettato dopo un errore, per niente
    FDice: string;                // l'errore mostrato dal programma stesso
    FPrima, FPrimaExe, FPrimaCart: string;    // com'era, prima di provare un rimedio
    {$IFNDEF DARWIN}
    procedure CollegaRete(I: Integer);
    {$ENDIF}
    procedure LeggiRete;
    function PerWine: string;
    procedure Dettaglio(const S: string);
    procedure Nota(I: Integer; const S: string);
    procedure Dice(I: Integer; const ANota, ASpiega: string);
    procedure Stato(I: Integer; S: TStato);
    procedure Aggiungi(T: TTipoPasso; const S: string; C: Integer = -1);
    function Esegui(const AProg: string; const AArgs: array of string;
      APassoNota: Integer = -1; const AFile: string = ''; ATimeout: Integer = 0): Integer;
    function Wine(const AArgs: array of string): Integer;
    function FileIni(const S, K, D: string): string;
    procedure ScriviIni(const S, K, V: string);
    function CompPronto(C: Integer): Boolean;
    function IdProg: string;
    function Rimedio(const AChiave, AVoce, AValore: string): Integer;
    procedure ScegliScheda;
    function Comune: string;
    function VersionePer: string;
    procedure UsaPrefisso(const APrefix: string);
    procedure InstallaWine(I: Integer);
    procedure PrendiWine(const AVer: string; I: Integer);
    procedure Scrivibili;
    procedure Stacca;
    procedure Tieni;
    procedure LibrerieVere;
    function AccessPronto: Boolean;
    procedure PreparaAccess(I: Integer);
    procedure MettiAdo(const APacco: string);
    procedure PrendiProton(I: Integer);
    function MettiRicetta(const ACura: string): Integer;
    procedure Spazio(const ADir: string);
    procedure CorreggiWine(const AVer: string);
    function WinePiuNuovo(I: Integer; ATerminale: Boolean): Boolean;
    procedure Alleggerisci(const ADir: string; ABit: Integer);
    procedure CreaAmbiente;
    procedure InstallaComponente(C, I: Integer);
    procedure Scarica(const AUrl, AFile, ANome: string; I: Integer);
    procedure Strumento(const ANome: string);
    procedure UsaRicetta(R, I: Integer);
    procedure PrendiRicette(I: Integer);
    procedure PreparaNetVero(I: Integer);
    procedure VerificaImpronta(const AFile, AImpronta, ANome: string);
    function Privato: string;
    procedure MettiDesktop;
    function DiRicetta(K: Integer): Boolean;
    function Adatto(K: Integer; ASintomo: TSintomo): Boolean;
    function PaginaWeb(const AUrl: string): string;
    function CercaNelWeb(I: Integer): TMenzioni;
    function UsaRicettaProgramma: Boolean;
    procedure TogliRicettaProgramma;
    function ProvaRicetta(I: Integer; ATerminale: Boolean; out AMotivo: string): Boolean;
    function PreparaIA(I: Integer): Boolean;
    function Modello(const ADomanda, AGrammatica: string; AParole: Integer): string;
    function ChiediIA(const ARegistro, AEscluse: string): string;
    function ErroriDaVivo: string;
    function CuraIA(I: Integer; ATerminale: Boolean): Boolean;
    procedure NuovoWine(I: Integer; const AVer: string);
    procedure Winetricks(const ACura: string; I: Integer);
    procedure MettiDxvk(I: Integer);
    procedure CopiaPerProva(ALeggera: Boolean);
    procedure ButtaCopia;
    procedure FineProva;
    procedure Applica(I: Integer);
    procedure ValutaOra;
    procedure AspettaInstallatore;
    procedure EseguiInstaller;
    procedure RegistraOCX;
    function Nuovo(const F: string): Boolean;
    function TrovaInstallato: Boolean;
    function Comp4(const ADll: string): Integer;
    function ProvaUna(I, ASecondi: Integer; ATerminale: Boolean;
      out AMotivo: string): Boolean;
    procedure Prova(I: Integer);
    procedure CopiaAlSicuro;
    function QuantaCartella: TCopia;
    procedure IconaPng;
    procedure MettiNelMenu;
    procedure NomeApp;
    procedure CopiaApp;
    procedure LancioApp(AEstrai: Boolean);
    procedure ProvaApp(I: Integer);
    procedure MenuApp;
    procedure SvgInPng;
    procedure MettiFlatpak;
    procedure MettiPacchetto;
    procedure MettiSito;
    procedure ProvaLinux;
    function Unix(const W: string): string;
    procedure ScriviLancio;
    function SenzaNvidia: string;
    function ProvaScheda(I, ASecondi: Integer; ATerminale: Boolean; out AMotivo: string): Boolean;
  public
    Passi: array of TPasso;
    Avvisi: TStringList;     // cose che non posso sistemare da solo
    Informazione: string;    // da sapere, ma non e' un problema
    Riuscito: Boolean;
    Messaggio: string;       // esito in parole semplici
    Annullato: Boolean;
    Linux: TVersione;        // se c'e', si installa questa al posto di Wine
    Chiedi: TChiedi;         // nil = nessuno a cui chiedere
    Meglio: TChiediMeglio;
    { Il programma non si e' aperto col rimedio che si sa giusto: riprovare
      (mgSi), passare ad altro (mgNo) o fermarsi. }
    NonAperto: TChiediMeglio;
    {$IFNDEF DARWIN}
    ChiediRete: TChiediRete;
    {$ENDIF}
    Valuta: Boolean;         // il programma c'e' gia': si cercano rimedi
    Descrizione: string;     // siAltro: il problema, con le parole dell'utente
    Schermo: TPoint;             // lo spazio libero sullo schermo
    Limite: string;              // cosa cambia con il rimedio in prova
    constructor Create(A: TAnalisi; ACambio: TCambio);
    destructor Destroy; override;
    procedure Pianifica;
    { "Valuta Malfunzionamenti": un rimedio alla volta, su una copia. }
    procedure PianificaRimedi(const P: TProgramma; ASintomo: TSintomo);
    function Fase: string;   // cosa sta facendo, in parole semplici
    procedure Vai;           // lungo: da chiamare fuori dal thread grafico
    procedure Annulla;
    property Log: string read FLog;
    property Scheda: string read FDir;
  end;

procedure ApriProgramma(const ADir: string);
{ Vero se quel programma usava la scheda NVIDIA: d'ora in poi no. }
function ProvatoConNvidia(const ADir: string): Boolean;
procedure RimediInterrotti;

{ Salva in PNG l'immagine piu' grande di un .ico. Solo dal thread principale. }
function IcoInPng(const AIco, APng: string): Boolean;
{ Qualsiasi immagine che il sistema sa leggere, anche SVG. }
function ImmagineInPng(const ADa, APng: string): Boolean;

{$IFNDEF DARWIN}
{ I file aperti da piu' computer: vedi rete/condivisi.c. }
procedure ProteggiFileInRete(const AVer: string);
{$ENDIF}

implementation

uses Process, IniFiles, StrUtils, BaseUnix, Unix, DateUtils, ufinestre, uricette, uia, unvidia{$IFNDEF DARWIN}, upacchetti{$ENDIF}
  {$IFDEF DARWIN}, umac{$ENDIF}
  {$IFDEF LCLGtk3}, LazGdkPixbuf2, LazGLib2, LazGObject2{$ENDIF};

type
  EStop = class(Exception);

  TComponente = record
    Id, Nome: string;
    Dll: string;             // inizio dei nomi delle librerie che lo richiedono
    Url32, Url64, Opzioni: string;
  end;

const
  MSD = 'https://download.microsoft.com/download/1/6/';
  cMono = 4;
  cNet = 5;
  Comp: array[0..5] of TComponente = (
    (Id: 'vc2022'; Nome: 'Microsoft Visual C++ 2015-2022';
     Dll: 'vcruntime140 msvcp140 mfc140 concrt140 vcomp140 vcamp140 vccorlib140';
     Url32: 'https://aka.ms/vs/17/release/vc_redist.x86.exe';
     Url64: 'https://aka.ms/vs/17/release/vc_redist.x64.exe';
     Opzioni: '/install /quiet /norestart'),
    (Id: 'vc2013'; Nome: 'Microsoft Visual C++ 2013';
     Dll: 'msvcr120 msvcp120 mfc120 vcomp120 vccorlib120';
     Url32: 'https://aka.ms/highdpimfc2013x86enu';
     Url64: 'https://aka.ms/highdpimfc2013x64enu';
     Opzioni: '/install /quiet /norestart'),
    (Id: 'vc2012'; Nome: 'Microsoft Visual C++ 2012';
     Dll: 'msvcr110 msvcp110 mfc110 vcomp110 vccorlib110';
     Url32: MSD + 'B/16B06F60-3B20-4FF2-B699-5E9B7962F9AE/VSU_4/vcredist_x86.exe';
     Url64: MSD + 'B/16B06F60-3B20-4FF2-B699-5E9B7962F9AE/VSU_4/vcredist_x64.exe';
     Opzioni: '/install /quiet /norestart'),
    (Id: 'vc2010'; Nome: 'Microsoft Visual C++ 2010';
     Dll: 'msvcr100 msvcp100 mfc100 vcomp100';
     Url32: MSD + '5/165255E7-1014-4D0A-B094-B6A430A6BFFC/vcredist_x86.exe';
     Url64: MSD + '5/165255E7-1014-4D0A-B094-B6A430A6BFFC/vcredist_x64.exe';
     Opzioni: '/q /norestart'),
    (Id: 'mono'; Nome: 'supporto per i programmi .NET'; Dll: '';
     Url32: ''; Url64: ''; Opzioni: ''),
    (Id: 'net'; Nome: 'Microsoft .NET'; Dll: '';
     Url32: ''; Url64: ''; Opzioni: '/install /quiet /norestart'));

const
  { Il motore degli archivi Access. Microsoft non lo offre piu': resta la copia
    dell'archivio di internet, controllata con l'impronta. }
  JetUrl = 'https://web.archive.org/web/20210225171713/http://download.microsoft.com/download/' +
    '4/3/9/4393c9ac-e69e-458d-9f6d-2fe191c51469/Jet40SP8_9xNT.exe';
  JetImpronta = 'b060246cd499085a31f15873689d5fa7df817e407c8261a5c71fa6b9f7042560';
  MdacUrl = 'https://web.archive.org/web/20070127061938/https://download.microsoft.com/download/' +
    '4/a/a/4aafff19-9d21-4d35-ae81-02c48dcbbbff/MDAC_TYP.EXE';
  MdacImpronta = '157ebae46932cb9047b58aa849ac1885e8cbd2f218810cb83e57613b49c679d6';

function ImmagineInPng(const ADa, APng: string): Boolean;
{$IFDEF LCLGtk3}
var p: PGdkPixbuf; e: PGError;
begin
  e := nil;
  p := gdk_pixbuf_new_from_file_at_size(PChar(ADa), 256, 256, @e);
  Result := p <> nil;
  if not Result then Exit;
  Result := gdk_pixbuf_savev(p, PChar(APng), 'png', nil, nil, @e);
  g_object_unref(PGObject(p));
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function IcoInPng(const AIco, APng: string): Boolean;
var ic: TIcon; png: TPortableNetworkGraphic; k, m, quale: Integer;
begin
  Result := False;
  ic := TIcon.Create;
  png := TPortableNetworkGraphic.Create;
  try
    try
      ic.LoadFromFile(AIco);
      m := 0; quale := 0;
      for k := 0 to ic.Count - 1 do
      begin
        ic.Current := k;
        if ic.Width >= m then begin m := ic.Width; quale := k; end;
      end;
      ic.Current := quale;
      png.Assign(ic);
      png.SaveToFile(APng);
      Result := True;
    except
      on E: Exception do Result := False;   // icona strana: se ne fa a meno
    end;
  finally
    png.Free; ic.Free;
  end;
end;

procedure Cerca(const ADir, AExt: string; L: TStrings; Prof: Integer = 0);
var sr: TSearchRec;
begin
  if Prof > 12 then Exit;
  if FindFirst(ADir + '*', faAnyFile or faSymLink, sr) = 0 then
  repeat
    if (sr.Name = '.') or (sr.Name = '..') then Continue;
    if (sr.Attr and faSymLink) <> 0 then Continue;   // mai uscire dall'ambiente
    if (sr.Attr and faDirectory) <> 0 then
    begin
      if not ((Prof = 0) and SameText(sr.Name, 'windows')) then
        Cerca(ADir + sr.Name + '/', AExt, L, Prof + 1);
    end
    else if SameText(ExtractFileExt(sr.Name), AExt) then
      L.Add(ADir + sr.Name);
  until FindNext(sr) <> 0;
  FindClose(sr);
end;

{ --- TMotore --- }

constructor TMotore.Create(A: TAnalisi; ACambio: TCambio);
begin
  FA := A;
  FCambio := ACambio;
  Avvisi := TStringList.Create;
end;

destructor TMotore.Destroy;
begin
  Avvisi.Free;
  inherited;
end;

{ Solo nel registro. }
procedure TMotore.Dettaglio(const S: string);
var f: TFileStream; t: string;
begin
  { In coda, senza riscriverlo: il programma puo' starci scrivendo. }
  try
    if FileExists(FLog) then f := TFileStream.Create(FLog, fmOpenWrite or fmShareDenyNone)
    else f := TFileStream.Create(FLog, fmCreate);
    try
      f.Seek(0, soEnd);
      t := LineEnding + 'Travaso: ' + S + LineEnding;
      f.WriteBuffer(t[1], Length(t));
    finally
      f.Free;
    end;
  except
    on EStreamError do ;            // il registro non deve fermare il lavoro
  end;
end;

procedure TMotore.Nota(I: Integer; const S: string);
begin
  if (I < 0) or (Passi[I].Nota = S) then Exit;
  Passi[I].Nota := S;
  if Assigned(FCambio) then FCambio();
end;

{ La spiegazione resta finche' non ne arriva un'altra: gli scarichi e le note
  brevi non la tolgono. }
procedure TMotore.Dice(I: Integer; const ANota, ASpiega: string);
begin
  if I < 0 then Exit;
  Passi[I].Spiega := ASpiega;
  Passi[I].Nota := ANota;
  if Assigned(FCambio) then FCambio();
end;

procedure TMotore.Stato(I: Integer; S: TStato);
begin
  Passi[I].Stato := S;
  Passi[I].Spiega := '';
  if S <> stInCorso then Passi[I].Nota := '';
  if Assigned(FCambio) then FCambio();
end;

procedure TMotore.Aggiungi(T: TTipoPasso; const S: string; C: Integer);
begin
  SetLength(Passi, Length(Passi) + 1);
  with Passi[High(Passi)] do
  begin
    Tipo := T; Testo := S; Comp := C; Stato := stAttesa; Nota := ''; Spiega := '';
  end;
end;

{ Quanto copiare: la cartella intera se e' sua e non e' enorme; solo i file che
  nomina se sta in una cartella comune (Scaricati...); niente se e' troppo. }
function TMotore.QuantaCartella: TCopia;
const MaxByte = 1024 * 1024 * 1024; MaxFile = 5000;
var tot: Int64; n: Integer;

  procedure Somma(const D: string; Prof: Integer);
  var sr: TSearchRec;
  begin
    if FindFirst(D + '*', faAnyFile or faSymLink, sr) = 0 then
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then Continue;
      Inc(n);
      if (sr.Attr and faSymLink) <> 0 then Continue;
      if (sr.Attr and faDirectory) <> 0 then
      begin
        if Prof < 20 then Somma(D + sr.Name + '/', Prof + 1);
      end
      else Inc(tot, sr.Size);
    until (tot > MaxByte) or (n > MaxFile) or (FindNext(sr) <> 0);
    FindClose(sr);
  end;

begin
  if CartellaComune(ExtractFilePath(FA.FilePath)) then Exit(cpVicini);
  tot := 0; n := 0;
  Somma(ExtractFilePath(FA.FilePath), 0);
  if (tot > MaxByte) or (n > MaxFile) then Result := cpNo else Result := cpTutta;
end;

procedure TMotore.CopiaAlSicuro;
var dest, da, f: string; n: Integer;
begin
  da := ExtractFilePath(FA.FilePath);
  dest := FPrefix + '/drive_c/Travaso/' + ExtractFileName(FDir) + '/';
  ForceDirectories(dest);
  { -u: se il programma era gia' stato preparato, i file cambiati restano. }
  if FCopia = cpTutta then
    n := Esegui('cp', ['-a', '-u', '--reflink=auto', '--', da + '.', dest])
  else begin
    n := Esegui('cp', ['-a', '-u', '--reflink=auto', '--', FA.FilePath, dest]);
    for f in FA.Vicini do
      if n = 0 then n := Esegui('cp', ['-a', '-u', '--reflink=auto', '--', da + f, dest]);
  end;
  if n <> 0 then raise EStop.Create(Tr('Non riesco a copiare il programma: forse manca spazio sul disco.'));
  FExe := dest + ExtractFileName(FA.FilePath);
  ScriviIni('programma', 'cartella', ExcludeTrailingPathDelimiter(dest));
  FCartella := dest;
  if FileIni('programma', 'copiato', '') = '' then
    ScriviIni('programma', 'copiato', IntToStr(DateTimeToFileDate(Now)));
end;

function TMotore.Comune: string;
begin
  Result := AmbienteDi(FBase);
end;

{ Un programma gia' pronto resta sulla sua versione, anche se lo si reinstalla. }
function TMotore.VersionePer: string;
var p: TProgramma;
begin
  for p in Programmi do
    if p.Completo and (p.Origine = FA.FilePath) and not p.AppImage and not p.Sito
      and (p.Flatpak = '') and (p.Pacchetto = '') and (TrovaWine(p.Wine) <> '') then Exit(p.Wine);
  Result := IfThen(WineAdatto, WinePrincipale, '');
  { Una cartella di rete la vede solo il Wine principale. }
  if FA.Gioco and not FSenzaProton and ProtonAdatto {$IFNDEF DARWIN} and (ReteDi(FA.FilePath).Server = '') {$ENDIF} then
    Result := WineGiochi;
end;

{ L'ambiente decide anche il Wine: usarne un altro lo cambierebbe per sempre. }
procedure TMotore.UsaPrefisso(const APrefix: string);
begin
  FPrefix := APrefix;
  if APrefix = Comune then FWine := TrovaWine(FBase)
  else FWine := TrovaWine(VersioneDi(APrefix));
end;

procedure TMotore.Pianifica;
var i, k: Integer; d, dir, testo: string; serve: array[0..5] of Boolean; preso: Boolean;
  ric: array[0..High(Ricette)] of Boolean;
begin
  SetLength(Passi, 0);
  Avvisi.Clear;
  FillChar(serve, SizeOf(serve), 0);
  FillChar(ric, SizeOf(ric), 0);
  if FA.Genere = gAppImage then
  begin
    Informazione := Linux.Frase;
    Aggiungi(tpCopia, Tr('Ne metto una copia al sicuro: l''originale non si tocca'));
    Aggiungi(tpProva, Tr('Apro il programma e controllo che parta'));
    Aggiungi(tpMenu, {$IFDEF DARWIN}Tr('Lo metto nell''elenco dei tuoi programmi'){$ELSE}Tr('Lo metto nel menu delle applicazioni'){$ENDIF});
    Exit;
  end;
  if Linux.Modo <> mNessuno then
  begin
    Informazione := Linux.Frase;
    if Linux.Modo <> mWeb then Aggiungi(tpLinux, Tr('Installo la versione per Linux'))
    else Aggiungi(tpLinux, Tr('Lo metto nel menu delle applicazioni'));
    Aggiungi(tpProva, Tr('Apro il programma e controllo che parta'));
    Exit;
  end;
  FBase := VersionePer;
  UsaPrefisso(Comune);
  dir := LibrerieWine(FA.Bit, FBase);
  if FBase <> '' then
  begin
    if (FWine = '') and (FBase = WineGiochi) then
      Aggiungi(tpWine, Tr('Scarico Proton, il Wine fatto per i giochi (775 MB, solo la prima volta)'))
    else if FWine = '' then Aggiungi(tpWine, Tr('Scarico Wine, che fa funzionare i programmi Windows ') +
      {$IFDEF DARWIN}Tr('(185 MB, solo la prima volta)'){$ELSE}Tr('(240 MB, solo la prima volta)'){$ENDIF});
  end
  else if (FWine = '') or ((FA.Bit = 32) and (dir = '') and (LibrerieWine(64) <> '')) then
    Aggiungi(tpWine, Tr('Installo Wine (serve la tua password)'));
  if LeggiIni(Comune + '/ambiente.ini', 'ambiente', 'pronto') = '1' then
    Aggiungi(tpAmbiente, Tr('Uso l''ambiente Windows già pronto'))
  else
    Aggiungi(tpAmbiente, Tr('Preparo l''ambiente Windows, solo la prima volta'));
  Informazione := '';
  FCopia := cpNo;
  if FA.Genere = gPortatile then
  begin
    {$IFNDEF DARWIN}
    FRete := ReteDi(FA.FilePath);
    if (FRete.Server <> '') and not SoloDaCopiare(FA.FilePath) then
    begin
      Informazione := Tr('Il programma sta sul server «') + FRete.Server +
        Tr('»: resta lì, così potete usarlo in più persone.');
      Aggiungi(tpRete, IfThen(FRete.Pronta, Tr('Uso la cartella di rete «') + FRete.Share + Tr('»'),
        Tr('Collego la cartella di rete «') + FRete.Share + Tr('» (serve la tua password)')));
    end
    else
    {$ENDIF}
    FCopia := QuantaCartella;
    if Informazione <> '' then
    else if FCopia = cpNo then
      Informazione := Tr('La cartella del programma è molto grande: resta dov''è, quindi poi non spostarla.')
    else
      Aggiungi(tpCopia, Tr('Ne metto una copia al sicuro: l''originale non si tocca'));
  end;
  { I setup si portano dietro i propri componenti: si guarda dopo, sul
    programma installato. }
  if FA.Genere = gPortatile then
  begin
    for d in FA.Librerie do
    begin
      preso := False;
      for i := 0 to 3 do
        for k := 1 to WordCount(Comp[i].Dll, [' ']) do
          if StartsText(ExtractWord(k, Comp[i].Dll, [' ']), d) then
          begin
            serve[i] := True;
            preso := True;
          end;
      if preso or (dir = '') or StartsText('api-ms-', d) or StartsText('ext-ms-', d) then Continue;
      if FileExists(dir + d) then Continue;
      k := RicettaPer(d, FA.Bit);
      if k >= 0 then ric[k] := True
      else
        Avvisi.Add(Tr('Manca ') + d + Tr(': di solito sta nella stessa cartella del programma.'));
    end;
    { I programmi in Visual Basic nominano i loro controlli dentro il file. }
    if (FA.Librerie.IndexOf('msvbvm60.dll') >= 0) or (FA.Librerie.IndexOf('vb40032.dll') >= 0) then
    begin
      testo := LowerCase(LeggiTutto(FA.FilePath));
      for i := 0 to High(Ricette) do
        for k := 1 to WordCount(Ricette[i].Dll, [' ']) do
        begin
          d := ExtractWord(k, Ricette[i].Dll, [' ']);
          if EndsStr('.ocx', d) and (Pos(d, testo) > 0) then ric[i] := True;
        end;
    end;
  end;
  serve[cMono] := FA.DotNetFramework and not MonoDiSistema(FBase);
  serve[cNet] := FA.DotNetModerno <> '';
  for i := 0 to 5 do
    if serve[i] and not CompPronto(i) then
      if i = cNet then Aggiungi(tpComponente, Tr('Aggiungo Microsoft .NET ') + FA.DotNetModerno, i)
      else Aggiungi(tpComponente, Tr('Aggiungo ') + Tr(Comp[i].Nome), i);
  for i := 0 to High(Ricette) do
    if ric[i] then Aggiungi(tpRicetta, Tr('Aggiungo ') + Tr(Ricette[i].Nome), i);
  if FA.Access then Aggiungi(tpAccess, Tr('Aggiungo il supporto per i suoi archivi Access'));
  if FA.DotNetVero then Aggiungi(tpNetVero, Tr('Aggiungo il .NET di Microsoft: può volerci qualche minuto'));
  if FA.Genere in [gInstaller, gMsi] then
    Aggiungi(tpInstalla, Tr('Avvio l''installazione: segui le sue finestre'));
  Aggiungi(tpProva, Tr('Apro il programma e controllo che parta'));
  Aggiungi(tpMenu, {$IFDEF DARWIN}Tr('Lo metto nell''elenco dei tuoi programmi'){$ELSE}Tr('Lo metto nel menu delle applicazioni'){$ENDIF});
end;

function TMotore.Esegui(const AProg: string; const AArgs: array of string;
  APassoNota: Integer; const AFile: string; ATimeout: Integer): Integer;
var p: TProcess; i: Integer; s: string; sr: TSearchRec; inizio: QWord;
begin
  p := TProcess.Create(nil);
  try
    { sh serve solo a mandare l'uscita nel registro: gli argomenti passano
      cosi' come sono, senza essere interpretati. }
    p.Executable := '/bin/sh';
    for s in AArgs do p.Parameters.Add(s);
    s := AProg;
    AdattaComando(s, p.Parameters);
    p.Parameters.Insert(0, s);
    p.Parameters.Insert(0, 'sh');
    p.Parameters.Insert(0, 'exec "$@" >>' + Quota(FLog) + ' 2>&1 </dev/null');
    p.Parameters.Insert(0, '-c');
    for i := 1 to GetEnvironmentVariableCount do
    begin
      s := GetEnvironmentString(i);
      { Creando l'ambiente Wine mostrerebbe una sua finestra: senza schermo no. }
      if (FArgs = #1) and (StartsStr('DISPLAY=', s) or StartsStr('WAYLAND_DISPLAY=', s)) then Continue;
      { Winetricks e gli altri devono trovare il Wine di questo ambiente. }
      if StartsStr('PATH=', s) and (Pos('/', FWine) > 0) then
        s := 'PATH=' + ExtractFilePath(FWine) + ':' + Copy(s, 6, MaxInt);
      {$IFDEF DARWIN}
      if StartsStr('PATH=', s) then
        s := s + ':' + ExtractFilePath(ParamStr(0)) + ':/usr/local/bin:/opt/local/bin:/opt/homebrew/bin';
      {$ENDIF}
      if not (StartsStr('WINE', s)) then p.Environment.Add(s);
    end;
    p.Environment.Add('WINEPREFIX=' + FPrefix);
    if FArgs <> #1 then p.Environment.Add('TRAVASO_ID=' + IdProg);
    p.Environment.Add('WINEARCH=win64');
    p.Environment.Add('WINEDEBUG=fixme-all');
    { Per winetricks: usa la nostra cartella e non contatta nessuno oltre ai
      siti da cui scarica. }
    p.Environment.Add('W_CACHE=' + Cache + 'ricette');
    p.Environment.Add('WINETRICKS_LATEST_VERSION_CHECK=disabled');
    { Winetricks guarda che tipo di file e' wineserver: al suo posto c'e' il
      nostro script (ProteggiFileInRete), quindi gli si indica quello vero. }
    s := ExtractFilePath(FWine) + '../rete/wineserver';
    if (Pos('/', FWine) > 0) and FileExists(s) then p.Environment.Add('WINESERVER_BIN=' + s);
    p.Environment.Add('WINETRICKS_STATS_REPORT=0');
    { Niente voci di menu fatte da Wine: le fa Travaso. }
    s := 'winemenubuilder.exe=d';
    if FArgs = #1 then s := s + ';mscoree,mshtml=';
    p.Environment.Add('WINEDLLOVERRIDES=' + s);
    p.Execute;
    inizio := GetTickCount64;
    while p.Running do
    begin
      Sleep(150);
      if (AFile <> '') and (FindFirst(AFile, faAnyFile, sr) = 0) then
      begin
        if FTotale > 0 then
          Nota(APassoNota, Format(Tr('scarico... %.0f MB di %.0f'), [(FPresi + sr.Size) / 1e6, FTotale / 1e6]))
        else
          Nota(APassoNota, Format(Tr('scarico... %.0f MB'), [sr.Size / 1048576]));
        FindClose(sr);
      end;
      if Annullato then
      begin
        p.Terminate(1);
        raise EStop.Create(Tr('Interrotto.'));
      end;
      if (ATimeout > 0) and (GetTickCount64 - inizio >= QWord(ATimeout) * 1000) then
      begin
        p.Terminate(124);
        Break;
      end;
    end;
    Result := p.ExitStatus;
    if Result > 255 then Result := Result shr 8;
  finally
    p.Free;
  end;
end;

function TMotore.Wine(const AArgs: array of string): Integer;
begin
  Result := Esegui(FWine, AArgs);
end;

function TMotore.FileIni(const S, K, D: string): string;
var i: TIniFile;
begin
  i := TIniFile.Create(FDir + '/travaso.ini');
  try Result := i.ReadString(S, K, D); finally i.Free; end;
end;

procedure TMotore.ScriviIni(const S, K, V: string);
var i: TIniFile;
begin
  i := TIniFile.Create(FDir + '/travaso.ini');
  try i.WriteString(S, K, V); finally i.Free; end;
end;

function TMotore.IdProg: string;
begin
  Result := ExtractFileName(FDir);
end;

{ I componenti stanno nell'ambiente, quindi valgono per tutti i programmi. }
function TMotore.CompPronto(C: Integer): Boolean;
begin
  Result := LeggiIni(FPrefix + '/ambiente.ini', 'componenti',
    Comp[C].Id + IfThen(C = cNet, FA.DotNetModerno + IfThen(FA.DotNetDesktop, 'd', '')) +
    IfThen(C <> cMono, '-' + IntToStr(FA.Bit))) = '1';
end;

{ Lo stesso file ritrova la sua scheda; un altro con lo stesso nome no. }
procedure TMotore.ScegliScheda;
var s, base: string; c: Char; n: Integer; p: TProgramma;
begin
  s := '';
  for c in LowerCase(FA.Nome) do
    if c in ['a'..'z', '0'..'9'] then s := s + c
    else if (s <> '') and (s[Length(s)] <> '-') then s := s + '-';
  s := Copy(s, 1, 40);
  while (s <> '') and (s[Length(s)] = '-') do SetLength(s, Length(s) - 1);
  if s = '' then s := 'programma';
  base := CartellaSchede + s;
  FDir := base;
  n := 1;
  { Un AppImage con lo stesso nome e' una versione nuova: prende il suo posto. }
  while DirectoryExists(FDir) and
    not ((FA.Genere = gAppImage) and (FileIni('programma', 'tipo', '') = 'appimage')) and
    ((FA.Genere = gAppImage) or (FileIni('programma', 'origine', FA.FilePath) <> FA.FilePath)) do
  begin
    Inc(n);
    FDir := base + '-' + IntToStr(n);
  end;
  { Lo stesso pacchetto ha una scheda sola, anche se arriva da un altro file. }
  if Linux.Modo in [mPacchetto, mFile] then
    for p in Programmi do
      if (p.Pacchetto <> '') and (p.Pacchetto = Linux.Id) then FDir := p.Dir;
  if not ForceDirectories(FDir) then
    raise EStop.Create(Tr('Non riesco a creare la cartella ') + FDir);
  { Un programma difficile puo' avere un ambiente tutto suo. }
  LeggiRete;
  UsaPrefisso(Comune);
  if (LeggiIni(Privato + '/ambiente.ini', 'ambiente', 'pronto') = '1') and
    (TrovaWine(VersioneDi(Privato)) <> '') then UsaPrefisso(Privato);
  FLog := FDir + '/travaso.log';
  ScriviTutto(FLog, 'Travaso: ' + FA.FilePath + LineEnding);
  ScriviIni('programma', 'origine', FA.FilePath);
  ScriviIni('programma', 'nome', FA.Nome);
  if (FA.Genere <> gAppImage) and (Linux.Modo = mNessuno) then
  begin
    ScriviIni('programma', 'wine', VersioneScritta(FBase));
    { La scheda poteva essere della versione online o di quella per Linux. }
    if FileIni('programma', 'tipo', '') <> '' then ScriviIni('programma', 'tipo', '');
  end;
end;

{ Il Wine di Travaso: tre pacchetti di WineHQ aperti in una cartella, senza
  installarli. Le parti Linux a 32 bit non servono: Wine 11 fa da solo. }
{ Proton sta con gli altri Wine, in una cartella sua. bin/wine e' uno script che
  passa tutto a umu-launcher: cosi' il resto di Travaso lo usa senza saperlo. }
procedure TMotore.PrendiProton(I: Integer);
const
  VeroWine = '#!/bin/sh'#10'# Il Wine dei giochi: GE-Proton dentro umu-launcher.'#10 +
    'b=$(dirname "$(dirname "$(readlink -f "$0")")")'#10 +
    'export PROTONPATH="$b/proton" UMU_FOLDERS_PATH="$b/scatola" UMU_RUNTIME_UPDATE=0 PROTON_VERB=run'#10 +
    ': "${GAMEID:=umu-default}"; export GAMEID'#10 +
    '# Per umu creare l''ambiente vuol dire non eseguire niente, e lo conta come errore.'#10 +
    'if [ "$1" = wineboot ]; then python3 "$b/umu-run" ""; [ -e "$WINEPREFIX/system.reg" ]; exit; fi'#10 +
    'exec python3 "$b/umu-run" "$@"'#10;
  VeroServer = '#!/bin/sh'#10'b=$(dirname "$(dirname "$(readlink -f "$0")")")'#10 +
    's="$b/proton/files/bin/wineserver"'#10 +
    '"$s" --version >/dev/null 2>&1 && exec "$s" "$@"'#10 +
    'exec "$b/scatola/umu/steamrt4/_v2-entry-point" --verb=run -- "$s" "$@"'#10;
var d, p, u, s: string; st: TStatFS;
begin
  d := CartellaWine + WineGiochi;
  ForceDirectories(CartellaWine);
  if (fpStatFS(CartellaWine, @st) = 0) and (Int64(st.bavail) * st.bsize < 4000000000) then
    raise EStop.Create(Tr('Per preparare i giochi servono almeno 4 GB liberi sul disco.'));
  try
    FTotale := GiochiByte;
    u := Cache + 'umu-launcher-1.4.4.tar';
    p := Cache + WineGiochi + '.tar.gz';
    s := Cache + 'steamrt4-' + SteamVersione + '.tar.xz';
    Scarica(UmuUrl, u, 'umu-launcher', I);
    if not FileExists(u) then RenameFile(u + '.parziale', u);
    VerificaImpronta(u, UmuImpronta, 'umu-launcher');
    Scarica(ProtonUrl, p, 'Proton', I);
    if not FileExists(p) then RenameFile(p + '.parziale', p);
    Dice(I, Tr('controllo...'), Tr('Proton è scaricato: controllo che il file sia integro.'));
    VerificaImpronta(p, ProtonImpronta, 'Proton');
    FPresi := FTotale - 175324116;
    Dice(I, Tr('scarico...'), Tr('Scarico l''ultimo pezzo: l''ambiente di Steam in cui girano i giochi.'));
    Scarica(SteamUrl, s, Tr('l''ambiente dei giochi'), I);
    if not FileExists(s) then RenameFile(s + '.parziale', s);
    VerificaImpronta(s, SteamImpronta, Tr('l''ambiente dei giochi'));
    Dice(I, Tr('preparo...'), Tr('Proton è scaricato: lo preparo e lo metto al suo posto.'));
    { Il segno .installed.ok e il collegamento "umu" sono quelli che umu-launcher
      lascia quando scarica da solo l'ambiente di Steam. }
    if Esegui('/bin/sh', ['-c', 'set -e; d=$1; rm -rf --one-file-system -- "$d"; ' +
      'mkdir -p -- "$d/bin" "$d/proton" "$d/scatola/umu"; ' +
      'tar -xf "$2" -C "$d" --strip-components=1 --no-same-owner umu/umu-run; ' +
      'tar -xf "$3" -C "$d/proton" --strip-components=1 --no-same-owner; ' +
      'tar -xf "$4" -C "$d/scatola/umu" --no-same-owner; cd "$d/scatola/umu"; mv SteamLinuxRuntime_4 steamrt4; ' +
      'ln -s _v2-entry-point steamrt4/umu; echo ok > steamrt4/.installed.ok; ' +
      'test -x "$d/proton/proton" && test -f "$d/umu-run"',
      'sh', d + '.parziale', u, p, s]) <> 0 then
      raise EStop.Create(Tr('Non riesco a preparare Proton: forse manca spazio sul disco.'));
    ScriviTutto(d + '.parziale/bin/wine', VeroWine);
    ScriviTutto(d + '.parziale/bin/wineserver', VeroServer);
    fpChmod(d + '.parziale/bin/wine', &755);
    fpChmod(d + '.parziale/bin/wineserver', &755);
    if not RenameFile(d + '.parziale', d) then
      raise EStop.Create(Tr('Non riesco a preparare Proton: forse manca spazio sul disco.'));
    DeleteFile(u); DeleteFile(p); DeleteFile(s);
  finally
    FTotale := 0; FPresi := 0;
  end;
end;

{ Una ricetta di winetricks. Proton ha la sua copia, e vuole quella. }
function TMotore.MettiRicetta(const ACura: string): Integer;
var l: TStringList;
begin
  if VersioneDi(FPrefix) <> WineGiochi then
    Exit(Esegui('sh', [Cache + 'winetricks-' + WTVersione, '-q', ACura]));
  l := TStringList.Create;
  try
    if FileExists(FPrefix + '/winetricks.log') then l.LoadFromFile(FPrefix + '/winetricks.log');
    if l.IndexOf(ACura) >= 0 then Result := 0         // umu direbbe errore
    else Result := Wine(['winetricks', '-q', ACura]);
  finally
    l.Free;
  end;
end;

{ Prima di copiare un ambiente: con dentro dei giochi puo' essere enorme. }
procedure TMotore.Spazio(const ADir: string);
var o: AnsiString; st: TStatFS;
begin
  if VersioneDi(ADir) <> WineGiochi then Exit;
  if RunCommand('du', ['-sk', ADir], o) and (fpStatFS(ADir, @st) = 0) and
    (StrToInt64Def(ExtractWord(1, o, [#9, ' ']), 0) * 1024 + 2000000000 > Int64(st.bavail) * st.bsize) then
    raise EStop.Create(Tr('Manca spazio sul disco.'));
end;

procedure TMotore.PrendiWine(const AVer: string; I: Integer);
var w: TWineNostro; z: TPezzoWine; d, f: string; st: TStatFS; arg: array of string; k: Integer;
begin
  if TrovaWine(AVer) <> '' then begin CorreggiWine(AVer); Exit; end;
  if AVer = WineGiochi then begin PrendiProton(I); Exit; end;
  d := CartellaWine + AVer;
  ForceDirectories(CartellaWine);
  if (fpStatFS(CartellaWine, @st) = 0) and (Int64(st.bavail) * st.bsize < 4000000000) then
    raise EStop.Create(Tr('Per preparare i programmi Windows servono almeno 4 GB liberi sul disco.'));
  arg := nil;
  for w in WineNostri do
    if w.Ver = AVer then
    try
      for z in w.Pezzi do FTotale := FTotale + z.Byte;
      for z in w.Pezzi do
      begin
        f := Cache + z.Nome;
        Scarica(WineBase + {$IFDEF DARWIN}w.Ramo + '/' +{$ENDIF} z.Nome, f, 'Wine', I);
        if not FileExists(f) then RenameFile(f + '.parziale', f);
        VerificaImpronta(f, z.Impronta, 'Wine');
        FPresi := FPresi + z.Byte;
        SetLength(arg, Length(arg) + 1);
        arg[High(arg)] := f;
      end;
      Dice(I, Tr('preparo...'), Tr('Wine è scaricato: lo preparo e lo metto al suo posto.'));
      { Sola lettura: gli ambienti hanno collegamenti a questi file, e un setup
        che ci scrivesse sopra li rovinerebbe a tutti. }
      {$IFDEF DARWIN}
      if Esegui('/bin/sh', ['-c', 'set -e; d=$1; rm -rf -x -- "$d"; mkdir -p -- "$d"; ' +
        'tar -xf "$2" -C "$d" --strip-components=4 --exclude="*/include" --exclude="*/share/man" "*/Contents/Resources/wine"; ' +
        'find "$d" -type f -exec chmod a-w {} +; "$d/bin/wine" --version',
        'sh', d + '.parziale', arg[0]]) <> 0 then
      {$ELSE}
      if Esegui('/bin/sh', ['-c', 'set -e; d=$1; r=$2; shift 2; rm -rf --one-file-system -- "$d"; mkdir -p -- "$d"; ' +
        'for f do dpkg-deb --fsys-tarfile "$f" | tar -x -C "$d" --strip-components=3 --no-same-owner --wildcards ' +
        '--exclude="*.a" --exclude="*/i386-unix" --exclude="*/include" --exclude="*/share/man" ' +
        '--exclude="*/share/doc" --exclude="*/share/applications" "./opt/wine-$r"; done; ' +
        'find "$d" -type f -exec chmod a-w {} +; "$d/bin/wine" --version',
        'sh', d + '.parziale', w.Ramo, arg[0], arg[1], arg[2]]) <> 0 then
      {$ENDIF}
        raise EStop.Create(Tr('Non riesco a preparare Wine: forse manca spazio sul disco.'));
      if not RenameFile(d + '.parziale', d) then
        raise EStop.Create(Tr('Non riesco a preparare Wine.'));
      CorreggiWine(AVer);
      for k := 0 to High(arg) do DeleteFile(arg[k]);
    finally
      FTotale := 0; FPresi := 0;
    end;
end;

{ Errori di Wine 11 che fermano i gestionali. Ogni pezzo
  sbagliato e' cercato per intero: se in un'altra versione non c'e', o c'e' due
  volte, quel file resta com'e'. Le due file di cifre sono lunghe uguali. }
procedure TMotore.CorreggiWine(const AVer: string);
type
  TCorrezione = record
    Dll: string;
    Bit: Integer;             // 0 = il servizio di Wine, non una libreria
    Prima, Dopo: string;
  end;
const
  Correzioni: array[0..9] of TCorrezione = (
    { Un programma puo' appendere dati a una finestra con un identificativo suo
      (AddAtom + SetProp). Windows lo accetta, Wine solo se per caso esiste anche
      tra quelli di tutti: i disegni si vedono ma non si possono cliccare. Ora lo
      accetta (gli ultimi tre pezzi) e lo segna, cosi' alla chiusura non ne toglie
      uno di un altro programma (i primi tre). Valgono solo tutti insieme. }
    (Dll: 'wineserver'; Bit: 0;
      Prima: '4801F86683380074128B70044C89EFE8759CF9FF';
      Dopo:  '4801F8F600039074128B70044C89EFE8759CF9FF'),
    (Dll: 'wineserver'; Bit: 0;
      Prima: '443B741A04745A4883C3104839CB75E931C0';
      Dopo:  '443B741A0474534883C3104839CB75E931C0'),
    (Dll: 'wineserver'; Bit: 0;
      Prima: '4883C4105B415C415D415E5DC30F1F80000000004889C74489F6E88D56F9FF';
      Dopo:  '4883C4105B415C415D415E5DC3F6041A03740C904889C74489F6E88D56F9FF'),
    (Dll: 'wineserver'; Bit: 0;
      Prima: '4989C085C90F8EBE000000498B865001000031D249C7C7FFFFFFFFEB1D';
      Dopo:  '4989C085C90F8EB1000000498B865001000031D249C7C7FFFFFFFFEB1D'),
    (Dll: 'wineserver'; Bit: 0;
      Prima: '4489EE4C89C74C8945C8E868C2F9FF85C07435498BBE50010000';
      Dopo:  '4489EE4C89C74C8945C8E86300000085C07435498BBE50010000'),
    (Dll: 'wineserver'; Bit: 0;
      Prima: '6644892048C1E2044903965001000048895A084883C4185B415C415D415E415F5DC34489EE4889C7488945C8' +
             'E8EFC1F9FF85C074BC498BBE500100004C8B45C8';
      Dopo:  '0F1F400048C1E2044903965001000048895A08EBDC4983CFFFEB8E89F02D00C00000720D3B4748730D48837C' +
             'C750007405E9EAC1F9FF41B40489F0C390909090'),
    { Chiedendo quanto spazio serve per un testo cifrato con RC4 risponde zero
      invece della lunghezza: si tolgono i due byte che scrivono lo zero. }
    (Dll: 'rsaenh.dll'; Bit: 32;
      Prima: '8B45208B4D248908E9';
      Dopo:  '8B45208B4D249090E9'),
    (Dll: 'rsaenh.dll'; Bit: 64;
      Prima: '488B8424E00000008BB424E80000008930E9';
      Dopo:  '488B8424E00000008BB424E80000009090E9'),
    { Un programma a 32 bit che chiede memoria oltre i 2 GB la riceve, ma poi non
      puo' usarla: Jet dice "risorse di sistema insufficienti". Ora riceve un no,
      come in Windows. Prende il posto di un avviso che nessuno usa. }
    (Dll: 'wow64.dll'; Bit: 64;
      Prima: '488B05A07901004885C0741DC744242800000000488B5424484189E94189F0C744242000000000FFD0';
      Dopo:  '48390DE8FA00007320BB0D0000C0E98F00000090909090909090909090909090909090909090909090'),
    { Una data vuota da scrivere (Format di Visual Basic) causa un errore, o diventa
      30/12/1899: gli elenchi restano bianchi. Ora resta vuota. }
    (Dll: 'oleaut32.dll'; Bit: 32;
      Prima: 'B81F000000E988F8FFFF8DB6000000000FB7066625FF0F6683F8080F8590F5FFFF' +
             'C785C4FCFFFF000000008D85C4FCFFFF894424048B4608890424';
      Dopo:  'B81F000000E988F8FFFFE9A2F5FFFF000FB7066625FF0F6683F8080F8590F5FFFF' +
             '8B460885C074E26683380074DC8904248D85C4FCFFFF89442404'));

  function Byte_(const S: string): RawByteString;
  var i: Integer;
  begin
    Result := '';
    SetLength(Result, Length(S) div 2);
    for i := 1 to Length(Result) do
      Result[i] := AnsiChar(StrToInt('$' + Copy(S, 2 * i - 1, 2)));
  end;

var f, t, prima, dopo: RawByteString; i, k, p, fatti: Integer;
begin
  if AVer = WineGiochi then Exit;
  i := 0;
  while i <= High(Correzioni) do
  begin
    { I pezzi dello stesso file si scrivono in una volta sola. }
    k := i;
    while (k < High(Correzioni)) and (Correzioni[k + 1].Dll = Correzioni[i].Dll) and
      (Correzioni[k + 1].Bit = Correzioni[i].Bit) do Inc(k);
    if Correzioni[i].Bit = 0 then
    begin
      f := ExtractFilePath(TrovaWine(AVer)) + Correzioni[i].Dll;
      { Vedi ProteggiFileInRete: quello vero puo' stare di fianco. }
      if FileExists(CartellaWine + AVer + '/rete/' + Correzioni[i].Dll) then
        f := CartellaWine + AVer + '/rete/' + Correzioni[i].Dll;
    end
    else f := LibrerieWine(Correzioni[i].Bit, AVer) + Correzioni[i].Dll;
    if StartsStr(CartellaWine, f) then
    begin
      t := LeggiTutto(f);
      fatti := 0;
      for p := i to k do
      begin
        prima := Byte_(Correzioni[p].Prima);
        dopo := Byte_(Correzioni[p].Dopo);
        if (Length(prima) = Length(dopo)) and (Pos(prima, t) > 0) and
          (PosEx(prima, t, Pos(prima, t) + 1) = 0) then
        begin
          Move(dopo[1], t[Pos(prima, t)], Length(dopo));
          Inc(fatti);
        end;
      end;
      if fatti = k - i + 1 then
      begin
        ScriviTutto(f + '.nuovo', t);
        if Correzioni[i].Bit = 0 then fpChmod(f + '.nuovo', &555) else fpChmod(f + '.nuovo', &444);
        fpRename(f + '.nuovo', f);
      end;
    end;
    i := k + 1;
  end;
  {$IFNDEF DARWIN}
  ProteggiFileInRete(AVer);
  {$ENDIF}
end;

{$IFNDEF DARWIN}
{ Tra computer diversi Wine non fa rispettare i divieti di Windows sui file aperti:
  con un archivio Access sul server si perdevano modifiche. Il servizio di Wine parte
  con un pezzo in piu' (rete/condivisi.c) che li fa rispettare. Il numero e' quello
  della richiesta "apri file" in quella versione: per le altre non si tocca niente. }
procedure ProteggiFileInRete(const AVer: string);
const Script = '#!/bin/sh'#10 +
  '# Messo da Travaso: protegge i file aperti da piu'' computer (rete/condivisi.so).'#10 +
  'd=${0%/*}/../rete'#10 +
  'TRAVASO_APRI=44 LD_PRELOAD=condivisi.so \'#10 +
  'LD_LIBRARY_PATH="$d${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" exec "$d/wineserver" "$@"'#10;
var d, f, so, t: RawByteString; r: TResourceStream;
begin
  if AVer <> '11.0' then Exit;
  d := CartellaWine + AVer + '/';
  f := d + 'bin/wineserver';
  if not FileExists(f) then Exit;
  ForceDirectories(d + 'rete');
  so := '';
  r := TResourceStream.Create(HInstance, 'CONDIVISI_SO', RT_RCDATA);
  try
    SetLength(so, r.Size);
    r.ReadBuffer(so[1], r.Size);
  finally
    r.Free;
  end;
  t := '';
  if FileExists(d + 'rete/condivisi.so') then t := LeggiTutto(d + 'rete/condivisi.so');
  if t <> so then
  begin
    ScriviTutto(d + 'rete/condivisi.so.nuovo', so);
    fpChmod(d + 'rete/condivisi.so.nuovo', &444);
    if fpRename(d + 'rete/condivisi.so.nuovo', d + 'rete/condivisi.so') <> 0 then Exit;
  end;
  { Quello vero passa di fianco; al suo posto, in un colpo solo, chi lo avvia. }
  t := LeggiTutto(f);
  if Copy(t, 1, 4) = #127'ELF' then
  begin
    DeleteFile(d + 'rete/wineserver');
    if fpLink(f, d + 'rete/wineserver') <> 0 then Exit;
  end;
  if (t <> Script) and FileExists(d + 'rete/wineserver') then
  begin
    ScriviTutto(f + '.nuovo', Script);
    fpChmod(f + '.nuovo', &555);
    fpRename(f + '.nuovo', f);
  end;
end;
{$ENDIF}

procedure TMotore.InstallaWine(I: Integer);
begin
  if FBase <> '' then
  begin
    PrendiWine(FBase, I);
    UsaPrefisso(FPrefix);
    Exit;
  end;
  if (Trova('pkexec') = '') or (Trova('apt-get') = '') then
    raise EStop.Create(Tr('Wine non è installato. ') + {$IFDEF DARWIN}Tr('Scaricalo dal sito di Wine'){$ELSE}Tr('Installalo dal gestore dei programmi'){$ENDIF} + Tr(' e riprova.'));
  if Esegui('pkexec', ['sh', '-c', 'dpkg --add-architecture i386 && apt-get update; ' +
    'DEBIAN_FRONTEND=noninteractive apt-get install -y wine wine64 wine32:i386 cabextract p7zip-full unzip']) <> 0 then
    raise EStop.Create(Tr('Non sono riuscito a installare Wine.'));
  UsaPrefisso(FPrefix);
  if FWine = '' then raise EStop.Create(Tr('Wine risulta ancora assente.'));
end;

{ Wine copia nell'ambiente tutte le sue librerie, oltre 1 GB per programma.
  Quelle identiche diventano collegamenti alle originali. }
procedure TMotore.Alleggerisci(const ADir: string; ABit: Integer);
const
  { Queste restano copie vere: i setup di Microsoft le sovrascrivono e su un
    collegamento fallirebbero. }
  Vere: array[0..18] of string = ('vcruntime', 'msvc', 'mfc', 'vcomp', 'vcamp',
    'vccorlib', 'concrt', 'atl', 'ucrt', 'd3dx', 'd3dcompiler', 'xinput', 'xaudio',
    'x3daudio', 'xactengine', 'xapofx', 'gdiplus', 'msxml', 'mscoree');

  function Vera(const N: string): Boolean;
  var v: string;
  begin
    Result := False;
    for v in Vere do if StartsText(v, N) then Exit(True);
  end;

var orig: string; sr: TSearchRec; l: TStringList; f: string;
begin
  { Su macOS le librerie stanno in un'app che si aggiorna: i collegamenti si
    romperebbero. }
  {$IFDEF DARWIN} Exit; {$ENDIF}
  if VersioneDi(FPrefix) = WineGiochi then Exit;      // ci pensa Proton
  orig := LibrerieWine(ABit, VersioneDi(FPrefix));
  if (orig = '') or not DirectoryExists(ADir) then Exit;
  l := TStringList.Create;
  try
    if FindFirst(ADir + '*', faAnyFile or faSymLink, sr) = 0 then
    repeat
      if (sr.Attr and (faDirectory or faSymLink) = 0) and (sr.Size > 65536)
        and not Vera(sr.Name) then l.Add(sr.Name);
    until FindNext(sr) <> 0;
    FindClose(sr);
    for f in l do
      if FileExists(orig + f) and (LeggiTutto(orig + f) = LeggiTutto(ADir + f)) then
      begin
        if fpSymlink(PChar(orig + f), PChar(ADir + f + '.travaso')) <> 0 then Continue;
        if fpRename(ADir + f + '.travaso', ADir + f) <> 0 then
          fpUnlink(ADir + f + '.travaso');
      end;
  finally
    l.Free;
  end;
end;

{ I file del nostro Wine sono in sola lettura, e lui li copia cosi' come sono:
  nell'ambiente i setup devono poterli sostituire. }
procedure TMotore.Scrivibili;
begin
  Esegui('find', [FPrefix + '/drive_c/windows', '-type', 'f', '!', '-perm', '-u+w',
    '-exec', 'chmod', 'u+w', '{}', '+']);
end;

procedure TMotore.CreaAmbiente;
var sr: TSearchRec; u, reg: string; n: Integer; o: AnsiString;
begin
  if VersioneDi(FPrefix) <> '' then CorreggiWine(VersioneDi(FPrefix));
  if LeggiIni(FPrefix + '/ambiente.ini', 'ambiente', 'pronto') <> '1' then
  begin
    ForceDirectories(FPrefix);
    ScriviIniIn(FPrefix + '/ambiente.ini', 'ambiente', 'wine', VersioneScritta(FBase));
    FArgs := #1;   // niente richieste di .NET o browser durante la creazione
    n := Wine(['wineboot', '-i']);
    { Finche' non si chiude, i programmi userebbero quel "senza schermo". }
    Esegui('wineserver', ['-w']);
    FArgs := '';
    if (n <> 0) or not FileExists(FPrefix + '/system.reg') and
      not DirectoryExists(FPrefix + '/drive_c/windows') then
      raise EStop.Create(Tr('Wine non è riuscito a creare il suo spazio.'));
    Scrivibili;
    Alleggerisci(FPrefix + '/drive_c/windows/system32/', 64);
    Alleggerisci(FPrefix + '/drive_c/windows/syswow64/', 32);
    { Il Desktop deve essere finto, altrimenti i setup sporcano quello vero. }
    u := FPrefix + '/drive_c/users/';
    if FindFirst(u + '*', faAnyFile, sr) = 0 then
    repeat
      if (sr.Name <> '.') and (sr.Name <> '..')
        and (fpReadLink(u + sr.Name + '/Desktop') <> '') then
      begin
        fpUnlink(u + sr.Name + '/Desktop');
        CreateDir(u + sr.Name + '/Desktop');
      end;
    until FindNext(sr) <> 0;
    FindClose(sr);
    { Senza i font di Windows le scritte escono spaziate male. }
    if RunCommand('/bin/sh', ['-c', 'fc-list | grep -c "Liberation Sans"'], o) and
      (StrToIntDef(Trim(o), 0) > 0) then
    begin
      reg := FPrefix + '/font.reg';
      ScriviTutto(reg, 'REGEDIT4'#13#10#13#10 +
        '[HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\FontSubstitutes]'#13#10 +
        '"Tahoma"="Liberation Sans"'#13#10'"MS Shell Dlg"="Liberation Sans"'#13#10 +
        '"MS Shell Dlg 2"="Liberation Sans"'#13#10#13#10 +
        '[HKEY_CURRENT_USER\Control Panel\Desktop]'#13#10 +
        '"FontSmoothing"="2"'#13#10'"FontSmoothingType"=dword:00000002'#13#10);
      Wine(['regedit', '/S', 'Z:' + StringReplace(reg, '/', '\', [rfReplaceAll])]);
      DeleteFile(reg);
    end;
    ScriviIniIn(FPrefix + '/ambiente.ini', 'ambiente', 'pronto', '1');
  end;
end;

{ Scarica in AFile.parziale: chi chiama controlla e poi rinomina. }
procedure TMotore.Scarica(const AUrl, AFile, ANome: string; I: Integer);
var t: string; n: Integer;
begin
  if FileExists(AFile) then Exit;
  ForceDirectories(Cache);
  t := AFile + '.parziale';
  if Trova('curl') <> '' then
    n := Esegui('curl', ['-fL', '-sS', '--proto', '=https', '--retry', '3', '-C', '-', '-o', t, AUrl], I, t)
  else if Trova('wget') <> '' then
    n := Esegui('wget', ['-nv', '-c', '-O', t, AUrl], I, t)
  else
    raise EStop.Create(Tr('Per scaricare i componenti serve curl oppure wget.'));
  if n <> 0 then
  begin
    { Se e' caduta la rete, il pezzo gia' scaricato resta per la prossima volta. }
    if not (n in [4, 6, 7, 18, 28, 35, 52, 55, 56, 92]) then DeleteFile(t);
    raise EStop.Create(Tr('Non riesco a scaricare ') + ANome + Tr('. Controlla la connessione.'));
  end;
end;

procedure TMotore.Strumento(const ANome: string);
var pacco: string;
begin
  if (ANome = '') or (Trova(ANome) <> '') then Exit;
  pacco := ANome;
  if ANome = '7z' then pacco := 'p7zip-full';
  if (Trova('pkexec') <> '') and (Trova('apt-get') <> '') then
    Esegui('pkexec', ['sh', '-c', 'DEBIAN_FRONTEND=noninteractive apt-get install -y ' + pacco]);
  if Trova(ANome) = '' then
    raise EStop.Create(Tr('Serve il programma «') + pacco + Tr('». Installalo dal gestore dei programmi e riprova.'));
end;

procedure TMotore.VerificaImpronta(const AFile, AImpronta, ANome: string);
var o: AnsiString;
begin
  if RunCommand('/bin/sh', ['-c', 'sha256sum < ' + Quota(AFile)], o) and
    (Copy(o, 1, 64) = AImpronta) then Exit;
  DeleteFile(AFile);
  raise EStop.Create(Tr('Il file scaricato per ') + ANome + Tr(' è rovinato: riprova.'));
end;

procedure TMotore.PrendiRicette(I: Integer);
var wt: string;
begin
  wt := Cache + 'winetricks-' + WTVersione;
  if FileExists(wt) then Exit;
  Scarica(WTUrl, wt, Tr('le ricette'), I);
  VerificaImpronta(wt + '.parziale', WTImpronta, Tr('le ricette'));
  RenameFile(wt + '.parziale', wt);
end;

{ Applica una ricetta di winetricks. L'ambiente e' di tutti: i file che Wine ha
  gia' tornano com'erano, e le preferenze valgono solo per questo programma. }
procedure TMotore.UsaRicetta(R, I: Integer);
var wt, k, dll: string; n: Integer; prima: TStringList;

  function Firma(const F: string): string;
  var st: stat;
  begin
    if fpLStat(F, st) <> 0 then Exit('');
    Result := IntToStr(st.st_ino) + '/' + IntToStr(st.st_size) + '/' + IntToStr(st.st_mtime);
  end;

  { ANota = True: prende nota. False: rimette a posto cio' che e' cambiato. }
  procedure DiWine(ABit: Integer; const ADir: string; ANota: Boolean);
  var orig, f: string; sr: TSearchRec;
  begin
    orig := LibrerieWine(ABit, VersioneDi(FPrefix));
    if orig = '' then Exit;
    if FindFirst(orig + '*', faAnyFile, sr) = 0 then
    repeat
      if (sr.Attr and faDirectory) <> 0 then Continue;
      f := ADir + sr.Name;
      if ANota then prima.Values[f] := Firma(f)
      else if (prima.Values[f] <> '') and (prima.Values[f] <> Firma(f)) then
      begin
        fpUnlink(f);
        Esegui('cp', ['--no-preserve=mode', '--', orig + sr.Name, f]);
      end;
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;

begin
  if LeggiIni(FPrefix + '/ambiente.ini', 'ricette', Ricette[R].Id) <> '1' then
  begin
    Dice(I, '', Tr('Aggiungo ') + Tr(Ricette[R].Nome) +
      Tr(': è un pezzo di Windows usato da molti programmi.'));
    Strumento(Ricette[R].Strumento);
    PrendiRicette(I);
    wt := Cache + 'winetricks-' + WTVersione;
    Nota(I, Tr('scarico e installo...'));
    prima := TStringList.Create;
    try
      k := FPrefix + '/drive_c/windows/';
      DiWine(64, k + 'system32/', True);
      DiWine(32, k + 'syswow64/', True);
      n := MettiRicetta(Ricette[R].Id);
      DiWine(64, k + 'system32/', False);
      DiWine(32, k + 'syswow64/', False);
    finally
      prima.Free;
    end;
    for dll in SplitString(Ricette[R].Forzate, ' ') do
      if dll <> '' then
        Wine(['reg', 'delete', 'HKCU\Software\Wine\DllOverrides', '/v', '*' + dll, '/f']);
    if n <> 0 then
      raise EStop.Create(Tr('Non sono riuscito ad aggiungere ') + Tr(Ricette[R].Nome) +
        Tr('. Controlla la connessione e riprova.'));
    ScriviIniIn(FPrefix + '/ambiente.ini', 'ricette', Ricette[R].Id, '1');
  end;
  for dll in SplitString(Ricette[R].Forzate, ' ') do
    if dll <> '' then Rimedio('\DllOverrides', '*' + dll, 'native,builtin');
end;

procedure TMotore.InstallaComponente(C, I: Integer);
var url, f, nome, appwiz, ver, t: string; n: Integer; o: AnsiString;
begin
  if CompPronto(C) then Exit;
  Dice(I, '', Tr('Aggiungo ') + Tr(Comp[C].Nome) +
    Tr(': è un pezzo di Windows usato da molti programmi.'));
  if C = cMono then
  begin
    { Wine dice da solo quale versione vuole e ne conosce l'impronta. }
    appwiz := LeggiTutto(LibrerieWine(64, VersioneDi(FPrefix)) + 'appwiz.cpl');
    appwiz := StringReplace(appwiz, #0, '', [rfReplaceAll]);
    n := Pos('wine-mono-', appwiz);
    if n = 0 then raise EStop.Create(Tr('Non so quale supporto .NET vuole questa versione di Wine.'));
    nome := Copy(appwiz, n, Pos('.msi', Copy(appwiz, n, 60)) + 3);
    ver := ExtractWord(3, nome, ['-']);
    url := 'https://dl.winehq.org/wine/wine-mono/' + ver + '/' + nome;
  end
  else if C = cNet then
  begin
    if FA.DotNetDesktop then nome := 'windowsdesktop-runtime' else nome := 'dotnet-runtime';
    nome := nome + '-win-' + IfThen(FA.Bit = 32, 'x86', 'x64') + '.exe';
    url := 'https://aka.ms/dotnet/' + FA.DotNetModerno + '/' + nome;
    nome := FA.DotNetModerno + '-' + nome;
  end
  else
  begin
    if FA.Bit = 32 then url := Comp[C].Url32 else url := Comp[C].Url64;
    nome := Comp[C].Id + '-' + IntToStr(FA.Bit) + '.exe';
  end;
  f := Cache + nome;
  t := f + '.parziale';
  Scarica(url, f, Tr(Comp[C].Nome), I);
  if C = cMono then
  begin
    if FileExists(f) then t := f;
    if not RunCommand('sha256sum', [t], o) or (Pos(Copy(o, 1, 64), appwiz) = 0) then
    begin
      DeleteFile(t);
      raise EStop.Create(Tr('Il supporto .NET scaricato è rovinato: riprova.'));
    end;
  end;
  if not FileExists(f) then
  begin
    if (C <> cMono) and (Copy(LeggiTutto(t), 1, 2) <> 'MZ') then
    begin
      DeleteFile(t);
      raise EStop.Create(Tr('Il file scaricato per ') + Tr(Comp[C].Nome) + Tr(' non è valido: riprova.'));
    end;
    RenameFile(t, f);
  end;
  Nota(I, Tr('installo...'));
  if C = cMono then n := Wine(['msiexec', '/i', f, '/qn'])
  else if C = 3 then n := Wine([f, '/q', '/norestart'])
  else n := Wine([f, '/install', '/quiet', '/norestart']);
  { 194, 105 = "riavvia per finire"; 102 = "ce n'e' gia' uno piu' nuovo". }
  if not (n in [0, 194, 105, 102]) then
    raise EStop.CreateFmt(Tr('L''installazione di %s non è riuscita (codice %d).'), [Tr(Comp[C].Nome), n]);
  ScriviIniIn(FPrefix + '/ambiente.ini', 'componenti',
    Comp[C].Id + IfThen(C = cNet, FA.DotNetModerno + IfThen(FA.DotNetDesktop, 'd', '')) +
    IfThen(C <> cMono, '-' + IntToStr(FA.Bit)), '1');
end;

{ C:\Cartella\file -> percorso Linux, senza badare a maiuscole. }
function TMotore.Unix(const W: string): string;
var i: Integer; parte: string; sr: TSearchRec; ok: Boolean;
begin
  if not StartsText('C:\', W) then
  begin
    if StartsText('Z:\', W) then
      Exit(StringReplace(Copy(W, 3, MaxInt), '\', '/', [rfReplaceAll]));
    Exit('');
  end;
  Result := FPrefix + '/drive_c';
  for i := 2 to WordCount(W, ['\']) do
  begin
    parte := ExtractWord(i, W, ['\']);
    ok := FileExists(Result + '/' + parte) or DirectoryExists(Result + '/' + parte);
    if not ok and (FindFirst(Result + '/*', faAnyFile, sr) = 0) then
    begin
      repeat
        if SameText(sr.Name, parte) then begin parte := sr.Name; ok := True; end;
      until ok or (FindNext(sr) <> 0);
      FindClose(sr);
    end;
    if not ok then Exit('');
    Result := Result + '/' + parte;
  end;
end;

{ Legge destinazione e argomenti di un collegamento .lnk. }
procedure LeggiLnk(const F: string; out ADest, AArgs: string);
var s: RawByteString; p, q, hdr: Integer; fl: Cardinal; w: UnicodeString;

  function W16(I: Integer): Integer;
  begin
    if I + 2 > Length(s) then Exit(0);
    Result := Ord(s[I + 1]) or (Ord(s[I + 2]) shl 8);
  end;

  function W32(I: Integer): Integer;
  begin
    Result := W16(I) or (W16(I + 2) shl 16);
  end;

  function Testo: string;
  var n, k: Integer;
  begin
    n := W16(p);
    Inc(p, 2);
    if fl and $80 <> 0 then
    begin
      w := '';
      for k := 0 to n - 1 do w := w + WideChar(W16(p + k * 2));
      Inc(p, n * 2);
      Result := UTF8Encode(w);
    end
    else begin
      Result := Copy(s, p + 1, n);
      Inc(p, n);
    end;
  end;

begin
  ADest := ''; AArgs := '';
  s := LeggiTutto(F);
  if (Length(s) < 80) or (W32(0) <> $4C) then Exit;
  fl := Cardinal(W32($14));
  p := $4C;
  if fl and 1 <> 0 then p := p + 2 + W16(p);
  if fl and 2 <> 0 then
  begin
    hdr := W32(p + 4);
    if hdr >= $24 then
    begin
      q := p + W32(p + $1C);
      w := '';
      while W16(q) <> 0 do begin w := w + WideChar(W16(q)); Inc(q, 2); end;
      ADest := UTF8Encode(w);
    end
    else if W32(p + 8) and 1 <> 0 then
      ADest := PChar(@s[p + W32(p + $10) + 1]);
    p := p + W32(p);
  end;
  if fl and 4 <> 0 then Testo;     // descrizione
  if fl and 8 <> 0 then Testo;     // percorso relativo
  if fl and $10 <> 0 then Testo;   // cartella di lavoro
  if fl and $20 <> 0 then AArgs := Testo;
end;

function DaScartare(const N: string): Boolean;
const Parole: array[0..11] of string = ('unins', 'disinstall', 'readme', 'leggimi',
  'help', 'guida', 'manual', 'website', 'sito web', 'redist', 'crash', 'updat');
var s: string;
begin
  Result := False;
  for s in Parole do if Pos(s, LowerCase(N)) > 0 then Exit(True);
end;

{ File creati o riscritti da quando e' partito il setup. Si guarda ctime: la data
  normale viene conservata dai pacchetti. }
function TMotore.Nuovo(const F: string): Boolean;
var st: stat;
begin
  Result := (fpStat(F, st) = 0) and (st.st_ctime >= FInizio);
end;

function TMotore.TrovaInstallato: Boolean;
var l: TStringList; f, d, a, u, n: string; best: Int64; sr: TSearchRec;
  voto, migliore: Integer;
begin
  Result := False;
  { Il setup di WinLive installa anche K-Lite, che crea collegamenti propri. }
  if StartsText('WinLive', FA.Nome) then
  begin
    f := FPrefix + '/drive_c/Program Files (x86)/WinLiveFREE/WinliveF.exe';
    if FileExists(f) then
    begin
      FExe := f;
      FArgs := '';
      Exit(True);
    end;
  end;
  l := TStringList.Create;
  try
    { 1: i collegamenti creati dal setup. }
    Cerca(FPrefix + '/drive_c/', '.lnk', l);
    migliore := -1;
    for f in l do
    begin
      if DaScartare(ExtractFileName(f)) or not Nuovo(f) then Continue;
      LeggiLnk(f, d, a);
      u := Unix(d);
      if (u = '') or DaScartare(ExtractFileName(u)) then Continue;
      if not MatchText(ExtractFileExt(u), ['.exe', '.bat', '.cmd']) then Continue;
      voto := 1;
      n := ChangeFileExt(ExtractFileName(f), '');
      if Pos('/Desktop/', f) > 0 then Inc(voto, 2);
      if Pos(LowerCase(n), LowerCase(FA.Nome)) > 0 then Inc(voto, 1);
      if voto > migliore then
      begin
        migliore := voto;
        FExe := u;
        FArgs := a;
        FA.Nome := n;
        Result := True;
      end;
    end;
    if Result then Exit;
    { 2: nessun collegamento: il programma nuovo piu' grande. }
    l.Clear;
    Cerca(FPrefix + '/drive_c/', '.exe', l);
    best := 0;
    for f in l do
    begin
      if DaScartare(ExtractFileName(f)) or not Nuovo(f) then Continue;
      if Pos('/Package Cache/', f) + Pos('/Temp/', f) > 0 then Continue;
      if FindFirst(f, faAnyFile, sr) <> 0 then Continue;
      if sr.Size > best then
      begin
        best := sr.Size;
        FExe := f;
        FArgs := '';
        FA.Nome := ChangeFileExt(ExtractFileName(f), '');
        Result := True;
      end;
      FindClose(sr);
    end;
    if Result then Exit;
    { 3: il setup non ha toccato nulla, ma il programma c'era gia'. }
    f := FileIni('programma', 'exe', '');
    if (f <> '') and FileExists(f) then
    begin
      FExe := f;
      FArgs := FileIni('programma', 'argomenti', '');
      FA.Nome := FileIni('programma', 'nome', FA.Nome);
      Result := True;
    end;
  finally
    l.Free;
  end;
end;

{ Molti installatori ne lanciano un altro e si chiudono: e' finita solo quando
  non resta aperto piu' nessuno dei due. Il programma appena installato, se si
  e' aperto da solo, non conta. }
procedure TMotore.AspettaInstallatore;
var pid, quiete, muto: Integer; vivo: Boolean; tit: string; inizio: QWord;

  function Installa(APid: Integer): Boolean;
  var r, n, w: string;
  begin
    Result := False;
    r := LowerCase(StringReplace(RigaComando(APid), '\', '/', [rfReplaceAll]));
    if (r = '') or (Pos('.exe', r) + Pos('.tmp', r) + Pos('msiexec', r) = 0) then Exit;
    if DiUmu(r) then Exit;
    n := Copy(r, 1, Pos('.exe', r + '.exe') + 3);
    if (Pos('/temp/', n) > 0) or (Pos('/windows/installer/', n) > 0) or (Pos('.tmp', n) > 0) then Exit(True);
    if Pos(LowerCase(FA.FilePath), r) > 0 then Exit(True);
    n := ExtractFileName(n);
    { Il servizio di installazione di Windows resta aperto anche quando non fa niente. }
    if Pos('msiexec', n) > 0 then Exit((Pos(' /i', r) > 0) or (Pos(' /package', r) > 0));
    for w in SplitString('setup|install', '|') do
      if Pos(w, n) > 0 then Exit(True);
  end;

begin
  quiete := 0; muto := 0;
  { Con Proton il setup e' partito a parte: prima di aspettarne la fine bisogna
    vederlo cominciare. }
  inizio := GetTickCount64;
  if FBase = WineGiochi then
  repeat
    if Annullato then raise EStop.Create(Tr('Interrotto.'));
    Sleep(300);
    vivo := False;
    for pid in Processi do
      if (pid > 1) and HaId(pid, IdProg) and Installa(pid) then begin vivo := True; Break; end;
  until vivo or (GetTickCount64 - inizio > 60000);
  repeat
    if Annullato then raise EStop.Create(Tr('Interrotto.'));
    vivo := False;
    for pid in Processi do
      if (pid > 1) and HaId(pid, IdProg) and Installa(pid) then begin vivo := True; Break; end;
    if vivo then quiete := 0 else Inc(quiete);
    { Un aggiornatore rimasto in sottofondo, senza finestre, non blocca per sempre. }
    if FinestraDi(IdProg, tit) = efNessuna then Inc(muto) else muto := 0;
    if quiete < 4 then Sleep(400);
  until (quiete >= 4) or (muto > 300);
end;

procedure TMotore.EseguiInstaller;
var n: Integer; prima, dopo: TStringList; r, id: string;
begin
  prima := TStringList.Create;
  dopo := TStringList.Create;
  try
    Disinstallabili(FWine, FPrefix, prima);
    ScriviTutto(FPrefix + '/installazione', '');
    ScrivaniaFinta(FPrefix);
    Esegui(ParamStr(0), ['--aspetto', FPrefix]);
    FInizio := DateTimeToUnix(Now, False);
    { umu non torna finche' resta aperto anche il programma lanciato dal setup. }
    if FBase = WineGiochi then
    begin
      n := 0;
      if FA.Genere = gMsi then Esegui('/bin/sh', ['-c', '"$0" "$@" &', FWine, 'msiexec', '/i', FA.FilePath])
      else Esegui('/bin/sh', ['-c', '"$0" "$@" &', FWine, FA.FilePath]);
    end
    else if FA.Genere = gMsi then n := Wine(['msiexec', '/i', FA.FilePath])
    else n := Wine([FA.FilePath]);
    AspettaInstallatore;
    { Come si toglie: la voce nuova, saltando i componenti comuni. }
    Disinstallabili(FWine, FPrefix, dopo);
    id := '';
    for r in dopo do
      if (prima.IndexOf(r) < 0) and not Condiviso(r) then
        id := id + IfThen(id <> '', '|') + Copy(r, 1, Pos('|||', r) - 1);
    if id <> '' then ScriviIni('programma', 'disinstalla', id);
    if not TrovaInstallato then
      if n <> 0 then
        raise EStop.Create(Tr('L''installazione è stata chiusa prima della fine.'))
      else
        raise EStop.Create(Tr('L''installazione è finita, ma non trovo il programma installato.'));
    FCartella := ExtractFilePath(FExe);
    RegistraOCX;
  finally
    DeleteFile(FPrefix + '/installazione');
    CollegaCartelle(FPrefix);
    dopo.Free; prima.Free;
  end;
end;

{ Alcuni setup non riescono a registrare i controlli ActiveX sotto Wine.
  Dopo aver copiato i file, li registriamo con il regsvr32 della stessa bitness
  e annotiamo ogni risultato nel registro di Travaso. }
procedure TMotore.RegistraOCX;
var fileWindows, regsvr, riga: string; n, bit: Integer;
  analisi: TAnalisi;

  function WindowsPath(const F: string): string;
  var base: string;
  begin
    base := IncludeTrailingPathDelimiter(FPrefix) + 'drive_c/';
    if StartsStr(base, F) then
      Result := 'C:\' + StringReplace(Copy(F, Length(base) + 1, MaxInt), '/', '\', [rfReplaceAll])
    else
      Result := 'Z:' + StringReplace(F, '/', '\', [rfReplaceAll]);
  end;

  procedure Cerca(const D: string);
  var f: string; voce: TSearchRec;
  begin
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile, voce) <> 0 then Exit;
    repeat
      if (voce.Name = '.') or (voce.Name = '..') then Continue;
      f := IncludeTrailingPathDelimiter(D) + voce.Name;
      if (voce.Attr and faDirectory) <> 0 then
      begin
        if (voce.Attr and faSymLink) = 0 then Cerca(f);
        Continue;
      end;
      if not EndsText('.ocx', voce.Name) then Continue;
      bit := FA.Bit;
      analisi := TAnalisi.Create;
      try
        try
          analisi.Leggi(f);
          if analisi.Bit > 0 then bit := analisi.Bit;
        except
          { Se il file non e' un PE leggibile, si prova con la bitness del programma. }
        end;
      finally
        analisi.Free;
      end;
      if bit = 64 then regsvr := 'C:\windows\system32\regsvr32.exe'
      else regsvr := 'C:\windows\syswow64\regsvr32.exe';
      fileWindows := WindowsPath(f);
      n := Wine([regsvr, '/s', fileWindows]);
      if n = 0 then
        Dettaglio('OCX registrato con successo: ' + fileWindows)
      else
      begin
        riga := fileWindows + ' (regsvr32, codice ' + IntToStr(n) + ')';
        FErroriOCX := FErroriOCX + riga + LineEnding;
        Dettaglio('OCX non registrato: ' + riga);
      end;
    until FindNext(voce) <> 0;
    FindClose(voce);
  end;

begin
  FErroriOCX := '';
  if (FCartella = '') or not DirectoryExists(FCartella) then Exit;
  Cerca(ExcludeTrailingPathDelimiter(FCartella));
end;

{ Il programma visto da Wine: su un server, col suo disco. }
function TMotore.PerWine: string;
begin
  Result := FExe;
  {$IFNDEF DARWIN}
  if FPunto <> '' then Result := InDisco(FExe, FPunto, FDisco);
  {$ENDIF}
end;

{ Quello che si era deciso quando il programma e' stato preparato. }
procedure TMotore.LeggiRete;
begin
  FPunto := FileIni('rete', 'punto', '');
  FDisco := (FileIni('rete', 'disco', '') + #0)[1];
  if FDisco = #0 then FPunto := '';
end;

{$IFNDEF DARWIN}
procedure TMotore.CollegaRete(I: Integer);
var d: TDatiRete; e: TEsitoRete; dentro: string;

  procedure Ferma(const S: string);
  begin
    raise EStop.Create(S);
  end;

begin
  dentro := Copy(FA.FilePath, Length(FRete.Radice) + 1, MaxInt);
  { Collegata per un altro programma: non si chiede di nuovo la password. }
  if not FRete.Pronta and Collegata(PuntoDi(FRete)) and ReteDi(PuntoDi(FRete) + '/.').Pronta then
  begin
    FRete.Radice := PuntoDi(FRete);
    FRete.Pronta := True;
  end;
  d := Default(TDatiRete);
  d.Server := FRete.Server;
  d.Share := FRete.Share;
  d.Utente := IfThen(FRete.Dominio <> '', FRete.Dominio + '') + FRete.Utente;
  if FRete.Utente = '' then d.Utente := GetEnvironmentVariable('USER');
  d.Disco := DiscoScritto(FRete.Radice);
  d.DiscoFisso := d.Disco <> #0;
  if not d.DiscoFisso then d.Disco := DiscoSolito;
  FPunto := FRete.Radice;
  if not FRete.Pronta then
  begin
    FPunto := PuntoDi(FRete);
    Nota(I, Tr('provo a entrare...'));
    { Se chi non ha nome puo' lavorarci, non si chiede niente. }
    if FRete.Utente = '' then
    begin
      e := ProvaAccesso(FRete, '', '');
      if e = erServer then Ferma(Tr('Il server «') + FRete.Server + Tr('» non risponde. Controlla che sia acceso, poi riprova.'));
      d.ChiediUtente := e <> erBene;
    end
    else d.ChiediUtente := True;
  end;
  repeat
    if (d.ChiediUtente or not d.DiscoFisso) and Assigned(ChiediRete) and not ChiediRete(d) then
      Ferma(Tr('Interrotto.'));
    if FRete.Pronta then Break;
    if d.ChiediUtente then
    begin
      Nota(I, Tr('provo a entrare...'));
      e := ProvaAccesso(FRete, d.Utente, d.Password);
      if (e = erPassword) and Assigned(ChiediRete) then
      begin
        d.Errore := Tr('Il server non accetta questo nome o questa password, oppure non ti lascia scrivere nella cartella.');
        Continue;
      end;
    end;
    Nota(I, Tr('collego la cartella...'));
    e := Collega(FRete, IfThen(d.ChiediUtente, d.Utente), d.Password, FLog);
    if (e <> erPassword) or not Assigned(ChiediRete) then Break;
    d.ChiediUtente := True;
    d.Errore := Tr('Il server non accetta questo nome o questa password.');
  until False;
  if not FRete.Pronta then
    case e of
      erPassword: Ferma(Tr('Il server «') + FRete.Server + Tr('» non accetta il nome o la password.'));
      erServer: Ferma(Tr('Non riesco a collegarmi al server «') + FRete.Server + Tr('». Controlla che sia acceso, poi riprova.'));
      erCartella: Ferma(Tr('Sul server «') + FRete.Server + Tr('» non trovo la cartella «') + FRete.Share + Tr('».'));
      erNo: Ferma(Tr('Senza la tua password non posso collegare la cartella di rete.'));
    end;
  if not FRete.Pronta and not Collegata(FPunto) then
    Ferma(Tr('La cartella di rete non risponde. Riprova tra poco.'));
  FExe := FPunto + dentro;
  if not FileExists(FExe) then Ferma(Tr('Non ritrovo il programma nella cartella di rete.'));
  FCartella := ExtractFilePath(FExe);
  { Vale la lettera scritta sul server: e' la stessa per tutti. }
  FDisco := ScriviDisco(FPunto, d.Disco);
  if not MettiDisco(FPrefix, FDisco, FPunto, FRete) then
    Ferma(Tr('La cartella deve chiamarsi disco ') + FDisco + Tr(':, ma su questo computer è già di un''altra cartella di rete.'));
  Wine(['reg', 'add', 'HKLM\Software\Wine\Drives', '/v', FDisco + ':', '/d', 'network', '/f']);
  ScriviIni('rete', 'server', FRete.Server);
  ScriviIni('rete', 'share', FRete.Share);
  ScriviIni('rete', 'indirizzo', IfThen(FRete.Porta <> '', FRete.Server + '|' + FRete.Porta));
  ScriviIni('rete', 'punto', FPunto);
  ScriviIni('rete', 'disco', FDisco);
end;
{$ENDIF}

{ Il segno che con la scheda NVIDIA quel programma e' andato male. }
function TMotore.SenzaNvidia: string;
begin
  Result := FDir + '/senza_nvidia';
end;

{ Lo dice il suo avvio, l'unico che conta. }
function ConNvidia(const ADir: string): Boolean;
begin
  Result := (Pos(' --aspetto nvidia;', LeggiTutto(ADir + '/avvia.sh')) > 0) and
    not FileExists(ADir + '/senza_nvidia');
end;

const
  { Solo con Proton. Certi programmi mettono sopra l'immagine una finestra
    trasparente (in CapCut le maniglie), che Wine disegna nera: la prima riga la
    fa trasparente davvero. Nelle prove CapCut 10.1 poi si fermava, se disegnava
    da un filo a parte: con la seconda no (29/12/2026). }
  StratiVeri = 'export WINE_LAYERED_OVERLAY_ALPHA=1'#10'export QSG_RENDER_LOOP=basic'#10;

procedure TMotore.ScriviLancio;
var s, a, com: string; i: Integer; virg: Boolean;
begin
  s := '#!/bin/sh'#10'export WINEPREFIX=' + Quota(FPrefix) + #10 +
    'export TRAVASO_ID=' + Quota(IdProg) + #10 +
    'export WINEARCH=win64 WINEDLLOVERRIDES=winemenubuilder.exe=d'#10 +
    ': "${WINEDEBUG:=-all}"; export WINEDEBUG'#10 +
    {$IFDEF DARWIN}
    { Se no la grafica riempie il Terminale di righe a ogni avvio. }
    ': "${MVK_CONFIG_LOG_LEVEL:=1}"; export MVK_CONFIG_LOG_LEVEL'#10 +
    {$ENDIF}
    IfThen(LeggiIni(FPrefix + '/ambiente.ini', 'ambiente', 'strati') = '1', StratiVeri) +
    { Se il tema e' cambiato, il programma si adegua. }
    '[ -x ' + Quota(TravasoStabile) + ' ] && ' + Quota(TravasoStabile) + ' --aspetto "$WINEPREFIX" >/dev/null 2>&1'#10 +
    { Su un server: prima si controlla che risponda, poi lo si tiene d'occhio. }
    IfThen(FPunto <> '', 'if [ -x ' + Quota(TravasoStabile) + ' ]; then'#10 +
    '  ' + Quota(TravasoStabile) + ' --rete ' + Quota(FDir) + ' || exit 1'#10 +
    '  ' + Quota(TravasoStabile) + ' --veglia ' + Quota(FDir) + ' $$ >/dev/null 2>&1 </dev/null &'#10'fi'#10) +
    { I file Linux passati al programma: per Windows sono sul disco Z. }
    'n=$#'#10'while [ $n -gt 0 ]; do'#10'  a=$1; shift'#10 +
    '  [ -e "$a" ] && a="Z:$(readlink -f -- "$a" | tr / ''\\'')"'#10 +
    '  set -- "$@" "$a"; n=$((n-1))'#10'done'#10 +
    { Da terminale si resta nella cartella dove si e'. }
    'case "$0$TRAVASO_QUI" in */.local/bin/*|*:qui) ;; *) cd ' + Quota(FCartella) + ' || exit 1;; esac'#10;
  com := Quota(FWine) + ' ';
  if MatchText(ExtractFileExt(FExe), ['.bat', '.cmd']) then
    com := com + 'cmd /c ' + Quota(IfThen(FPunto <> '', PerWine, 'Z:' + StringReplace(FExe, '/', '\', [rfReplaceAll])))
  else
    com := com + Quota(PerWine);
  { Argomenti del collegamento, divisi come farebbe Windows. }
  a := ''; virg := False;
  for i := 1 to Length(FArgs) + 1 do
    if (i > Length(FArgs)) or ((FArgs[i] = ' ') and not virg) then
    begin
      if a <> '' then com := com + ' ' + Quota(a);
      a := '';
    end
    else if FArgs[i] = '"' then virg := not virg
    else a := a + FArgs[i];
  com := com + ' "$@"';
  { Se con la scheda NVIDIA si chiude subito con un errore, si riapre con
    l'altra, e d'ora in poi resta su quella. Oltre 127 l'ha chiuso qualcuno. }
  if FNvidia then
  begin
    DeleteFile(SenzaNvidia);
    s := s + 'if [ ! -e ' + Quota(SenzaNvidia) + ' ] && [ -x ' + Quota(TravasoStabile) + ' ] && ' +
      Quota(TravasoStabile) + ' --aspetto nvidia; then'#10 +
      '  t=$(date +%s)'#10 +
      '  env ' + VariabiliNvidia + ' ' + com + #10 +
      '  r=$?'#10 +
      '  [ $r -gt 0 ] && [ $r -lt 128 ] && [ $(($(date +%s)-t)) -lt 10 ] || exit $r'#10 +
      '  : > ' + Quota(SenzaNvidia) + #10'fi'#10;
  end;
  s := s + 'exec ' + com + #10;
  ScriviTutto(FDir + '/avvia.sh', s);
  fpChmod(FDir + '/avvia.sh', &755);
end;

function TMotore.Comp4(const ADll: string): Integer;
var x, y: Integer;
begin
  Result := -1;
  if ADll = '' then Exit;
  for x := 0 to 3 do
    for y := 1 to WordCount(Comp[x].Dll, [' ']) do
      if StartsText(ExtractWord(y, Comp[x].Dll, [' ']), ADll) then Exit(x);
end;

{ Avvia una volta e aspetta una finestra. Se Wine dice che manca un componente
  noto, lo aggiunge e riprova. False = non parte, con il motivo. }
function TMotore.ProvaUna(I, ASecondi: Integer; ATerminale: Boolean;
  out AMotivo: string): Boolean;

  { Un programma nostro ancora in piedi. Quelli di servizio di Wine non contano. }
  function AltriVivi: Boolean;
  var q: Integer; r: string;
  begin
    for q in Processi do
      if (q > 1) and HaId(q, IdProg) then
      begin
        r := LowerCase(StringReplace(RigaComando(q), '\', '/', [rfReplaceAll]));
        if (Pos('.exe', r) > 0) and (Pos('/windows/', r) = 0) and not DiUmu(r) then Exit(True);
      end;
    Result := False;
  end;

var
  p: TProcess; giro, k, w, c, ric, fermo, da, cadute, errore, morto, attesa: Integer; caduto, conErrore: Boolean; fatte: string; e: TEsitoFinestra;
  tit, reg, manca, s: string;

  procedure Pausa;
  begin
    Sleep(500);
    if Annullato then raise EStop.Create(Tr('Interrotto.'));
  end;

begin
  Result := False;
  fatte := ' ';
  cadute := 0;
  ScriviLancio;
  for giro := 1 to 5 do
  begin
    da := Length(LeggiTutto(FLog));
    p := TProcess.Create(nil);
    try
      p.Executable := '/bin/sh';
      p.Parameters.Add('-c');
      p.Parameters.Add('WINEDEBUG=fixme-all,+msgbox exec "$0" >>' + Quota(FLog) + ' 2>&1 </dev/null');
      p.Parameters.Add(FDir + '/avvia.sh');
      p.Execute;
      fermo := 0;
      errore := 0;
      morto := 0;
      conErrore := False;
      { Mezzi secondi. Con lo stesso programma si aspetta a lungo solo la prima volta. }
      if FErroreAtteso then attesa := 20 else attesa := 60;
      e := efNessuna;
      for k := 1 to ASecondi * 2 + attesa do
      begin
        if (errore = 0) and (k > ASecondi * 2) then Break;
        Pausa;
        e := FinestraDi(IdProg, tit);
        if e = efAperta then
        begin
          { Deve restare aperta: qualche secondo per escludere una chiusura. Se
            sparisce ma il programma e' vivo (una schermata d'avvio), si aspetta
            ancora. }
          for w := 1 to 8 do Pausa;
          e := FinestraDi(IdProg, tit);
          if e = efNessuna then Dettaglio('finestra chiusa dopo ' + IntToStr(k div 2) + ' s');
        end;
        if e = efAperta then Break;
        if e = efErrore then
        begin
          { Spesso va in errore solo un pezzo e il programma continua (il setup di
            Battle.net): finche' e' vivo si aspetta, poi si guarda se risponde. }
          if errore = 0 then
          begin
            errore := k;
            Dettaglio('apertura: errore Wine dopo ' + IntToStr(k div 2) + ' s, programma vivo ' +
              BoolToStr(AltriVivi, 'si', 'no'));
            { Con un rimedio in prova si continua a leggere quale. }
            if AltriVivi and FErroreAtteso then Nota(I, Tr('c''è stato un errore, ma il programma è ancora vivo: aspetto...'))
            else if AltriVivi then Dice(I, Tr('c''è stato un errore, ma il programma è ancora vivo: aspetto...'),
              Tr('Wine segnala un errore, ma il programma è ancora vivo: gli lascio un po'' di tempo per aprirsi.'));
          end;
          if AltriVivi then morto := 0 else Inc(morto);
          if morto > 6 then Break;
          if k - errore < attesa then Continue;
          conErrore := FinestraRisponde(IdProg);
          FErroreAtteso := not conErrore;
          Dettaglio('apertura: risponde dopo l''errore: ' + BoolToStr(conErrore, 'si', 'no'));
          if conErrore then e := efAperta;
          Break;
        end;
        { La scheda NVIDIA non vuole disegnare: inutile aspettare oltre. }
        if FNvidia and (k mod 4 = 0) and not FileExists(SenzaNvidia) and
          (PosEx('X Error of failed request', LeggiTutto(FLog), da + 1) > 0) then
        begin
          Dettaglio('errore driver NVIDIA');
          Break;
        end;
        if not p.Running then
        begin
          { Un lanciatore puo' aprirne un altro, che ci mette di piu' (CapCut). }
          if AltriVivi then fermo := 0 else Inc(fermo);
          if ATerminale or (fermo > 12) then Break;
        end;
      end;
      caduto := (e = efNessuna) and not p.Running and not AltriVivi;
      Dettaglio('apertura: esito ' + IntToStr(Ord(e)) + ', ' + IntToStr(k div 2) + ' s, finestre ' +
        IntToStr(FinestreViste) + ', programma vivo ' + BoolToStr(AltriVivi, 'si', 'no'));
      reg := Copy(LeggiTutto(FLog), da + 1, MaxInt);
      { Se l'unica finestra e' un messaggio d'errore, non si e' aperto. }
      if (e = efAperta) and (FinestreViste = 1) and (MessaggioErrore(reg) <> '') then
      begin
        e := efErrore;
        FDice := MessaggioErrore(reg);
      end;
      { Librerie che Wine dice di non aver trovato. }
      manca := '';
      k := Pos('Library ', reg);
      while (k > 0) and (manca = '') do
      begin
        s := Copy(reg, k + 8, 200);
        w := Pos(' (which is needed by', s);
        if (w > 1) and (w < 100) then manca := Copy(s, 1, w - 1);
        k := PosEx('Library ', reg, k + 8);
      end;
      c := Comp4(manca);
      if (e <> efAperta) and (Pos('Wine Mono is not installed', reg) > 0) then c := cMono;
      if (e = efAperta) and (manca = '') then
      begin
        Messaggio := Tr('Si è aperto') + IfThen(tit <> '', Tr(': «') + tit + Tr('»'), '') + '.';
        if conErrore then Messaggio := Messaggio + Tr(' Se funziona, chiudi pure l''avviso di errore.');
        Exit(True);
      end;
      { Senza parametri quasi tutti escono con un codice d'errore: conta che
        siano partiti. }
      if ATerminale and (manca = '') and (c < 0) and (e = efNessuna) and not p.Running
        and (Pos('Unhandled', reg) = 0) and (Pos('could not load', reg) = 0) then
      begin
        Messaggio := Tr('È partito. È un programma da terminale: non apre finestre.');
        Exit(True);
      end;
    finally
      p.Free;
    end;
    ChiudiProgramma(IdProg);        // via i resti prima di riprovare
    { CapCut ogni tanto cade appena parte, con qualunque rimedio e anche senza:
      non dice niente sul rimedio, si riapre e basta. }
    if caduto and (manca = '') and (c < 0) and (cadute < 2) and (RicettaProgramma(FExe) >= 0) then
    begin
      Inc(cadute);
      Dettaglio('falsa partenza ' + IntToStr(cadute));
      Dice(I, Tr('non è partito, lo riapro...'),
        Tr('Il programma si è chiuso appena aperto: lo riapro, a volte basta questo.'));
      Continue;
    end;
    ric := RicettaPer(manca, FA.Bit);
    if (c < 0) and (ric >= 0) and (Pos(' ' + Ricette[ric].Id + ' ', fatte) = 0) then
    begin
      fatte := fatte + Ricette[ric].Id + ' ';
      Nota(I, Tr('aggiungo ') + Tr(Ricette[ric].Nome) + '...');
      UsaRicetta(ric, I);
      Dice(I, Tr('riprovo...'), Tr('L''ho aggiunto: riapro il programma e guardo se adesso parte.'));
      Continue;
    end;
    if (c < 0) or CompPronto(c) then Break;
    Nota(I, Tr('aggiungo ') + Tr(Comp[c].Nome) + '...');
    InstallaComponente(c, I);
    Dice(I, Tr('riprovo...'), Tr('L''ho aggiunto: riapro il programma e guardo se adesso parte.'));
  end;
  if (manca <> '') and (FA.Genere <> gPortatile) then
    { L'installazione ha gia' messo i suoi file: questo doveva darlo Windows. }
    AMotivo := Tr('!A questo programma serve un pezzo di Windows che qui non c''è ancora (') + manca + ').'
  else if manca <> '' then
    AMotivo := Tr('!Al programma manca il file ') + manca +
      Tr('. Di solito sta nella cartella da cui l''hai preso: trascinalo da lì.')
  else if e = efErrore then
    AMotivo := Tr('Il programma si apre ma va in errore, anche con i rimedi che conosco.')
  else
    AMotivo := Tr('Il programma non apre nessuna finestra, anche con i rimedi che conosco.');
end;

{ Un programma pesante si prova prima con la scheda NVIDIA. Se non si apre si
  torna da soli a quella normale. }
function TMotore.ProvaScheda(I, ASecondi: Integer; ATerminale: Boolean; out AMotivo: string): Boolean;
begin
  if FPesante and NvidiaPronta then
  begin
    FPesante := False;                // una volta basta
    FNvidia := True;
    Dice(I, Tr('in avvio...'), Tr('È un programma pesante: lo apro con la scheda video NVIDIA, più veloce.'));
    Result := ProvaUna(I, ASecondi, ATerminale, AMotivo);
    if Result then
    begin
      { Puo' esserci tornato avvia.sh, dopo una chiusura con errore. }
      FNvidia := not FileExists(SenzaNvidia);
      if FNvidia then Messaggio := Messaggio + Tr(' Usa la scheda video NVIDIA.');
      Exit;
    end;
    Dettaglio('scheda NVIDIA: provata senza riuscita, resta quella normale');
    FNvidia := False;
    FErroreAtteso := False;
    Dice(I, Tr('riprovo...'), Tr('Con la scheda NVIDIA non si apre: torno alla scheda video normale.'));
  end;
  Result := ProvaUna(I, ASecondi, ATerminale, AMotivo);
end;

{ Impostazione di Wine che vale solo per questo .exe. Valore vuoto = la toglie. }
function TMotore.Rimedio(const AChiave, AVoce, AValore: string): Integer;
var k: string;
begin
  k := 'HKCU\Software\Wine\AppDefaults\' + ExtractFileName(FExe) + AChiave;
  if AValore <> '' then Result := Wine(['reg', 'add', k, '/v', AVoce, '/d', AValore, '/f'])
  else Result := Wine(['reg', 'delete', k, '/v', AVoce, '/f']);
end;

function TMotore.Privato: string;
begin
  Result := FDir + '/ambiente';
end;

{ Motore e modello, scaricati una volta sola e solo col permesso dell'utente. }
function TMotore.PreparaIA(I: Integer): Boolean;
var d, f: string;
begin
  Result := IAPronta;
  if Result or not IAPossibile or not Assigned(Chiedi) then Exit;
  if not Chiedi(Tr('«') + FA.Nome + Tr('» è un programma difficile. Posso scaricare 2,5 GB per cercare ' +
    'una soluzione con l''IA? Serve una volta sola e vale anche per i prossimi programmi.'), Tr('Cerca una soluzione'), Tr('Lascia stare')) then Exit;
  d := CartellaIA;
  Dice(I, '', Tr('Scarico l''IA che cerca le soluzioni: resta su questo computer e serve una volta sola.'));
  ForceDirectories(d + 'motore');
  if not FileExists(d + 'motore/llama-completion') then
  begin
    f := d + 'motore.tgz';
    Scarica(MotoreUrl, f, Tr('la ricerca'), I);
    VerificaImpronta(f + '.parziale', MotoreImpronta, Tr('la ricerca'));
    if Esegui('tar', ['-xzf', f + '.parziale', '-C', d + 'motore', '--strip-components=1']) <> 0 then
      raise EStop.Create(Tr('Non riesco a preparare la ricerca: forse manca spazio sul disco.'));
    DeleteFile(f + '.parziale');
  end;
  f := d + 'modello.gguf';
  if not FileExists(f) then
  begin
    Scarica(ModelloUrl, f, Tr('la ricerca'), I);
    Dice(I, Tr('controllo...'), Tr('L''IA è scaricata: controllo che il file sia integro.'));
    VerificaImpronta(f + '.parziale', ModelloImpronta, Tr('la ricerca'));
    RenameFile(f + '.parziale', f);
  end;
  Result := IAPronta;
end;

{ Una domanda all'IA, che puo' rispondere solo come vuole la grammatica. }
function TMotore.Modello(const ADomanda, AGrammatica: string; AParole: Integer): string;
var d, q, g, o: string;
begin
  d := CartellaIA;
  q := FDir + '/domanda.txt'; g := FDir + '/scelte.txt'; o := FDir + '/risposta.txt';
  ScriviTutto(q, ADomanda);
  ScriviTutto(g, AGrammatica);
  {$IFDEF DARWIN}
  Esegui('/bin/sh', ['-c', 'cd ' + Quota(d + 'motore') + ' && exec ' +
    './llama-completion -m ' + Quota(d + 'modello.gguf') + ' --device none -c 4096 -n ' + IntToStr(AParole) + ' --temp 0 ' +
    '-no-cnv --no-display-prompt --grammar-file ' + Quota(g) + ' -f ' + Quota(q) +
    ' >' + Quota(o) + ' 2>/dev/null'], -1, '', 180);
  {$ELSE}
  Esegui('/bin/sh', ['-c', 'cd ' + Quota(d + 'motore') + ' && LD_LIBRARY_PATH=. exec timeout 180 ' +
    './llama-completion -m ' + Quota(d + 'modello.gguf') + ' --device none -c 4096 -n ' + IntToStr(AParole) + ' --temp 0 ' +
    '-no-cnv --no-display-prompt --grammar-file ' + Quota(g) + ' -f ' + Quota(q) +
    ' >' + Quota(o) + ' 2>/dev/null']);
  {$ENDIF}
  Result := LeggiTutto(o);
  DeleteFile(q); DeleteFile(g); DeleteFile(o);
end;

function TMotore.ChiediIA(const ARegistro, AEscluse: string): string;
var t: string;
begin
  t := Modello(Domanda(ARegistro, AEscluse), Grammatica(AEscluse), 90);
  Result := Risposta(t);
  ScriviTutto(FLog, LeggiTutto(FLog) + LineEnding + 'IA, letto:' + LineEnding + ARegistro +
    LineEnding + 'IA, risposta: ' + Trim(t) + LineEnding);
end;

{ Il programma riceve una copia sua dell'ambiente. Chi chiama la butta se non
  e' servita. }
procedure TMotore.Stacca;
var k: Integer;
begin
  { Wine scrive il registro di Windows ogni 30 secondi se resta aperto. }
  if Esegui('wineserver', ['-w'], -1, '', 4) <> 0 then
    for k := 1 to 64 do
    begin
      Sleep(500);
      if Annullato then raise EStop.Create(Tr('Interrotto.'));
    end;
  { Un tentativo interrotto puo' averne lasciata una a meta'. }
  if DirectoryExists(Privato) then EliminaPerSempre(Privato);
  Spazio(Comune);
  ForceDirectories(Privato);
  UsaPrefisso(Privato);         // da qui, se qualcosa va storto, si butta
  if Esegui('cp', ['-a', {$IFNDEF DARWIN}'--reflink=auto',{$ENDIF} '--', Comune + '/.', Privato]) <> 0 then
    raise EStop.Create(Tr('Manca spazio sul disco.'));
  { Pronto solo se alla fine funziona. }
  ScriviIniIn(Privato + '/ambiente.ini', 'ambiente', 'pronto', '0');
  UsaPrefisso(Privato);
  { Le copie degli altri programmi qui non servono. }
  Esegui('find', [Privato + '/drive_c/Travaso', '-mindepth', '1', '-maxdepth', '1',
    '!', '-name', IdProg, '-exec', 'rm', '-rf', '--one-file-system', '{}', '+']);
  FExe := StringReplace(FExe, Comune + '/', Privato + '/', []);
  FCartella := StringReplace(FCartella, Comune + '/', Privato + '/', []);
end;

{ I collegamenti alle librerie di Wine tornano file veri: i setup di Microsoft
  devono poterli sostituire, se no si fermano (errore 1603). }
procedure TMotore.LibrerieVere;
begin
  {$IFDEF DARWIN} Exit; {$ENDIF}      // qui non sono mai collegamenti
  if Esegui('find', [Privato + '/drive_c/windows', '-type', 'l', '-exec', 'sh', '-c',
    'for f do cp --reflink=auto --no-preserve=mode -- "$(readlink -f "$f")" "$f.vero" && mv -f -- "$f.vero" "$f" || exit 1; done',
    'sh', '{}', '+']) <> 0 then
    raise EStop.Create(Tr('Manca spazio sul disco.'));
end;

function TMotore.AccessPronto: Boolean;
begin
  Result := LeggiIni(FPrefix + '/ambiente.ini', 'componenti', 'jet40') = '1';
end;

{ ADO, l'altra strada per arrivare agli archivi: quello di Wine non sa fare tutto.
  Il setup di Microsoft non va nei Windows a 64 bit, quindi i suoi file si mettono
  al loro posto e si registrano uno per uno. }
procedure TMotore.MettiAdo(const APacco: string);
const
  Dove: array[0..2] of string = ('OLE DB', 'ADO', 'MSADC');
  Copia: array[0..2] of string = (
    'oledb32 oledb32r oledb32a msdaps msxactps msdadc msdaenum msdaer msdaurl msdatt msdasc msdaosp msdatl3 msdasql msdasqlr',
    'msado15 msader15 msador15 msadrh15 msadox msadomd msjro',
    'msadce msadcer msadcf msadcfr msadco msadcor msadcs msadds msaddsr msdaprst msdaprsr msdarem msdaremr msdfmap');
  Registra: array[0..2] of string = (
    'msdaps msxactps msdaer msdadc msdaenum msdaurl msdatt msdasc oledb32 msdaosp',
    'msado15 msadox msadomd msador15 msadrh15 msjro',
    'msadce msadco msadds msdaprst msdarem msdfmap msadcf');
var tmp, com, f: string; i: Integer;
begin
  tmp := FPrefix + '/mdac/';
  com := FPrefix + '/drive_c/Program Files (x86)/Common Files/System/';
  if (Esegui('cabextract', ['-q', '-L', '-d', tmp, '-F', 'mdacxpak.cab', APacco]) <> 0) or
    (Esegui('cabextract', ['-q', '-L', '-d', tmp, tmp + 'mdacxpak.cab']) <> 0) then
    raise EStop.Create(Tr('Non sono riuscito ad aggiungere il supporto per gli archivi Access.'));
  for f in SplitString('msado15 oledb32 msdart msdaps msadce', ' ') do
    Wine(['reg', 'add', 'HKCU\Software\Wine\DllOverrides', '/v', '*' + f, '/d', 'native,builtin', '/f']);
  if Esegui('cp', ['--remove-destination', '--', tmp + 'msdart.dll', FPrefix + '/drive_c/windows/syswow64/']) <> 0 then
    raise EStop.Create(Tr('Manca spazio sul disco.'));
  for i := 0 to High(Dove) do
  begin
    ForceDirectories(com + Dove[i]);
    for f in SplitString(Copia[i], ' ') do
      Esegui('cp', ['--remove-destination', '--', tmp + f + '.dll', com + Dove[i] + '/']);
  end;
  for f in SplitString('20 21 25 26 27', ' ') do
    Esegui('cp', ['--remove-destination', '--', tmp + 'msado' + f + '.tlb', com + 'ADO/']);
  for i := 0 to High(Dove) do
    for f in SplitString(Registra[i], ' ') do
      if (Wine(['C:\windows\syswow64\regsvr32.exe', '/s',
        'C:\Program Files (x86)\Common Files\System\' + Dove[i] + '\' + f + '.dll']) <> 0) and (f = 'msado15') then
        raise EStop.Create(Tr('Non sono riuscito ad aggiungere il supporto per gli archivi Access.'));
  Esegui('rm', ['-rf', '--one-file-system', '--', tmp]);
end;

{ Gli archivi Access vogliono il motore originale di Microsoft, che cambia anche
  pezzi di Wine: il programma riceve un ambiente tutto suo. }
procedure TMotore.PreparaAccess(I: Integer);

  function Pacco(const ANome, AUrl, AImpronta: string): string;
  var diretta: string;
  begin
    Result := Cache + ANome;
    { Un file rovinato in riserva si toglie e si riprende. }
    if FileExists(Result) then
      try
        VerificaImpronta(Result, AImpronta, Tr('gli archivi Access'));
        Exit;
      except
        on EStop do ;
      end;
    diretta := 'https://' + Copy(AUrl, Pos('download.microsoft.com/', AUrl), MaxInt);
    if ANome = 'Jet40SP8_9xNT.exe' then
      diretta := LowerCase(diretta);
    try
      Scarica(diretta, Result, ANome, I);
      VerificaImpronta(Result + '.parziale', AImpronta, ANome);
    except
      on EStop do
      begin
        if Annullato then raise;
        DeleteFile(Result + '.parziale');
        Scarica(AUrl, Result, ANome, I);
        VerificaImpronta(Result + '.parziale', AImpronta, ANome);
      end;
    end;
    RenameFile(Result + '.parziale', Result);
  end;

var f: string; n: Integer;
begin
  if AccessPronto or (FA.Bit <> 32) then Exit;
  Dice(I, '', Tr('Aggiungo il motore degli archivi Access: senza, il programma non può leggere i suoi dati.'));
  Strumento('cabextract');
  f := Pacco('MDAC_TYP.EXE', MdacUrl, MdacImpronta);
  f := Pacco('Jet40SP8_9xNT.exe', JetUrl, JetImpronta);
  Nota(I, Tr('preparo...'));
  if FPrefix = Comune then
  begin
    Stacca;
    LibrerieVere;
  end;
  n := Wine([f, '/q']);
  if not (n in [0, 194, 105]) or
    not FileExists(FPrefix + '/drive_c/windows/syswow64/msjet40.dll') then
    raise EStop.Create(Tr('Non sono riuscito ad aggiungere il supporto per gli archivi Access.'));
  MettiAdo(Cache + 'MDAC_TYP.EXE');
  { Il registro si salva solo alla chiusura. }
  Esegui('timeout', ['30', 'wineserver', '-w']);
  Alleggerisci(FPrefix + '/drive_c/windows/system32/', 64);
  Alleggerisci(FPrefix + '/drive_c/windows/syswow64/', 32);
  ScriviIniIn(FPrefix + '/ambiente.ini', 'componenti', 'jet40', '1');
  if FPrefix = Privato then Tieni;
end;

{ Il .NET di Microsoft prende il posto di quello di Wine: il programma riceve un
  ambiente tutto suo. La ricetta lascia Windows 7, qui si torna a Windows 10. }
procedure TMotore.PreparaNetVero(I: Integer);
begin
  if LeggiIni(FPrefix + '/ambiente.ini', 'componenti', 'net48') = '1' then Exit;
  Dice(I, '', Tr('Aggiungo il .NET originale di Microsoft, che serve a questo programma. È la parte più lunga: può volerci qualche minuto.'));
  Strumento('cabextract');
  PrendiRicette(I);
  Nota(I, Tr('preparo...'));
  if FPrefix = Comune then Stacca;
  Esegui('timeout', ['30', 'wineserver', '-w']);
  LibrerieVere;
  Nota(I, Tr('scarico e installo, può volerci qualche minuto...'));
  if MettiRicetta('dotnet48') <> 0 then
    raise EStop.Create(Tr('Non sono riuscito ad aggiungere il .NET di Microsoft. Controlla la connessione e riprova.'));
  Wine(['winecfg', '-v', 'win10']);
  Esegui('timeout', ['30', 'wineserver', '-w']);
  Alleggerisci(FPrefix + '/drive_c/windows/system32/', 64);
  Alleggerisci(FPrefix + '/drive_c/windows/syswow64/', 32);
  ScriviIniIn(FPrefix + '/ambiente.ini', 'componenti', 'net48', '1');
  if (FPrefix = Privato) and (LeggiIni(Privato + '/ambiente.ini', 'ambiente', 'pronto') <> '1') then Tieni;
end;

{ La copia dell'ambiente ha funzionato: resta sua. }
procedure TMotore.Tieni;
var copia: string;
begin
  ScriviIniIn(Privato + '/ambiente.ini', 'ambiente', 'pronto', '1');
  copia := FileIni('programma', 'cartella', '');
  if copia = '' then Exit;
  ScriviIni('programma', 'cartella', ExcludeTrailingPathDelimiter(FCartella));
  NelCestino(copia);
end;

{ La copia privata dell'ambiente passa al Wine piu' recente. }
procedure TMotore.NuovoWine(I: Integer; const AVer: string);
var a: string;
begin
  ScriviIniIn(Privato + '/ambiente.ini', 'ambiente', 'wine', AVer);
  UsaPrefisso(Privato);
  { Erano collegamenti alle librerie dell'altra versione: Wine li rifa'. }
  Esegui('find', [Privato + '/drive_c/windows', '-type', 'l', '-delete']);
  a := FArgs;
  FArgs := #1;             // come alla creazione: nessuna domanda di Wine
  try
    Wine(['wineboot', '-u']);
    Esegui('timeout', ['30', 'wineserver', '-w']);
  finally
    FArgs := a;
  end;
  Scrivibili;
  Alleggerisci(Privato + '/drive_c/windows/system32/', 64);
  Alleggerisci(Privato + '/drive_c/windows/syswow64/', 32);
  { Ogni Wine vuole il suo supporto .NET. }
  if (AVer <> WineGiochi) and CompPronto(cMono) then
  begin
    ScriviIniIn(Privato + '/ambiente.ini', 'componenti', Comp[cMono].Id, '0');
    InstallaComponente(cMono, I);
    Nota(I, Tr('provo una soluzione, può volerci qualche minuto'));
  end;
end;

{ Lo stesso programma, gia' installato, con un Wine piu' recente. Gli altri non
  se ne accorgono: l'ambiente comune resta com'era. }
function TMotore.WinePiuNuovo(I: Integer; ATerminale: Boolean): Boolean;
var exe, cart, altro: string; sec: Integer;
begin
  Result := False;
  sec := 40;
  if RicettaProgramma(FExe) >= 0 then sec := 90;
  { La protezione dei file in rete c'e' solo nel Wine principale. }
  if (FPrefix <> Comune) or (FBase = WineRimedio) or (FBase = WineGiochi) or not WineAdatto or
    (FileIni('rete', 'disco', '') <> '') then Exit;
  exe := FExe; cart := FCartella;
  try
    try
      Dice(I, Tr('provo una soluzione, può volerci qualche minuto'), Tr('Provo con una versione più recente di Wine, che fa funzionare più programmi. Può volerci qualche minuto.'));
      PrendiWine(WineRimedio, I);
      Dice(I, Tr('provo una soluzione, può volerci qualche minuto'), Tr('Preparo un ambiente Windows solo per questo programma, con il Wine più recente. Può volerci qualche minuto.'));
      Stacca;
      NuovoWine(I, WineRimedio);
      Dice(I, Tr('riprovo...'), Tr('Riapro il programma con il Wine più recente e guardo se adesso parte.'));
      Result := ProvaUna(I, sec, ATerminale, altro);
      if Result then
      begin
        Tieni;
        Messaggio := Messaggio + Tr(' Rimedio usato: una versione più recente di Wine.');
      end;
    except
      { Senza rete o senza spazio restano gli altri rimedi. }
      on E: EStop do
      begin
        if Annullato then raise;
        Dettaglio(E.Message);
      end;
    end;
  finally
    if not Result and (FPrefix <> Comune) then
    begin
      Esegui('timeout', ['10', 'wineserver', '-k']);
      EliminaPerSempre(Privato);
      UsaPrefisso(Comune);
      FExe := exe; FCartella := cart;
      ScriviLancio;
    end;
  end;
end;

{ Apre il programma per una ventina di secondi, anche con i messaggi che mostra
  all'utente, e ne riassume gli errori per l'IA. }
function TMotore.ErroriDaVivo: string;
var p: TProcess; k, da: Integer;
begin
  ScriviLancio;
  da := Length(LeggiTutto(FLog));
  p := TProcess.Create(nil);
  try
    p.Executable := '/bin/sh';
    p.Parameters.Add('-c');
    p.Parameters.Add('WINEDEBUG=+msgbox exec "$0" >>' + Quota(FLog) + ' 2>&1 </dev/null');
    p.Parameters.Add(FDir + '/avvia.sh');
    p.Execute;
    for k := 1 to 40 do
    begin
      Sleep(500);
      if Annullato then raise EStop.Create(Tr('Interrotto.'));
      if not p.Running and (k > 6) then Break;
    end;
  finally
    p.Free;
  end;
  ChiudiProgramma(IdProg);
  Result := Riassunto(Copy(LeggiTutto(FLog), da + 1, MaxInt));
end;

{ Come si chiama, per l'utente, una ricetta scelta dall'IA. }
function NomeCura(const AId: string): string;
begin
  case AId of
    'd3dx9': Result := Tr('le librerie grafiche dei giochi (DirectX 9)');
    'd3dcompiler_47': Result := Tr('il pezzo di DirectX che prepara gli effetti grafici');
    'dxvk': Result := Tr('una grafica più veloce, che usa la scheda video');
    'vcrun2022': Result := 'Microsoft Visual C++ 2015-2022';
    'msxml3', 'msxml6': Result := Tr('il lettore di file XML di Microsoft');
    'gdiplus': Result := Tr('il disegno delle scritte di Windows');
    'corefonts': Result := Tr('i caratteri originali di Windows');
    'riched20': Result := Tr('le caselle di testo di Windows');
    'quartz': Result := Tr('il lettore audio e video di Windows');
    'xact': Result := Tr('l''audio dei giochi');
    'dotnet48': Result := Tr('il .NET completo di Microsoft');
    'vb6run': Result := Tr('il supporto per Visual Basic 6');
    'ie8': Result := Tr('le pagine web di Internet Explorer 8');
  else
    Result := AId;
  end;
end;

{ Ultima possibilita'. Il programma riceve una copia sua dell'ambiente, cosi' le
  cure forti non toccano gli altri; se non servono, la copia si butta. }
function TMotore.CuraIA(I: Integer; ATerminale: Boolean): Boolean;
var fatte, cura, reg, altro, exe, cart: string; giro: Integer; propria: Boolean;
begin
  Result := False;
  propria := FPrefix <> Comune;
  if propria and not AccessPronto then Exit;       // ne ha gia' uno suo
  fatte := ' ';
  exe := FExe; cart := FCartella;
  try
    for giro := 1 to 3 do
    begin
      { Un avvio con i messaggi che il programma mostra all'utente. }
      Dice(I, Tr('cerco una soluzione...'), Tr('Apro il programma e leggo gli errori che lascia, per capire che cosa gli manca.'));
      reg := ErroriDaVivo;
      if FErroriOCX <> '' then
        reg := reg + LineEnding + 'OCX registration failures:' + LineEnding + FErroriOCX;
      cura := Certa(reg, fatte);
      if cura = '' then
      begin
        if not PreparaIA(I) then Break;
        Dice(I, Tr('cerco una soluzione...'), Tr('L''IA legge gli errori per capire quale pezzo manca. Lavora su questo computer: può metterci qualche minuto.'));
        cura := ChiediIA(reg, fatte);
      end;
      if cura = '' then Break;
      fatte := fatte + cura + ' ';
      if giro = 1 then
      begin
        if not propria then Stacca;
        LibrerieVere;
      end;
      Dice(I, Tr('provo una soluzione, può volerci qualche minuto'),
        Tr('Aggiungo ') + NomeCura(cura) + Tr('. Può volerci qualche minuto.'));
      PrendiRicette(I);
      if MettiRicetta(cura) <> 0 then Continue;
      if FErroriOCX <> '' then RegistraOCX;
      Dice(I, Tr('riprovo...'), Tr('L''ho aggiunto: riapro il programma e guardo se adesso parte.'));
      if ProvaUna(I, 40, ATerminale, altro) then
      begin
        ScriviIni('programma', 'cura', Trim(fatte));
        if not propria then Tieni;
        Exit(True);
      end;
    end;
  finally
    if not Result and not propria and (FPrefix <> Comune) then
    begin
      Esegui('timeout', ['10', 'wineserver', '-k']);
      EliminaPerSempre(Privato);
      UsaPrefisso(Comune);
      FExe := exe; FCartella := cart;
      ScriviLancio;
    end;
  end;
end;

function TMotore.Fase: string;
var p: TPasso;
begin
  Result := '';
  for p in Passi do
    if p.Stato = stInCorso then
    begin
      if p.Spiega <> '' then Result := p.Spiega
      else case p.Tipo of
        tpWine: if FBase = '' then Result := Tr('Installo Wine, che fa funzionare i programmi Windows su questo computer: serve la tua password.')
          else Result := Tr('Prendo Wine, che fa funzionare i programmi Windows su questo computer. Succede solo la prima volta.');
        tpAmbiente: if p.Testo = Tr('Uso l''ambiente Windows già pronto') then
            Result := Tr('Uso l''ambiente Windows già pronto, lo stesso degli altri tuoi programmi.')
          else Result := Tr('Creo l''ambiente dove vivranno i tuoi programmi Windows, con le sue cartelle e i suoi caratteri. Succede solo la prima volta.');
        tpCopia: Result := Tr('Faccio una copia del programma e lavoro su quella: il file che mi hai dato non cambia.');
        tpRete: Result := Tr('Collego la cartella di rete dove si trova il programma.');
        tpComponente, tpRicetta, tpAccess, tpNetVero: Result := Tr('Aggiungo un pezzo di Windows che serve a questo programma.');
        tpInstalla: Result := Tr('È partita l''installazione del programma: rispondi alle sue finestre. Quando finisce, continuo io.');
        tpProva: Result := Tr('Apro il programma e guardo se la sua finestra resta aperta. La prima volta può metterci un po''.');
        tpValuta: Result := UpperCase(Copy(p.Nota, 1, 1)) + Copy(p.Nota, 2, MaxInt);
        tpMenu: Result := {$IFDEF DARWIN}Tr('Aggiungo il programma all''elenco dei tuoi programmi, con la sua icona.'){$ELSE}Tr('Aggiungo il programma al menu delle applicazioni, con la sua icona.'){$ENDIF};
        tpLinux: if Linux.Modo <> mWeb then
            Result := Tr('Installo la versione per Linux, fatta apposta per questo sistema: può volerci qualche minuto.')
          else Result := Tr('Aggiungo il sito al menu delle applicazioni, come se fosse un programma.');
      end;
      if StartsStr(Tr('scarico...'), p.Nota) then
        Result := Result + ' ' + UpperCase(Copy(p.Nota, 1, 1)) + Copy(p.Nota, 2, MaxInt) + '.';
    end;
end;

{ Programma appena installato e soluzione gia' nota: si applica subito. }
function TMotore.UsaRicettaProgramma: Boolean;
var n: Integer;
begin
  Result := False;
  n := RicettaProgramma(FExe);
  if (n < 0) or not RicetteProgrammi[n].Subito then Exit;
  { Se non si riesce a metterla, il programma si installa lo stesso. }
  with RicetteProgrammi[n] do
  try
    case Tipo of
      trDesktop: MettiDesktop;
      trRegistro: if Rimedio(IfThen(A <> '', '\' + A), B, C) <> 0 then Exit;
      else Exit;
    end;
    Limite := AvvisoDi(RicetteProgrammi[n]);
  except
    on E: EStop do
    begin
      if Annullato then raise;
      Dettaglio(E.Message);
      ScriviIni('programma', 'ricetta', '');
      Exit;
    end;
  end;
  ScriviIni('programma', 'ricetta', NomeRimedio(RicetteProgrammi[n]));
  Result := True;
end;

procedure TMotore.TogliRicettaProgramma;
begin
  with RicetteProgrammi[RicettaProgramma(FExe)] do
    if Tipo = trDesktop then Rimedio('\Explorer', 'Desktop', '')
    else Rimedio(IfThen(A <> '', '\' + A), B, '');
  Limite := '';
  ScriviIni('programma', 'ricetta', '');
end;

{ Il rimedio che si sa giusto non si scarta da soli: se il programma non si
  apre lo si dice, e decide l'utente. }
function TMotore.ProvaRicetta(I: Integer; ATerminale: Boolean; out AMotivo: string): Boolean;
begin
  repeat
    Result := ProvaScheda(I, 90, ATerminale, AMotivo);
    if Result or not Assigned(NonAperto) then Exit;
    Dice(I, Tr('il programma non si è aperto.'), Tr('Il programma non si è aperto: scegli tu se riprovare.'));
    case NonAperto() of
      mgNo: Exit;
      mgBasta: raise EStop.Create(Tr('Interrotto.'));
    end;
    Dice(I, Tr('riapro il programma...'), Tr('Riapro il programma e guardo se la sua finestra resta aperta.'));
  until False;
end;

procedure TMotore.Prova(I: Integer);
var terminale, ricetta: Boolean; an: TAnalisi; d, tit, motivo, altro, exe, cart: string; w: Integer;

  function Con(const ANota, ASpiega, ADetto: string): Boolean;
  begin
    Dice(I, ANota, ASpiega);
    Result := ProvaUna(I, 40, terminale, altro);
    if Result then Messaggio := Messaggio + ' ' + ADetto;
  end;

begin
  terminale := FA.Terminale;
  FPesante := FA.Pesante or (FBase = WineGiochi);
  if FA.Genere <> gPortatile then
  begin
    { Il programma installato puo' avere esigenze diverse dal suo setup. }
    an := TAnalisi.Create;
    try
      an.Leggi(FExe);
      terminale := an.Terminale;
      FPesante := an.Pesante or (FBase = WineGiochi);
      if an.Bit > 0 then FA.Bit := an.Bit;
      if an.DotNetFramework and not MonoDiSistema(VersioneDi(FPrefix)) then InstallaComponente(cMono, I);
      if an.DotNetModerno <> '' then
      begin
        FA.DotNetModerno := an.DotNetModerno;
        FA.DotNetDesktop := an.DotNetDesktop;
        InstallaComponente(cNet, I);
      end;
      if an.Access then PreparaAccess(I);
      if an.DotNetVero then PreparaNetVero(I);
      for d in an.Librerie do
        if Comp4(d) >= 0 then InstallaComponente(Comp4(d), I)
        else if (RicettaPer(d, FA.Bit) >= 0) and not FileExists(LibrerieWine(FA.Bit, VersioneDi(FPrefix)) + d) then
          UsaRicetta(RicettaPer(d, FA.Bit), I);
    finally
      an.Free;
    end;
    ScriviLancio;
  end;
  ricetta := UsaRicettaProgramma;
  if FA.Genere <> gPortatile then
  begin
    { Molti setup finiscono aprendo il programma: non va aperto due volte. }
    for w := 1 to 8 do
    begin
      if FinestraDi(IdProg, tit, ExtractFileName(FExe)) = efAperta then
      begin
        if ricetta then Break;
        { Dalla prossima volta: se va male, ci pensa avvia.sh. }
        if FPesante and NvidiaPronta then
        begin
          FNvidia := True;
          ScriviLancio;
        end;
        Messaggio := Tr('Si è aperto') + IfThen(tit <> '', Tr(': «') + tit + Tr('»'), '') + '.';
        if FErroriOCX <> '' then
        begin
          ChiudiProgramma(IdProg);
          CuraIA(I, terminale);
        end;
        Exit;
      end;
      Sleep(500);
    end;
  end;

  { Quello aperto dal setup non ha ancora la ricetta: si chiude e si riapre. }
  if ricetta then ChiudiProgramma(IdProg);
  Dice(I, Tr('in avvio...'), Tr('Apro il programma e guardo se la sua finestra resta aperta. La prima volta può metterci un po''.'));
  {$IFDEF DARWIN}
  w := RicettaProgramma(FExe);
  if (w >= 0) and RicetteProgrammi[w].Subito and (RicetteProgrammi[w].Tipo = trWine) then
  begin
    ChiudiProgramma(IdProg);
    if WinePiuNuovo(I, terminale) then
    begin
      ScriviIni('programma', 'exe', FExe);
      ScriviIni('programma', 'ricetta', NomeRimedio(RicetteProgrammi[w]));
      Exit;
    end;
  end;
  {$ENDIF}
  if ricetta then
  begin
    if ProvaRicetta(I, terminale, motivo) then
    begin
      if FErroriOCX <> '' then CuraIA(I, terminale);
      Exit;
    end;
    TogliRicettaProgramma;
  end;
  if ProvaScheda(I, 90, terminale, motivo) then
  begin
    if FErroriOCX <> '' then CuraIA(I, terminale);
    Exit;
  end;

  { Wine dice quale pezzo ha cercato: se e' il motore di Access, lo aggiungo. }
  if not AccessPronto and (FA.Bit = 32) and
    ((Pos('{00000100-0000-0010-8000-00aa006d2ea4}', LowerCase(LeggiTutto(FLog))) > 0) or
     (Pos('{dee35070-506b-11cf-b1aa-00aa00b8de95}', LowerCase(LeggiTutto(FLog))) > 0)) then
  begin
    PreparaAccess(I);
    Dice(I, Tr('riprovo...'), Tr('L''ho aggiunto: riapro il programma e guardo se adesso parte.'));
    if ProvaUna(I, 90, terminale, motivo) then Exit;
  end;

  { --- Rimedi, uno alla volta. Quello che non serve viene tolto. --- }
  if FCopia = cpVicini then
  begin
    exe := FExe; cart := FCartella;
    FExe := FA.FilePath;
    FCartella := ExtractFilePath(FExe);
    if Con(Tr('provo dalla sua cartella...'),
      Tr('Da solo non si apre: lo provo nella sua cartella, dove ci sono gli altri suoi file.'),
      Tr('Usa altri file della sua cartella: non spostarla.')) then Exit;
    FExe := exe; FCartella := cart;
  end;
  Dettaglio(motivo);
  { Un file mancante non si inventa: gli altri rimedi non servirebbero. }
  if motivo[1] = '!' then raise EStop.Create(Copy(motivo, 2, MaxInt));

  Rimedio('', 'Version', 'win7');
  if Con(Tr('provo come su Windows 7...'),
      Tr('Non si è ancora aperto. Gli faccio credere di essere su Windows 7: a certi programmi basta questo.'),
      Tr('Rimedio usato: crede di essere su Windows 7.')) then Exit;
  Rimedio('', 'Version', 'winxp64');
  if Con(Tr('provo come su Windows XP...'),
      Tr('Con Windows 7 non è bastato: provo con Windows XP, adatto ai programmi più vecchi.'),
      Tr('Rimedio usato: crede di essere su Windows XP.')) then Exit;
  Rimedio('', 'Version', '');

  Rimedio('\Direct3D', 'renderer', 'gdi');
  if Con(Tr('provo con una grafica più semplice...'),
      Tr('Provo una grafica più semplice, senza scheda video: aiuta quando la finestra non riesce a comparire.'),
      Tr('Rimedio usato: grafica semplificata.')) then Exit;
  Rimedio('\Direct3D', 'renderer', '');

  if not CompPronto(0) then
  begin
    Nota(I, Tr('aggiungo ') + Tr(Comp[0].Nome) + '...');
    InstallaComponente(0, I);
    if Con(Tr('riprovo...'), Tr('L''ho aggiunto: riapro il programma e guardo se adesso parte.'),
      Tr('Rimedio usato: ') + Tr(Comp[0].Nome) + '.') then Exit;
  end;
  if WinePiuNuovo(I, terminale) then Exit;
  if CuraIA(I, terminale) then Exit;
  ScriviLancio;
  if FDice <> '' then
    raise EStop.Create(Tr('Il programma si ferma con questo messaggio: «') + Copy(FDice, 1, 240) + Tr('»'));
  raise EStop.Create(Tr('Non sono riuscito a far funzionare questo programma.'));
end;

procedure TMotore.IconaPng;
begin
  IcoInPng(FDir + '/icona.ico', FDir + '/icona.png');
end;

procedure TMotore.MettiNelMenu;
var ico: string;
begin
  ico := 'wine';
  if EstraiIcona(FExe, FDir + '/icona.ico') or
    ((FA.Genere = gInstaller) and EstraiIcona(FA.FilePath, FDir + '/icona.ico')) then
  begin
    DeleteFile(FDir + '/icona.png');
    TThread.Synchronize(nil, @IconaPng);   // la grafica va fatta nel thread principale
    if FileExists(FDir + '/icona.png') then ico := FDir + '/icona.png';
  end;
  {$IFDEF DARWIN}
  if CreaApp(FDir, FA.Nome, ico, FExe,
    VersioneLetta(LeggiIni(FDir + '/travaso.ini', 'programma', 'wine'))) then ScriviIni('programma', 'app', '1');
  {$ELSE}
  VoceMenu(IdMenu(FDir), FA.Nome, FDir + '/avvia.sh', ico,
    LowerCase(ExtractFileName(FExe)), FA.Terminale and (FA.Genere = gPortatile));
  {$ENDIF}
  ScriviIni('programma', 'nome', FA.Nome);
end;

{ --- AppImage --- }

{ Senza unsquashfs il nome vero si legge solo avviando l'estrazione, quindi da
  una copia: l'originale puo' non avere il permesso di esecuzione. }
procedure TMotore.NomeApp;
var d: string; o: AnsiString;
begin
  d := NomeTemporaneo;
  ForceDirectories(d);
  if RunCommand('cp', ['--reflink=auto', '--', FA.FilePath, d + '/programma.AppImage'], o) then
  begin
    fpChmod(d + '/programma.AppImage', &700);
    FApp := LeggiAppImage(d + '/programma.AppImage', d, True);
    if FApp.HaVoce then FA.Nome := FApp.Nome;
  end;
  TogliTemporanea(d);
end;

procedure TMotore.CopiaApp;
var tit, tmp: string;
begin
  if FinestraDi(IdProg, tit) <> efNessuna then
    raise EStop.Create(Tr('«') + FA.Nome + Tr('» è aperto. Chiudilo, poi riprova.'));
  FExe := FDir + '/programma.AppImage';
  tmp := FExe + '.nuovo';
  if Esegui('cp', ['--reflink=auto', '--', FA.FilePath, tmp]) <> 0 then
  begin
    DeleteFile(tmp);
    raise EStop.Create(Tr('Non riesco a copiare il programma: forse manca spazio sul disco.'));
  end;
  fpChmod(tmp, &755);
  { La versione vecchia si tiene finche' la nuova non si e' aperta. }
  if FileExists(FExe) then fpRename(FExe, FDir + '/precedente.AppImage');
  fpRename(tmp, FExe);
  ScriviIni('programma', 'tipo', 'appimage');
  FApp := LeggiAppImage(FExe, FDir + '/dati', True);
  if FApp.Nome = 'programma' then FApp.Nome := FA.Nome;
  FA.Nome := FApp.Nome;
end;

procedure TMotore.LancioApp(AEstrai: Boolean);
var s, a: string;
begin
  { DESKTOPINTEGRATION: al menu pensa gia' Travaso, il programma non chieda. }
  s := '#!/bin/sh'#10'export TRAVASO_ID=' + Quota(IdProg) + ' DESKTOPINTEGRATION=1'#10;
  { Senza FUSE il programma si apre lo stesso, solo un po' piu' piano. }
  if AEstrai then s := s + 'export APPIMAGE_EXTRACT_AND_RUN=1'#10;
  s := s + 'exec ' + Quota(FExe);
  for a in SplitString(FApp.Argomenti, ' ') do if a <> '' then s := s + ' ' + Quota(a);
  ScriviTutto(FDir + '/avvia.sh', s + ' "$@"'#10);
  fpChmod(FDir + '/avvia.sh', &755);
end;

procedure TMotore.ProvaApp(I: Integer);
var p: TProcess; giro, k, da: Integer; e: TEsitoFinestra; tit, reg: string; bene: Boolean;

  function Ripristina: Boolean;
  begin
    Result := FileExists(FDir + '/precedente.AppImage');
    if not Result then Exit;
    DeleteFile(FExe);
    fpRename(FDir + '/precedente.AppImage', FExe);
  end;

  procedure SeAnnullato;
  begin
    if not Annullato then Exit;
    ChiudiProgramma(IdProg);
    Ripristina;
    raise EStop.Create(Tr('Interrotto.'));
  end;

begin
  bene := False;
  for giro := 0 to 1 do
  begin
    LancioApp(giro = 1);
    if FApp.Terminale then Exit;            // non ha una finestra da controllare
    da := Length(LeggiTutto(FLog));
    p := TProcess.Create(nil);
    try
      p.Executable := '/bin/sh';
      p.Parameters.Add('-c');
      p.Parameters.Add('exec "$0" >>' + Quota(FLog) + ' 2>&1 </dev/null');
      p.Parameters.Add(FDir + '/avvia.sh');
      p.Execute;
      for k := 1 to 80 do
      begin
        Sleep(500);
        SeAnnullato;
        e := FinestraDi(IdProg, tit);
        if (e = efAperta) or not p.Running then Break;
      end;
      if e = efAperta then
      begin
        for k := 1 to 6 do
        begin
          Sleep(500);
          SeAnnullato;
        end;
        e := FinestraDi(IdProg, tit);
      end;
      { Ancora vivo senza finestre visibili: sta nella barra, o usa Wayland. }
      bene := (e = efAperta) or p.Running;
    finally
      p.Free;
    end;
    if bene then Break;
    ChiudiProgramma(IdProg);
    reg := LowerCase(Copy(LeggiTutto(FLog), da + 1, MaxInt));
    if Pos('fuse', reg) = 0 then Break;
  end;
  if not bene then
  begin
    { Torna la versione di prima, se c'era. }
    if Ripristina then
      raise EStop.Create(Tr('La versione nuova non parte: ho lasciato quella di prima.'));
    if not FApp.HaVoce then
      raise EStop.Create(Tr('Questo programma si usa dal terminale: non ha una finestra da aprire.'));
    raise EStop.Create(Tr('Non sono riuscito a far funzionare questo programma.'));
  end;
  Messaggio := Tr('Si è aperto') + IfThen(tit <> '', Tr(': «') + tit + Tr('»'), '') + '.';
end;

procedure TMotore.SvgInPng;
begin
  if not ImmagineInPng(FImmagine, FDir + '/icona.png') then DeleteFile(FDir + '/icona.png');
end;

procedure TMotore.MenuApp;
var ico: string;
begin
  ico := 'application-x-executable';
  if FApp.Icona <> '' then
  begin
    FImmagine := FApp.Icona;
    TThread.Synchronize(nil, @SvgInPng);
    if FileExists(FDir + '/icona.png') then ico := FDir + '/icona.png';
  end;
  VoceMenuApp(IdMenu(FDir), FA.Nome + ' (AppImage)', FDir + '/avvia.sh', ico, FApp.Classe, FApp.Commento,
    FApp.Categorie, FApp.Mime, FApp.Terminale);
  Esegui('rm', ['-rf', '--one-file-system', '--', FDir + '/dati']);
  if FileExists(FDir + '/precedente.AppImage') then FileNelCestino(FDir + '/precedente.AppImage');
  ScriviIni('programma', 'nome', FA.Nome);
end;

{ --- Versione per Linux --- }

procedure TMotore.MettiFlatpak;
var amb: string;
begin
  amb := Ambito;
  if amb = '--user' then
    Esegui('flatpak', ['remote-add', '--user', '--if-not-exists', 'flathub',
      'https://dl.flathub.org/repo/flathub.flatpakrepo']);
  if Esegui('flatpak', ['install', amb, '-y', '--noninteractive', 'flathub', Linux.Id]) <> 0 then
    if Esegui('flatpak', ['info', amb, Linux.Id]) <> 0 then
      raise EStop.Create(Tr('Non riesco a installare la versione per Linux. Controlla la connessione, poi riprova.'));
  FA.Nome := Linux.Nome;
  ScriviIni('programma', 'nome', FA.Nome);
  ScriviIni('programma', 'flatpak', Linux.Id);
  ScriviIni('programma', 'tipo', 'flatpak');
  { Se si riprova dopo un errore, la voce di Windows non deve restare. }
  ScriviTutto(FDir + '/avvia.sh', '#!/bin/sh'#10'export TRAVASO_ID=' + Quota(IdProg) +
    #10'exec flatpak run ' + amb + ' ' + Quota(Linux.Id) + ' "$@"'#10);
  fpChmod(FDir + '/avvia.sh', &755);
  if Linux.Icona <> '' then ScriviTutto(FDir + '/icona.png', LeggiTutto(Linux.Icona));
end;

procedure TMotore.MettiPacchetto;
var r: Integer; f, s, e, che: string;
begin
  che := Linux.Id;
  if Linux.Modo = mFile then che := Linux.Url;
  { --no-remove: se per metterlo bisognasse togliere altro, si rinuncia. Le
    impostazioni cambiate dall'utente restano le sue. }
  r := Esegui('pkexec', ['env', 'DEBIAN_FRONTEND=noninteractive', 'apt-get', 'install', '-y',
    '-o', 'Dpkg::Options::=--force-confdef', '-o', 'Dpkg::Options::=--force-confold',
    '--no-remove', '--', che]);
  if (r = 126) or (r = 127) then
    raise EStop.Create(Tr('Senza la password del computer non posso installarlo.'));
  {$IFNDEF DARWIN}
  f := VoceSistema(Linux.Voce, True);
  if (r = 0) and ((f = '') or (Linux.Modo = mFile)) then f := VoceDelPacchetto(Linux.Id);
  {$ELSE}
  f := VoceSistema(Linux.Voce);
  {$ENDIF}
  if (r <> 0) and (Linux.Modo = mFile) then
    raise EStop.Create(Tr('L''installazione del .deb non è riuscita. Nei Dettagli c''è il motivo.'));
  if (r = 0) and (f = '') then
  begin
    { Senza voce di menu non c'e' niente da aprire: resta nell'elenco, per
      poterlo disinstallare. }
    FA.Nome := Linux.Nome;
    ScriviIni('programma', 'nome', FA.Nome);
    ScriviIni('programma', 'pacchetto', Linux.Id);
    ScriviIni('programma', 'tipo', 'pacchetto');
    DeleteFile(FDir + '/avvia.sh');
    Exit;
  end;
  if (r <> 0) or (f = '') then
    raise EStop.Create(Tr('Non riesco a installare la versione per Linux. Controlla la connessione, poi riprova.'));
  if (Linux.Modo = mFile) and (Linux.Icona <> '') then
  begin
    FImmagine := Linux.Icona;
    TThread.Synchronize(nil, @SvgInPng);
  end;
  e := '';
  for s in SplitString(LeggiTutto(f), #10) do
    if StartsStr('Exec=', s) then begin e := Trim(Copy(s, 6, MaxInt)); Break; end;
  { Via i segnaposto dei file (%U, %f...): qui si apre senza niente. }
  r := Pos('%', e);
  while r > 0 do
  begin
    if Copy(e, r, 2) = '%%' then Delete(e, r, 1) else Delete(e, r, 2);
    r := PosEx('%', e, r + Ord(Copy(e, r, 1) = '%'));
  end;
  if Trim(e) = '' then raise EStop.Create(Tr('La versione per Linux è installata, ma non si apre.'));
  FA.Nome := Linux.Nome;
  ScriviIni('programma', 'nome', FA.Nome);
  ScriviIni('programma', 'pacchetto', Linux.Id);
  ScriviIni('programma', 'tipo', 'pacchetto');
  ScriviTutto(FDir + '/avvia.sh', '#!/bin/sh'#10'export TRAVASO_ID=' + Quota(IdProg) +
    #10'exec ' + Trim(e) + ' "$@"'#10);
  fpChmod(FDir + '/avvia.sh', &755);
end;

procedure TMotore.MettiSito;
var b, r, ico: string;
begin
  FA.Nome := Linux.Nome;
  ScriviIni('programma', 'nome', FA.Nome);
  b := BrowserApp;
  { Una finestra tutta sua, con un accesso separato da quello del browser. }
  if b <> '' then
    r := 'exec ' + Quota(b) + ' ' + Quota('--app=' + Linux.Url) + ' ' +
      Quota('--user-data-dir=' + FDir + '/profilo') + ' --no-first-run --no-default-browser-check ' +
      Quota('--class=' + IdMenu(FDir))
  else
    r := 'exec xdg-open ' + Quota(Linux.Url);
  ScriviTutto(FDir + '/avvia.sh', '#!/bin/sh'#10'export TRAVASO_ID=' + Quota(IdProg) + #10 + r + #10);
  fpChmod(FDir + '/avvia.sh', &755);
  ScriviIni('programma', 'tipo', 'sito');
  ico := 'applications-internet';
  FImmagine := FDir + '/icona.ico';
  if EstraiIcona(FA.FilePath, FImmagine) then TThread.Synchronize(nil, @IconaPng);
  if FileExists(FDir + '/icona.png') then ico := FDir + '/icona.png';
  VoceMenuApp(IdMenu(FDir), FA.Nome, FDir + '/avvia.sh', ico, IdMenu(FDir),
    Tr('Preparato con Travaso'), 'Network;', '', False);
end;

procedure TMotore.ProvaLinux;
var p: TProcess; k: Integer;
begin
  if not FileExists(FDir + '/avvia.sh') then
  begin
    Messaggio := Tr('È installato. Non ha una voce di menu: si usa dal terminale, o serve ad altri programmi.');
    Exit;
  end;
  p := TProcess.Create(nil);
  try
    p.Executable := '/bin/sh';
    p.Parameters.Add('-c');
    p.Parameters.Add('exec "$0" >>' + Quota(FLog) + ' 2>&1 </dev/null');
    p.Parameters.Add(FDir + '/avvia.sh');
    p.Execute;
    for k := 1 to 12 do
    begin
      Sleep(500);
      if Annullato then raise EStop.Create(Tr('Interrotto.'));
      if not p.Running then Break;
    end;
    if not p.Running and (p.ExitStatus <> 0) then
      raise EStop.Create(Tr('La versione per Linux è installata, ma non si apre.'));
  finally
    p.Free;
  end;
  Messaggio := Tr('Si è aperto.');
end;

{ --- Valuta Malfunzionamenti --- }

type
  TRimedioSintomo = record
    Sintomi: set of TSintomo;
    Tipo: TTipoRimedio;
    Testo: string;               // si vede solo nei Dettagli
    A, B, C: string;             // trRegistro: chiave, voce, valore; trWinetricks: ricetta
    Mac: Boolean;                // vale anche li'
  end;

const
  RimediNoti: array[0..29] of TRimedioSintomo = (
    { La prima. Se il programma la usa gia', il rimedio e' farne a meno. }
    (Sintomi: [siLento, siNero]; Tipo: trNvidia; Testo: 'Scheda video NVIDIA'; A: ''; B: ''; C: ''; Mac: False),
    (Sintomi: [siCaratteri]; Tipo: trCaratteri; Testo: 'Caratteri semplici al posto di quelli del sistema';
     A: ''; B: ''; C: ''; Mac: True),
    (Sintomi: [siCaratteri]; Tipo: trWinetricks; Testo: 'Caratteri originali di Windows'; A: 'corefonts'; B: ''; C: ''; Mac: True),
    (Sintomi: [siCaratteri]; Tipo: trWinetricks; Testo: 'Caselle di testo di Windows'; A: 'riched20'; B: ''; C: ''; Mac: True),
    (Sintomi: [siCaratteri]; Tipo: trWinetricks; Testo: 'Disegno delle scritte di Windows (GDI+)'; A: 'gdiplus'; B: ''; C: ''; Mac: True),
    (Sintomi: [siNero, siLento]; Tipo: trDxvk; Testo: 'Grafica veloce con la scheda video (DXVK)'; A: ''; B: ''; C: ''; Mac: True),
    (Sintomi: [siNero]; Tipo: trRegistro; Testo: 'Grafica Vulkan di Wine'; A: 'Direct3D'; B: 'renderer'; C: 'vulkan'; Mac: False),
    (Sintomi: [siNero, siLento]; Tipo: trRegistro; Testo: 'Grafica semplificata, senza scheda video'; A: 'Direct3D'; B: 'renderer'; C: 'gdi'; Mac: True),
    { Provato con CapCut: fuori di qui l'anteprima resta coperta di nero. }
    (Sintomi: [siNero]; Tipo: trDesktop; Testo: 'Finestra a parte, con un desktop tutto suo'; A: ''; B: ''; C: ''; Mac: False),
    (Sintomi: [siMuto]; Tipo: trRegistro; Testo: 'Audio diretto (ALSA)'; A: 'Drivers'; B: 'Audio'; C: 'alsa'; Mac: False),
    (Sintomi: [siMuto]; Tipo: trRegistro; Testo: 'Audio del desktop (PulseAudio)'; A: 'Drivers'; B: 'Audio'; C: 'pulse'; Mac: False),
    (Sintomi: [siMuto]; Tipo: trWinetricks; Testo: 'Audio dei giochi (XACT)'; A: 'xact'; B: ''; C: ''; Mac: True),
    (Sintomi: [siMuto]; Tipo: trWinetricks; Testo: 'Lettori audio e video (LAV Filters)'; A: 'lavfilters'; B: ''; C: ''; Mac: True),
    (Sintomi: [siAltro]; Tipo: trIA; Testo: 'Soluzione cercata dall''assistente'; A: ''; B: ''; C: ''; Mac: False),
    (Sintomi: [siNero, siMuto, siCaratteri, siLento, siAltro]; Tipo: trWine; Testo: 'Una versione più recente di Wine'; A: ''; B: ''; C: ''; Mac: True),
    (Sintomi: [siLento, siAltro]; Tipo: trRegistro; Testo: 'Si comporta come su Windows 7'; A: ''; B: 'Version'; C: 'win7'; Mac: True),
    { Il Wine dei giochi serve anche a certi programmi normali. Se e' gia'
      scaricato, PianificaRimedi lo mette fra i primi. }
    (Sintomi: [siNero, siMuto, siCaratteri, siLento, siAltro]; Tipo: trProton; Testo: 'Proton, il Wine fatto per i giochi'; A: ''; B: ''; C: ''; Mac: False),
    { Per ultima, quando gli altri non sono serviti: puo' chiedere di scaricare 2,5 GB. }
    (Sintomi: [siNero, siMuto, siCaratteri, siLento]; Tipo: trIA; Testo: 'Soluzione cercata dall''assistente'; A: ''; B: ''; C: ''; Mac: False),
    { Solo se lo dice una ricetta o chi ha gia' avuto quel difetto. }
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Librerie di Visual C++ 6'; A: 'mfc42'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Supporto per Visual Basic 6'; A: 'vb6run'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Il .NET completo di Microsoft'; A: 'dotnet48'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Microsoft Visual C++ 2013'; A: 'vcrun2013'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Microsoft Visual C++ 2015-2022'; A: 'vcrun2022'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Lettore di file XML di Microsoft (3)'; A: 'msxml3'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Lettore di file XML di Microsoft (6)'; A: 'msxml6'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Effetti grafici di DirectX'; A: 'd3dcompiler_47'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Pulsanti ed elenchi di Windows'; A: 'comctl32'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Lettore XML leggero di Windows'; A: 'xmllite'; B: ''; C: ''; Mac: True),
    (Sintomi: []; Tipo: trWinetricks; Testo: 'Aggiornamenti a pezzi di Windows'; A: 'mspatcha'; B: ''; C: ''; Mac: True),
    { Che cosa ha funzionato per altri: ne prova fino a tre, uno alla volta. }
    (Sintomi: [siNero, siMuto, siCaratteri, siLento, siAltro]; Tipo: trWeb; Testo: 'Soluzioni trovate sul web da altri utenti'; A: ''; B: ''; C: ''; Mac: False));

  {$IFDEF DARWIN}
  { Le versioni nuove di DXVK vogliono funzioni che il Mac non ha. }
  DxvkUrl = 'https://github.com/Gcenx/DXVK-macOS/releases/download/v1.10.3-20230507-repack/' +
    'dxvk-macOS-async-v1.10.3-20230507-repack.tar.gz';
  DxvkImpronta = 'acd1520ad105d8ef124a09c8e11a259a5dc8bdc565ad18e0e52693f9807b2477';
  {$ELSE}
  DxvkUrl = 'https://github.com/doitsujin/dxvk/releases/download/v3.2.1/dxvk-3.2.1.tar.gz';
  DxvkImpronta = '18798917339c189a6b310f7f72a52fb85bbffc3b2c947b7934b5d271e522405c';
  {$ENDIF}

{ Il rimedio K e' quello della ricetta di questo programma? }
function TMotore.DiRicetta(K: Integer): Boolean;
var n: Integer;
begin
  n := RicettaProgramma(FExe);
  Result := (n >= 0) and (RimediNoti[K].Tipo = RicetteProgrammi[n].Tipo) and (RimediNoti[K].A = RicetteProgrammi[n].A) and
    (RimediNoti[K].B = RicetteProgrammi[n].B) and (RimediNoti[K].C = RicetteProgrammi[n].C);
end;

{ La riga di RimediNoti con quel nome nei file delle ricette, o -1. }
function RigaRimedio(const R: TRicettaProgramma): Integer;
begin
  for Result := 0 to High(RimediNoti) do
    if (RimediNoti[Result].Tipo = R.Tipo) and (RimediNoti[Result].A = R.A) and (RimediNoti[Result].B = R.B) and
      (RimediNoti[Result].C = R.C) then Exit;
  Result := -1;
end;

function RigaDiNome(const ANome: string): Integer;
var n: TNomeRimedio; r: TRicettaProgramma;
begin
  Result := -1;
  for n in NomiRimedi do
    if n.Nome = ANome then
    begin
      r := Default(TRicettaProgramma);
      r.Tipo := n.Tipo; r.A := n.A; r.B := n.B; r.C := n.C;
      Exit(RigaRimedio(r));
    end;
end;

{ Il contrario: come si scrive nei file, o ''. }
function NomeDiRiga(K: Integer): string;
var n: TNomeRimedio;
begin
  Result := '';
  for n in NomiRimedi do if RigaDiNome(n.Nome) = K then Exit(n.Nome);
end;

function TMotore.Adatto(K: Integer; ASintomo: TSintomo): Boolean;
begin
  {$IFDEF DARWIN} if not RimediNoti[K].Mac then Exit(False); {$ENDIF}
  { Proton ha gia' la sua grafica veloce, e un altro Wine non lo sostituisce. }
  if (RimediNoti[K].Tipo in [trDxvk, trWine]) and (VersioneDi(FPrefix) = WineGiochi) then Exit(False);
  { Una cartella di rete la vede solo il Wine principale. }
  if RimediNoti[K].Tipo = trProton then
    Exit((VersioneDi(FPrefix) <> WineGiochi) and (FileIni('rete', 'disco', '') = '') and ProtonAdatto);
  if RimediNoti[K].Tipo = trNvidia then Exit(FNvidia or ((ASintomo = siLento) and NvidiaPronta));
  Result := ((RimediNoti[K].Tipo <> trIA) or IAPronta or IAPossibile) and
    ((RimediNoti[K].Tipo <> trWine) or (WineAdatto and (VersioneDi(FPrefix) <> WineRimedio) and
      (FileIni('rete', 'disco', '') = '')));
end;

procedure TMotore.PianificaRimedi(const P: TProgramma; ASintomo: TSintomo);
var k, n: Integer; messa: string; presto: Boolean; messi: set of Byte; note: TIndici; marca: TMarca;

  procedure Metti(K: Integer);
  begin
    if (K in messi) or not Adatto(K, ASintomo) then Exit;
    Include(messi, K);
    if (RimediNoti[K].Tipo = trNvidia) and FNvidia then
      Aggiungi(tpValuta, Tr('Scheda video normale, al posto della NVIDIA'), K)
    else Aggiungi(tpValuta, Tr(RimediNoti[K].Testo), K);
  end;

begin
  Valuta := True;
  SetLength(Passi, 0);
  Avvisi.Clear;
  FDir := P.Dir;
  FLog := FDir + '/travaso.log';
  FExe := P.Exe;
  FArgs := FileIni('programma', 'argomenti', '');
  FCartella := ExtractFilePath(FExe);
  FBase := P.Wine;
  FSintomo := ASintomo;
  FNvidia := ConNvidia(FDir);
  FNvidiaPrima := FNvidia;
  LeggiRete;
  if StartsStr(Privato + '/', FExe) then UsaPrefisso(Privato) else UsaPrefisso(Comune);
  { Se per questo programma la soluzione e' nota, si comincia da li': prima le
    confermate, poi le altre. Quella che c'e' gia' non si riprova. }
  messi := [];
  messa := FileIni('programma', 'ricetta', '');
  if messa = '1' then messa := 'finestra-a-parte';      // scritto dai primi Travaso 0.9.0.1
  k := RigaDiNome(messa);
  if k >= 0 then Include(messi, k);
  if FNvidia then marca := maNvidia else marca := MarcaScheda;
  note := RicettePer(FExe, ASintomo, marca);
  for n in note do
  begin
    k := RigaRimedio(RicetteProgrammi[n]);
    if k >= 0 then Metti(k);
  end;
  { Proton gia' scaricato non costa niente: subito dopo le soluzioni note e la
    scheda NVIDIA. Se no va in fondo, perche' pesa 775 MB. }
  presto := TrovaWine(WineGiochi) <> '';
  for k := 0 to High(RimediNoti) do
  begin
    if not (ASintomo in RimediNoti[k].Sintomi) then Continue;
    if presto and (RimediNoti[k].Tipo <> trNvidia) then
    begin
      presto := False;
      for n := 0 to High(RimediNoti) do if RimediNoti[n].Tipo = trProton then Metti(n);
    end;
    { Sul web solo se manca la ricetta, e se l'utente non ha detto di no. }
    if (RimediNoti[k].Tipo = trWeb) and (not RicercaWeb or (note <> nil) or (NomeDaCercare(P.Nome) = '') or (CercaSulWeb = 'no') or
      (Trova('curl') = '')) then Continue;
    Metti(k);
  end;
end;

{ Una pagina, con due secondi di pausa dalla precedente. Resta da parte un mese. }
function TMotore.PaginaWeb(const AUrl: string): string;
var f, d: string; c: Char; h: QWord; e: TDateTime;
begin
  Result := '';
  { Un numero breve dall'indirizzo, per il nome del file. }
  h := QWord($CBF29CE484222325);
  {$PUSH}{$Q-}{$R-}
  for c in AUrl do h := (h xor Ord(c)) * QWord($100000001B3);
  {$POP}
  d := Cache + 'web/';
  ForceDirectories(d);
  f := d + IntToHex(h, 16) + '.html';
  if FileExists(f) and FileAge(f, e) and (Now - e < 30) then Exit(LeggiTutto(f));
  while GetTickCount64 - FPagina < 2000 do
  begin
    Sleep(100);
    if Annullato then raise EStop.Create(Tr('Interrotto.'));
  end;
  { Niente nome di Travaso o del computer: solo la richiesta. }
  if Esegui('curl', ['-q', '-fsS', '--compressed', '--proto', '=https', '--max-time', '30', '--max-filesize', '4000000',
    '-A', 'ricerca-rimedi-wine/0.1', '-o', f + '.parziale', '--', AUrl]) = 0 then
  begin
    RenameFile(f + '.parziale', f);
    Result := LeggiTutto(f);
  end
  else DeleteFile(f + '.parziale');
  FPagina := GetTickCount64;
end;

{ I rimedi che hanno aiutato altri con questo programma, dal migliore, senza
  quelli gia' provati. }
function TMotore.CercaNelWeb(I: Integer): TMenzioni;
var nome, w: string; tutte: TMenzioni; m: TMenzione; k, j: Integer; gia: Boolean; r: string;
begin
  Result := nil;
  if not RicercaWeb then Exit;
  nome := NomeDaCercare(FA.Nome);
  if CercaSulWeb = '' then
  begin
    if not Assigned(Chiedi) then Exit;
    if Chiedi(Format(Tr('Posso cercare sul web se altri hanno già risolto? Leggo l''archivio pubblico delle segnalazioni di Wine e mando solo il nome del programma: «%s». Mai i messaggi d''errore, le tue cartelle o il tuo nome. Te lo chiedo una volta sola: poi puoi cambiare idea nelle opzioni.'), [nome]),
      Tr('Cerca'), Tr('No, grazie')) then MettiCercaSulWeb('si')
    else MettiCercaSulWeb('no');
  end;
  if CercaSulWeb <> 'si' then Exit;
  FCercato := True;
  Dice(I, Tr('cerco sul web...'), Format(Tr('Cerco «%s» fra le segnalazioni di altri utenti. Leggo poche pagine e senza fretta: ci vuole circa mezzo minuto.'), [nome]));
  w := VersioneDi(FPrefix);
  if w = WineGiochi then w := '11.0';
  tutte := CercaMenzioni(nome, FSintomo, w, @PaginaWeb);
  r := '';
  for m in tutte do
  begin
    k := RigaDiNome(m.Rimedio);
    if (k < 0) or not Adatto(k, FSintomo) then Continue;
    gia := False;
    for j := 0 to I - 1 do if Passi[j].Comp = k then gia := True;
    if RimediNoti[k].Tipo = trWinetricks then
    begin
      if (Pos(' ' + RimediNoti[k].A + ' ', FCure) > 0) or
        (LeggiIni(FPrefix + '/ambiente.ini', 'ricette', RimediNoti[k].A) = '1') or
        ((RimediNoti[k].A = 'dotnet48') and (LeggiIni(FPrefix + '/ambiente.ini', 'componenti', 'net48') = '1')) then gia := True;
    end
    else if (RimediNoti[k].Tipo = trDxvk) and (Pos(' dxvk ', FCure) > 0) then gia := True;
    if gia then begin r := r + m.Rimedio + ': gia'' provato' + LineEnding; Continue; end;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := m;
  end;
  { Senza IA nessun giudizio: valgono tutti "non chiaro", dal piu' citato. }
  if IAPronta and (Result <> nil) then
  begin
    Dice(I, Tr('cerco una soluzione...'), Tr('Ho trovato qualcosa: l''IA legge i messaggi e capisce che cosa ha funzionato davvero. Lavora su questo computer.'));
    for j := 0 to High(Result) do
      Result[j].Verdetto := VerdettoWeb(Modello(DomandaWeb(nome, Result[j]), GrammaticaWeb, 8));
  end;
  for m in Result do r := r + m.Rimedio + ': ' + IntToStr(Ord(m.Verdetto)) + ', ' + m.Link + LineEnding;
  Dettaglio('Web, ' + nome + LineEnding + r);
  Ordina(Result);
  if Length(Result) > 3 then SetLength(Result, 3);
end;

{ Prima di ogni rimedio si riparte da com'era: cosi' uno inutile non lascia niente. }
{ ALeggera: cambia solo il modo di avviarlo, l'ambiente resta quello. }
procedure TMotore.CopiaPerProva(ALeggera: Boolean);
begin
  FPrimaExe := FExe;
  FPrimaCart := FCartella;
  FPrima := FPrefix;
  { Se Travaso si interrompe a meta', alla prossima apertura rimette a posto. }
  if Esegui('cp', ['--', FDir + '/avvia.sh', FDir + '/avvia.prima']) <> 0 then
    raise EStop.Create(Tr('Manca spazio sul disco.'));
  ScriviIni('prova', 'chi', IntToStr(GetProcessID));
  ScriviIni('prova', 'suo', IfThen(FPrefix = Comune, '0', '1'));
  if ALeggera then begin ChiudiProgramma(IdProg); Exit; end;
  if FPrefix = Comune then begin Stacca; Exit; end;
  { Ha gia' un ambiente suo: si mette da parte una copia. }
  if Esegui('timeout', ['4', 'wineserver', '-w']) <> 0 then
  begin
    Esegui('wineserver', ['-k']);
    Esegui('timeout', ['30', 'wineserver', '-w']);
  end;
  if DirectoryExists(Privato + '.prima') then EliminaPerSempre(Privato + '.prima');
  Spazio(Privato);
  ForceDirectories(Privato + '.prima');
  if Esegui('cp', ['-a', '--reflink=auto', '--', Privato + '/.', Privato + '.prima']) <> 0 then
  begin
    EliminaPerSempre(Privato + '.prima');
    raise EStop.Create(Tr('Manca spazio sul disco.'));
  end;
  ScriviTutto(Privato + '.prima/completa', '');
end;

procedure TMotore.FineProva;
begin
  DeleteFile(FDir + '/avvia.prima');
  ScriviIni('prova', 'chi', '');
end;

{ Prove rimaste a meta' per un'interruzione: si torna a com'era. }
procedure RimediInterrotti;
var p: TProgramma; chi: Integer; d: string;
begin
  for p in Programmi do
  begin
    if not FileExists(p.Dir + '/avvia.prima') then
    begin
      { Nessuna prova in corso: una copia rimasta occupa solo spazio. }
      d := p.Dir + '/ambiente';
      if DirectoryExists(d + '.prima') and FileExists(d + '/ambiente.ini') and
        FileExists(d + '/system.reg') then EliminaPerSempre(d + '.prima');
      Continue;
    end;
    chi := StrToIntDef(LeggiIni(p.Dir + '/travaso.ini', 'prova', 'chi'), 0);
    if (chi > 0) and (chi <> GetProcessID) and (fpKill(chi, 0) = 0) then Continue;
    ChiudiProgramma(ExtractFileName(p.Dir));
    d := p.Dir + '/ambiente';
    if LeggiIni(p.Dir + '/travaso.ini', 'prova', 'suo') = '1' then
    begin
      { La copia messa da parte vale solo se era finita: lo dice il suo segno. }
      if FileExists(d + '.prima/ambiente.ini') and FileExists(d + '.prima/completa') then
      begin
        if not EliminaPerSempre(d) then Continue;
        DeleteFile(d + '.prima/completa');
        fpRename(d + '.prima', d);
      end
      else if DirectoryExists(d + '.prima') then EliminaPerSempre(d + '.prima');
    end
    else if DirectoryExists(d) and not StartsStr(d + '/', p.Exe) then EliminaPerSempre(d);
    fpRename(p.Dir + '/avvia.prima', p.Dir + '/avvia.sh');
    ScriviIniIn(p.Dir + '/travaso.ini', 'prova', 'chi', '');
  end;
end;

procedure TMotore.ButtaCopia;
begin
  if FPrima = '' then Exit;
  ChiudiProgramma(IdProg);
  if FPrima = Comune then
  begin
    if FPrefix <> Comune then
    begin
      Esegui('timeout', ['10', 'wineserver', '-k']);
      EliminaPerSempre(Privato);
    end;
  end
  else if DirectoryExists(Privato + '.prima') then
  begin
    Esegui('timeout', ['10', 'wineserver', '-k']);
    if FileExists(Privato + '.prima/completa') and EliminaPerSempre(Privato) then
    begin
      DeleteFile(Privato + '.prima/completa');
      fpRename(Privato + '.prima', Privato);
    end;
  end;
  UsaPrefisso(FPrima);
  FExe := FPrimaExe;
  FCartella := FPrimaCart;
  FNvidia := FNvidiaPrima;
  FPrima := '';
  ScriviLancio;
  FineProva;
end;

procedure TMotore.Winetricks(const ACura: string; I: Integer);
begin
  PrendiRicette(I);
  LibrerieVere;
  Nota(I, Tr('provo una soluzione, può volerci qualche minuto'));
  if MettiRicetta(ACura) <> 0 then
    raise EStop.Create(Tr('Non riesco ad aggiungere: ') + ACura);
end;

procedure TMotore.MettiDxvk(I: Integer);
var f, d: string;
begin
  f := Cache + ExtractFileName(DxvkUrl);
  if not FileExists(f) then
  begin
    Scarica(DxvkUrl, f, Tr('la grafica'), I);
    VerificaImpronta(f + '.parziale', DxvkImpronta, Tr('la grafica'));
    RenameFile(f + '.parziale', f);
  end
  else VerificaImpronta(f, DxvkImpronta, Tr('la grafica'));
  Nota(I, Tr('provo una soluzione...'));
  { Al posto delle librerie di Wine, che qui sono collegamenti: prima si tolgono. }
  if Esegui('/bin/sh', ['-c', 'set -e; t="$2/dxvk"; rm -rf -- "$t"; mkdir -p -- "$t"; ' +
    'tar -xzf "$1" -C "$t" --strip-components=1; w="$2/drive_c/windows"; ' +
    'for f in "$t"/x64/*.dll; do rm -f -- "$w/system32/${f##*/}"; cp -- "$f" "$w/system32/"; done; ' +
    'for f in "$t"/x32/*.dll; do rm -f -- "$w/syswow64/${f##*/}"; cp -- "$f" "$w/syswow64/"; done; ' +
    'rm -rf -- "$t"', 'sh', f, FPrefix]) <> 0 then
    raise EStop.Create(Tr('Non riesco a preparare la grafica.'));
  for d in SplitString({$IFDEF DARWIN}'d3d10core d3d11'{$ELSE}'d3d8 d3d9 d3d10core d3d11 dxgi'{$ENDIF}, ' ') do
    Wine(['reg', 'add', 'HKCU\Software\Wine\DllOverrides', '/v', d, '/d', 'native,builtin', '/f']);
end;

{ Un desktop di Wine piu' piccolo dello schermo, cosi' restano la barra del
  titolo e il pannello. Wine accetta solo misure note: le altre le aumenta. }
procedure TMotore.MettiDesktop;
const Misure: array[0..8] of TPoint = ((X: 3840; Y: 2160), (X: 2560; Y: 1440), (X: 1920; Y: 1200),
  (X: 1920; Y: 1080), (X: 1600; Y: 900), (X: 1440; Y: 900), (X: 1366; Y: 768), (X: 1280; Y: 720), (X: 1024; Y: 768));
var m, s: TPoint;
begin
  s := Misure[High(Misure)];
  for m in Misure do
    if (m.X <= Schermo.X) and (m.Y <= Schermo.Y - 40) then begin s := m; Break; end;
  if (Wine(['reg', 'add', 'HKCU\Software\Wine\Explorer\Desktops', '/v', 'Travaso', '/d',
      IntToStr(s.X) + 'x' + IntToStr(s.Y), '/f']) <> 0) or
    { Solo per questo programma: gli altri dello stesso ambiente restano com'erano. }
    (Rimedio('\Explorer', 'Desktop', 'Travaso') <> 0) then
    raise EStop.Create(Tr('Non riesco a cambiare: ') + Tr('Finestra a parte, con un desktop tutto suo'));
  if RicettaProgramma(FExe) >= 0 then Limite := AvvisoDi(RicetteProgrammi[RicettaProgramma(FExe)]);
  if Limite = '' then
    Limite := Tr('Il programma ora sta in una finestra a parte: tutte le sue finestre si aprono lì dentro.');
end;

procedure TMotore.Applica(I: Integer);
const
  { Come TSintomo, per l'IA. L'ultimo lo scrive l'utente. }
  Detto: array[siNero..siLento] of string = ('the window is black or blank', 'there is no sound',
    'the text is unreadable or characters are wrong', 'the program is slow');
var r: TRimedioSintomo; cura, k, fatte, reg: string; n: Integer;
begin
  r := RimediNoti[Passi[I].Comp];
  case r.Tipo of
    trDxvk: MettiDxvk(I);
    trDesktop: MettiDesktop;
    trNvidia: FNvidia := not FNvidiaPrima;
    trRegistro:
      begin
        k := 'HKCU\Software\Wine';
        if r.A <> '' then k := k + '\' + r.A;
        if Wine(['reg', 'add', k, '/v', r.B, '/d', r.C, '/f']) <> 0 then
          raise EStop.Create(Tr('Non riesco a cambiare: ') + Tr(r.Testo));
      end;
    trWinetricks: Winetricks(r.A, I);
    trWine:
      begin
        PrendiWine(WineRimedio, I);
        Dice(I, Tr('provo una soluzione, può volerci qualche minuto'), Tr('Preparo un ambiente Windows solo per questo programma, con il Wine più recente. Può volerci qualche minuto.'));
        NuovoWine(I, WineRimedio);
      end;
    trProton:
      begin
        if (TrovaWine(WineGiochi) = '') and (not Assigned(Chiedi) or
          not Chiedi(Format(Tr('Per «%s» posso provare Proton, il Wine fatto per i giochi: a volte va meglio anche con i programmi normali. Devo scaricare 775 MB e sul disco occupa 2,6 GB. Serve una volta sola.'), [FA.Nome]),
            Tr('Scarica Proton'), Tr('Salta'))) then
          raise EStop.Create(Tr('Proton non è stato scaricato.'));
        PrendiWine(WineGiochi, I);
        Dice(I, Tr('provo una soluzione, può volerci qualche minuto'), Tr('Preparo un ambiente Windows solo per questo programma, con Proton. Può volerci qualche minuto.'));
        NuovoWine(I, WineGiochi);
        if FSintomo = siNero then
        begin
          ScriviIniIn(Privato + '/ambiente.ini', 'ambiente', 'strati', '1');
          { Serviva allo stesso difetto, e qui non lascerebbe capire se va meglio. }
          if HaDesktop(FPrefix, FExe) then
            Wine(['reg', 'delete', 'HKCU\Software\Wine\AppDefaults\' + ExtractFileName(FExe) + '\Explorer', '/f']);
        end;
      end;
    trCaratteri:
      begin
        ScriviTutto(FPrefix + '/caratteri_semplici', '');
        Esegui(ParamStr(0), ['--aspetto', FPrefix]);
      end;
    trIA:
      begin
        if not PreparaIA(I) then raise EStop.Create(Tr('Ricerca non disponibile.'));
        FProvataIA := True;
        Dice(I, Tr('cerco una soluzione...'), Tr('Apro il programma e leggo gli errori che lascia, per capire che cosa gli manca.'));
        reg := ErroriDaVivo;
        Dice(I, Tr('cerco una soluzione...'), Tr('L''IA legge gli errori per capire quale pezzo manca. Lavora su questo computer: può metterci qualche minuto.'));
        { Quello che non e' servito poco fa non si propone di nuovo. }
        fatte := ' ';
        for n := 0 to I - 1 do
          case RimediNoti[Passi[n].Comp].Tipo of
            trDxvk: fatte := fatte + 'dxvk ';
            trWinetricks: fatte := fatte + RimediNoti[Passi[n].Comp].A + ' ';
          end;
        if FSintomo = siAltro then k := Copy(Descrizione, 1, 400) else k := Detto[FSintomo];
        cura := ChiediIA('The user says: ' + k + LineEnding + reg, fatte);
        FCure := FCure + ' ' + cura + ' ';
        if cura = '' then raise EStop.Create(Tr('Nessuna soluzione trovata.'));
        Dice(I, '', Tr('Aggiungo ') + NomeCura(cura) + Tr('. Può volerci qualche minuto.'));
        Winetricks(cura, I);
      end;
  end;
end;

procedure TMotore.ValutaOra;
var i, n, w: Integer; altro, nome, exeInvio: string; web: TMenzioni;
  esiti: TEsitiRicette; interrotta: Boolean;

  procedure Annota(ARiuscito: Boolean);
  var esito: TEsitoRicetta;
  begin
    if exeInvio = '' then Exit;
    esito.Rimedio := NomeDiRiga(Passi[i].Comp);
    if esito.Rimedio = '' then Exit;
    esito.Wine := VersioneDi(FPrefix);
    if FNvidia then esito.Scheda := maNvidia else esito.Scheda := MarcaScheda;
    esito.Funziona := ARiuscito;
    esiti := Concat(esiti, [esito]);
  end;

  procedure OffriInvio;
  begin
    if interrotta or (Length(esiti) = 0) or not Assigned(Chiedi) then Exit;
    if not Chiedi(Format(Tr('Vuoi condividere con Travaso il risultato della prova di «%s»? Inviamo a ita.demicons.it il nome del file, il problema, i rimedi provati, l''esito, la marca della scheda video, il sistema e le versioni di Wine e Travaso.'), [exeInvio]),
      Tr('Invia'), Tr('Salta')) then Exit;
    if Annullato then Exit;
    if InviaEsitiRicette(exeInvio, VersioneTravaso, FSintomo, esiti) then
      Messaggio := Trim(Messaggio + ' ' + Tr('Risultati delle ricette inviati.'))
    else Messaggio := Trim(Messaggio + ' ' + Tr('Non sono riuscito a inviare i risultati delle ricette.'));
  end;

  procedure Ora(const ANota, ASpiega: string);
  begin
    Dice(i, ANota, Format(Tr('Rimedio %d di %d: %s.'), [i + 1, Length(Passi), Passi[i].Testo]) + ASpiega);
  end;

  { Il rimedio del passo i, su una copia. Vero = va meglio, e resta cosi'. }
  function Provato: Boolean;
  var m: TMeglio; bene, leggera, nota: Boolean; r: Integer;
  begin
    Result := False;
    leggera := not DiRicetta(Passi[i].Comp) and (RimediNoti[Passi[i].Comp].Tipo = trNvidia);
    if not leggera then Ora(Tr('preparo una copia, così l''originale non cambia...'),
      Tr(' Prima ne faccio una copia, così l''originale non cambia.'));
    try
      Limite := '';
      CopiaPerProva(leggera);
      Ora(Tr('provo una soluzione...'), IfThen(leggera, '', Tr(' Lo metto sulla copia: può volerci qualche minuto.')));
      Applica(i);
      Ora(Tr('riapro il programma...'), Tr(' Riapro il programma per vedere se cambia qualcosa.'));
      if DiRicetta(Passi[i].Comp) then bene := ProvaRicetta(i, FA.Terminale, altro)
      else bene := ProvaUna(i, 60, FA.Terminale, altro);
      { Con la NVIDIA e' caduto e si e' riaperto senza: non e' un rimedio. }
      if leggera and FNvidia and FileExists(SenzaNvidia) then bene := False;
      if bene then
      begin
        Dice(i, Tr('prova il programma: adesso va meglio?'), '');
        m := Meglio();
        if Annullato then raise EStop.Create(Tr('Interrotto.'));
        if m = mgSi then
        begin
          if leggera then
          else if FPrima = Comune then Tieni
          else begin
            ScriviIniIn(Privato + '/ambiente.ini', 'ambiente', 'pronto', '1');
            EliminaPerSempre(Privato + '.prima');
          end;
          FPrima := '';
          FineProva;
          ScriviIni('programma', 'exe', FExe);
          ScriviIni('programma', 'rimedio', Passi[i].Testo);
          { Scritto fra le ricette: la prossima volta non si propone di nuovo. }
          nota := (web <> nil) or (RimediNoti[Passi[i].Comp].Tipo = trProton);
          for r in RicettePer(FExe, FSintomo, maNessuna) do
            if RigaRimedio(RicetteProgrammi[r]) = Passi[i].Comp then nota := True;
          if nota then ScriviIni('programma', 'ricetta', NomeDiRiga(Passi[i].Comp));
          Stato(i, stFatto);
          Messaggio := Trim(Tr('Bene, da ora si apre sempre così.') + ' ' + Limite);
          Riuscito := True;
          Annota(True);
          Exit(True);
        end;
        if m = mgNo then Annota(False);
        ButtaCopia;
        if m = mgBasta then raise EStop.Create(Tr('Interrotto.'));
      end;
    except
      { Un rimedio che non si riesce a mettere non ferma gli altri. }
      on E: EStop do
      begin
        if Annullato or (E.Message = Tr('Interrotto.')) then raise;
        Dettaglio(Passi[i].Testo + ': ' + E.Message);
      end;
    end;
    ButtaCopia;
  end;

begin
  i := 0;
  web := nil;
  esiti := nil;
  exeInvio := '';
  interrotta := False;
  try
    try
      nome := FA.Nome;
      FA.Leggi(FExe);
      FA.Nome := nome;
      if InvioEsiti and Assigned(Chiedi) then exeInvio := ExeDaInviare(FExe);
      ScriviTutto(FLog, 'Travaso: valuto ' + FExe + LineEnding);
      for i := 0 to High(Passi) do
      begin
        if Annullato then raise EStop.Create(Tr('Interrotto.'));
        Stato(i, stInCorso);
        if RimediNoti[Passi[i].Comp].Tipo <> trWeb then
        begin
          if Provato then Exit;
        end
        else begin
          web := CercaNelWeb(i);
          for w := 0 to High(web) do
          begin
            Passi[i].Comp := RigaDiNome(web[w].Rimedio);
            Passi[i].Testo := Format(Tr('Dal web, soluzione %d di %d: %s'), [w + 1, Length(web), Tr(RimediNoti[Passi[i].Comp].Testo)]);
            if not Provato then Continue;
            { Resta solo su questo computer, per le prossime installazioni. }
            if FNvidia then altro := AggiungiMia(MieRicette, FExe, web[w].Rimedio, web[w].Link, FSintomo, maNvidia, VersioneDi(FPrefix))
            else altro := AggiungiMia(MieRicette, FExe, web[w].Rimedio, web[w].Link, FSintomo, MarcaScheda, VersioneDi(FPrefix));
            ScriviTutto(FileRicetteMie, altro);
            Exit;
          end;
        end;
        Stato(i, stErrore);
      end;
      if FProvataIA then
        Messaggio := Tr('Ho provato i rimedi che conosco e l''IA, ma nessuno è servito. Il programma è rimasto com''era.')
      else Messaggio := Tr('Ho finito i rimedi che conosco e nessuno è servito. Il programma è rimasto com''era.');
      if FCercato then
        Messaggio := Messaggio + ' ' + Tr('Ho cercato anche fra le segnalazioni di altri utenti sul web.');
      if FSintomo = siNero then
      begin
        n := RicettaProgramma(FExe);
        if (n >= 0) and (RicetteProgrammi[n].Consiglio <> '') then
          Messaggio := Messaggio + ' ' + ConsiglioDi(RicetteProgrammi[n])
        else
          Messaggio := Messaggio + ' ' + Tr('Puoi ancora guardare nelle impostazioni del programma, di solito in Prestazioni o Grafica: spegni l''accelerazione della scheda video (GPU), poi chiudilo e riaprilo.');
      end;
      {$IFNDEF DARWIN}
      if not (IAPronta or IAPossibile) then
        Messaggio := Messaggio + ' ' + Tr('Per cercare anche con l''IA servono 4 GB di memoria e 5 GB di disco liberi.');
      {$ENDIF}
    except
      on E: Exception do
      begin
        interrotta := Annullato or (E.Message = Tr('Interrotto.'));
        Messaggio := IfThen(interrotta, Tr('Mi sono fermato: il programma è rimasto com''era.'), E.Message);
        if i <= High(Passi) then Stato(i, stErrore);
      end;
    end;
  finally
    { Annullando, i comandi si fermerebbero subito: rimettere a posto viene prima. }
    if FPrima <> '' then
    begin
      Annullato := False;
      ButtaCopia;
    end;
    OffriInvio;
  end;
end;

procedure TMotore.Vai;
var i: Integer;
begin
  Riuscito := False;
  if Valuta then begin ValutaOra; Exit; end;
  i := 0;
  try
    if (FA.Genere = gAppImage) and (Trova('unsquashfs') = '') then NomeApp;
    { Un download grosso si fa solo dopo un si'. Con un no, il Wine normale. }
    if (FBase = WineGiochi) and (FWine = '') and (FA.Genere <> gAppImage) and (Linux.Modo = mNessuno) then
      if not Assigned(Chiedi) or not Chiedi(Format(Tr('«%s» è un gioco, o serve per i giochi: funziona meglio con Proton, il Wine fatto apposta. Devo scaricare 775 MB e sul disco occupa 2,6 GB. Serve una volta sola e vale anche per i prossimi giochi.'), [FA.Nome]), Tr('Scarica Proton'), Tr('Usa il Wine normale')) then
      begin
        FSenzaProton := True;
        Pianifica;
        if Assigned(FCambio) then FCambio();
      end;
    ScegliScheda;
    FExe := FA.FilePath;
    FArgs := '';
    FCartella := ExtractFilePath(FExe);
    for i := 0 to High(Passi) do
    begin
      if Annullato then raise EStop.Create(Tr('Interrotto.'));
      Stato(i, stInCorso);
      case Passi[i].Tipo of
        tpWine: InstallaWine(i);
        tpAmbiente: CreaAmbiente;
        {$IFNDEF DARWIN} tpRete: CollegaRete(i); {$ENDIF}
        tpCopia: if FA.Genere = gAppImage then CopiaApp else CopiaAlSicuro;
        tpComponente: InstallaComponente(Passi[i].Comp, i);
        tpRicetta: UsaRicetta(Passi[i].Comp, i);
        tpAccess: PreparaAccess(i);
        tpNetVero: PreparaNetVero(i);
        tpInstalla: EseguiInstaller;
        tpLinux: if Linux.Modo = mFlatpak then MettiFlatpak
          else if Linux.Modo in [mPacchetto, mFile] then MettiPacchetto else MettiSito;
        tpProva: if Linux.Modo <> mNessuno then ProvaLinux
          else if FA.Genere = gAppImage then ProvaApp(i) else Prova(i);
        tpMenu: if FA.Genere = gAppImage then MenuApp else MettiNelMenu;
      end;
      Stato(i, stFatto);
    end;
    if Linux.Modo <> mNessuno then FExe := FDir + '/avvia.sh';
    ScriviIni('programma', 'exe', FExe);
    ScriviIni('programma', 'argomenti', FArgs);
    ScriviIni('programma', 'completo', '1');
    { I pacchetti della distribuzione hanno gia' il loro comando. }
    if not (Linux.Modo in [mPacchetto, mFile]) then ScriviIni('programma', 'comando', CreaComando(FDir));
    Riuscito := True;
  except
    on E: Exception do
    begin
      Messaggio := E.Message;
      if Length(Passi) > 0 then Stato(i, stErrore);
      { Un AppImage mai riuscito non lascia la sua copia, che pesa: l'originale
        e' ancora dov'era. }
      if (FA.Genere = gAppImage) and (FDir <> '') and
        (FileIni('programma', 'tipo', '') = 'appimage') and
        (FileIni('programma', 'completo', '') <> '1') then EliminaPerSempre(FDir);
    end;
  end;
end;

procedure TMotore.Annulla;
begin
  Annullato := True;
  { Solo questo programma: gli altri aperti nello stesso ambiente restano. }
  if FDir <> '' then ChiudiProgramma(IdProg);
end;

function ProvatoConNvidia(const ADir: string): Boolean;
begin
  Result := ConNvidia(ADir) and NvidiaPronta;
  if Result then ScriviTutto(ADir + '/senza_nvidia', '');
end;

procedure ApriProgramma(const ADir: string);
var p: TProcess;
begin
  p := TProcess.Create(nil);
  try
    p.Executable := '/bin/sh';
    p.Parameters.Add('-c');
    p.Parameters.Add('"$0" >/dev/null 2>&1 </dev/null &');
    p.Parameters.Add(ADir + '/avvia.sh');
    p.Execute;
  finally
    p.Free;
  end;
end;

end.
