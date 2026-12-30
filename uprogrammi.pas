unit uprogrammi;
{ Le ricette per programma: quando la soluzione e' gia' nota, Travaso la usa
  subito invece di provare i rimedi uno alla volta.

  Arrivano da quattro posti:
    - ricette.txt, l'elenco pubblicato: solo ricette confermate, perche' i
      Travaso fino alla 0.9.0.2 leggono solo questo e non guardano lo stato;
    - da-provare.txt, pubblicato accanto: tutte le altre (dalla 0.9.0.3);
    - ricette-mie.txt, solo su questo computer: le soluzioni trovate sul web che
      qui hanno funzionato. Il file rimane sul computer; gli esiti si possono
      inviare con una conferma separata;
    - RicetteInterne, qui sotto, per quando gli elenchi non ci sono.
      Per lo stesso programma vale quella pubblicata.
  I primi due si ampliano senza rifare Travaso: vedi la cartella "ricette" e lo
  script 0_ricette.sh. Si leggono da GitHub e, se non risponde, dal server.

  Una ricetta puo' solo scegliere uno dei rimedi di NomiRimedi: niente comandi,
  niente indirizzi, niente file. Quello che non si riconosce si ignora.
  Si usa solo in un'installazione nuova o quando l'utente chiede "Valuta
  Malfunzionamenti": un programma gia' installato non cambia da solo.

  Per aggiungerne una interna: una riga in fondo a RicetteInterne, il numero
  nelle parentesi quadre aumentato di uno, e la traduzione in utesti_en.pas.

  Exe       il nome del file del programma, come sta in Windows.
  Sintomo   la voce di "Valuta Malfunzionamenti" in cui va provata per prima.
  Tipo, A, B, C   il rimedio, come nella riga di NomiRimedi.
  Subito    vero = si applica gia' alla prima installazione (solo la finestra a
            parte, le impostazioni di Wine e, sul Mac, il Wine piu' recente).
  Mac       vale anche sul Mac.
  Avviso    cosa deve sapere chi usa il programma: si mostra una volta, dopo
            l'installazione, e insieme al rimedio. '' = niente.
  Consiglio cosa dire se nessun rimedio e' servito. '' = il consiglio per tutti.

  Solo ricette provate davvero con quel programma. }

{$mode objfpc}{$H+}

interface

const
  { Gli stessi file nei due posti: il secondo si usa se il primo non va. }
  RicetteUrl: array[0..1] of string = (
    'https://raw.githubusercontent.com/mircozuppiroli/travaso/main/catalogo/',
    'https://ita.demicons.it/ricette-travaso/');

type
  TSintomo = (siNero, siMuto, siCaratteri, siLento, siAltro);
  TTipoRimedio = (trDxvk, trRegistro, trWinetricks, trWine, trCaratteri, trDesktop, trIA, trNvidia, trProton, trWeb);
  { Nell'ordine in cui si provano. srMorta non si propone. }
  TStatoRicetta = (srConfermata, srPerAlcuni, srDaProvare, srMorta);
  TMarca = (maNessuna, maAmd, maNvidia, maIntel);

  TRicettaProgramma = record
    Exe: string;
    Sintomo: TSintomo;
    Tipo: TTipoRimedio;
    A, B, C: string;
    Subito: Boolean;
    Mac: Boolean;                // vale anche li'
    Avviso, Consiglio: string;
    AvvisoEn, ConsiglioEn: string;   // solo dal server: le interne passano da Tr
    Stato: TStatoRicetta;
    Conferme, Fallite: Integer;
    Schede: array[TMarca] of Integer;   // quante conferme con quella scheda video
    Data: string;                // AAAA-MM-GG
  end;

  TNomeRimedio = record
    Nome: string;                // come si scrive nei file delle ricette
    Tipo: TTipoRimedio;
    A, B, C: string;             // uguali a quelli di RimediNoti in umotore.pas
    Mac: Boolean;
  end;

const
  NomiRimedi: array[0..25] of TNomeRimedio = (
    (Nome: 'finestra-a-parte'; Tipo: trDesktop; A: ''; B: ''; C: ''; Mac: False),
    (Nome: 'dxvk'; Tipo: trDxvk; A: ''; B: ''; C: ''; Mac: True),
    (Nome: 'vulkan'; Tipo: trRegistro; A: 'Direct3D'; B: 'renderer'; C: 'vulkan'; Mac: False),
    (Nome: 'senza-scheda-video'; Tipo: trRegistro; A: 'Direct3D'; B: 'renderer'; C: 'gdi'; Mac: True),
    (Nome: 'audio-alsa'; Tipo: trRegistro; A: 'Drivers'; B: 'Audio'; C: 'alsa'; Mac: False),
    (Nome: 'audio-pulse'; Tipo: trRegistro; A: 'Drivers'; B: 'Audio'; C: 'pulse'; Mac: False),
    (Nome: 'windows-7'; Tipo: trRegistro; A: ''; B: 'Version'; C: 'win7'; Mac: True),
    (Nome: 'audio-giochi'; Tipo: trWinetricks; A: 'xact'; B: ''; C: ''; Mac: True),
    (Nome: 'lettori-video'; Tipo: trWinetricks; A: 'lavfilters'; B: ''; C: ''; Mac: True),
    (Nome: 'caratteri-semplici'; Tipo: trCaratteri; A: ''; B: ''; C: ''; Mac: True),
    (Nome: 'caratteri-windows'; Tipo: trWinetricks; A: 'corefonts'; B: ''; C: ''; Mac: True),
    (Nome: 'caselle-di-testo'; Tipo: trWinetricks; A: 'riched20'; B: ''; C: ''; Mac: True),
    (Nome: 'disegno-scritte'; Tipo: trWinetricks; A: 'gdiplus'; B: ''; C: ''; Mac: True),
    (Nome: 'wine-nuovo'; Tipo: trWine; A: ''; B: ''; C: ''; Mac: True),
    (Nome: 'proton'; Tipo: trProton; A: ''; B: ''; C: ''; Mac: False),
    (Nome: 'mfc42'; Tipo: trWinetricks; A: 'mfc42'; B: ''; C: ''; Mac: True),
    (Nome: 'vb6run'; Tipo: trWinetricks; A: 'vb6run'; B: ''; C: ''; Mac: True),
    (Nome: 'dotnet48'; Tipo: trWinetricks; A: 'dotnet48'; B: ''; C: ''; Mac: True),
    (Nome: 'vcrun2013'; Tipo: trWinetricks; A: 'vcrun2013'; B: ''; C: ''; Mac: True),
    (Nome: 'vcrun2022'; Tipo: trWinetricks; A: 'vcrun2022'; B: ''; C: ''; Mac: True),
    (Nome: 'msxml3'; Tipo: trWinetricks; A: 'msxml3'; B: ''; C: ''; Mac: True),
    (Nome: 'msxml6'; Tipo: trWinetricks; A: 'msxml6'; B: ''; C: ''; Mac: True),
    (Nome: 'd3dcompiler_47'; Tipo: trWinetricks; A: 'd3dcompiler_47'; B: ''; C: ''; Mac: True),
    (Nome: 'comctl32'; Tipo: trWinetricks; A: 'comctl32'; B: ''; C: ''; Mac: True),
    (Nome: 'xmllite'; Tipo: trWinetricks; A: 'xmllite'; B: ''; C: ''; Mac: True),
    (Nome: 'mspatcha'; Tipo: trWinetricks; A: 'mspatcha'; B: ''; C: ''; Mac: True));

  RicetteInterne: array[0..{$IFDEF DARWIN}1{$ELSE}0{$ENDIF}] of TRicettaProgramma = (
    { L'anteprima del video resta coperta di nero (10.1, dicembre 2026). }
    (Exe: 'CapCut.exe'; Sintomo: siNero; Tipo: trDesktop; A: ''; B: ''; C: ''; Subito: True; Mac: False;
     Avviso: 'CapCut ora sta in una finestra a parte. Se l''anteprima è nera, clicca una volta nell''anteprima e una fuori: il video appare. Per ridimensionare clip, testi e adesivi usa il pannello a destra, non le maniglie.';
     Consiglio: 'In CapCut puoi provare a cambiare il formato del progetto (da 16:9 a 9:16 e ritorno) o a spegnere la decodifica hardware in Impostazioni, Prestazione. Può non bastare.';
     AvvisoEn: ''; ConsiglioEn: ''; Stato: srConfermata; Conferme: 0; Fallite: 0; Schede: (0, 0, 0, 0); Data: '')
    {$IFDEF DARWIN},
    { Sul Mac Wine 11.0 si blocca pochi secondi dopo l'avvio e la finestra non
      risponde piu' ai clic; con 11.23 no (10.1, dicembre 2026). }
    (Exe: 'CapCut.exe'; Sintomo: siAltro; Tipo: trWine; A: ''; B: ''; C: ''; Subito: True; Mac: True;
     Avviso: ''; Consiglio: ''; AvvisoEn: ''; ConsiglioEn: ''; Stato: srConfermata; Conferme: 0; Fallite: 0; Schede: (0, 0, 0, 0); Data: '')
    {$ENDIF});

var
  { Quelle in uso. Si cambiano solo quando nessun lavoro e' in corso. }
  RicetteProgrammi: array of TRicettaProgramma;

{ La ricetta confermata di quel programma, o -1. AExe puo' avere anche la cartella. }
function RicettaProgramma(const AExe: string): Integer;
type
  TIndici = array of Integer;
{ Tutte quelle da proporre per quel difetto, dalla migliore: prima lo stato, poi
  le conferme (contano di piu' con la stessa marca di scheda video), poi la data. }
function RicettePer(const AExe: string; ASintomo: TSintomo; AMarca: TMarca): TIndici;
{ Una ricetta trovata su questo computer, come si scrive in ricette-mie.txt.
  ATesto e' quello che c'e' gia' nel file. }
function AggiungiMia(const ATesto, AExe, ARimedio, AFonte: string; ASintomo: TSintomo; AMarca: TMarca;
  const AWine: string): string;
{ Il rimedio di quella ricetta, come si scrive nei file. }
function NomeRimedio(const R: TRicettaProgramma): string;
{ I testi, nella lingua di Travaso. }
function AvvisoDi(const R: TRicettaProgramma): string;
function ConsiglioDi(const R: TRicettaProgramma): string;
var
  InvioEsiti: Boolean = False;
  { La ricerca nell'archivio delle segnalazioni di Wine. Spenta finche' l'elenco
    pubblico delle confermate non dice "ricerca-web=si". L'elenco non puo' dire
    altro: indirizzo e regole stanno in uweb.pas, e il permesso si chiede sempre. }
  RicercaWeb: Boolean = False;

type
  TEsitoRicetta = record
    Rimedio, Wine: string;
    Scheda: TMarca;
    Funziona: Boolean;
  end;
  TEsitiRicette = array of TEsitoRicetta;

{ Nome del file .exe da includere negli esiti, senza il percorso. }
function ExeDaInviare(const AFile: string): string;
function InviaEsitiRicette(const AExe, AVersione: string; ASintomo: TSintomo;
  const AEsiti: TEsitiRicette): Boolean;

{ Mette in uso gli elenchi (uno vuoto o che non va non conta), con le interne
  per i programmi che non hanno. Falso se ATesto non e' un elenco di ricette.
  AScartate: perche' una ricetta non e' stata presa. }
function UsaElenco(const ATesto: string; out AScartate: string; const AProva: string = ''; const AMie: string = ''): Boolean;
{ Scarica un elenco intero: il server non sa per quale programma serve. Il nome
  del file e' lo stesso anche li'. Se nessuno risponde resta quello che c'era. }
function ScaricaElenco(const AFile: string): Boolean;

implementation

uses Classes, SysUtils, StrUtils, IniFiles, Process, BaseUnix, ulingua, fpjson;

const
  Testata = 'travaso-ricette';
  Massimo = 262144;

function RicettaProgramma(const AExe: string): Integer;
begin
  for Result := 0 to High(RicetteProgrammi) do
    if (RicetteProgrammi[Result].Stato = srConfermata) and SameText(ExtractFileName(AExe), RicetteProgrammi[Result].Exe)
      {$IFDEF DARWIN} and RicetteProgrammi[Result].Mac {$ENDIF} then Exit;
  Result := -1;
end;

function NomeRimedio(const R: TRicettaProgramma): string;
var n: TNomeRimedio;
begin
  for n in NomiRimedi do
    if (n.Tipo = R.Tipo) and (n.A = R.A) and (n.B = R.B) and (n.C = R.C) then Exit(n.Nome);
  Result := '';
end;

function AvvisoDi(const R: TRicettaProgramma): string;
begin
  if Inglese and (R.AvvisoEn <> '') then Result := R.AvvisoEn else Result := Tr(R.Avviso);
end;

function ConsiglioDi(const R: TRicettaProgramma): string;
begin
  if Inglese and (R.ConsiglioEn <> '') then Result := R.ConsiglioEn else Result := Tr(R.Consiglio);
end;

{ Solo parole: un testo con un indirizzo o un comando da copiare non passa. }
function TestoSano(const S: string): Boolean;
var c: Char; v: string;
begin
  v := LowerCase(S);
  Result := (Length(S) <= 600) and (Pos('://', v) = 0) and (Pos('www.', v) = 0) and (Pos('http', v) = 0) and
    (Pos('@', v) = 0) and (Pos('`', v) = 0) and (Pos('$(', v) = 0) and (Pos('sudo ', v) = 0);
  for c in S do if c < ' ' then Result := False;
end;

const
  Sintomi: array[TSintomo] of string = ('nero', 'muto', 'caratteri', 'lento', 'altro');
  Stati: array[TStatoRicetta] of string = ('confermata', 'funziona-per-alcuni', 'da-provare', 'non-funziona-piu');
  Marche: array[TMarca] of string = ('', 'amd', 'nvidia', 'intel');

type
  TQuale = (quPubblico, quProva, quMie);
  TRicette = array of TRicettaProgramma;

{ 0..99999, vuoto = 0; -1 se non e' un numero cosi'. }
function Quante(const S: string): Integer;
var c: Char;
begin
  if S = '' then Exit(0);
  if Length(S) > 5 then Exit(-1);
  for c in S do if not (c in ['0'..'9']) then Exit(-1);
  Result := StrToInt(S);
end;

{ "amd:3,nvidia:2" }
function LeggiSchede(const S: string; var R: TRicettaProgramma): Boolean;
var p: string; m: TMarca; n, k: Integer; trovata: Boolean;
begin
  Result := S = '';
  for p in SplitString(S, ',') do
  begin
    if S = '' then Exit;
    k := Pos(':', p);
    n := -1;
    if k > 1 then n := Quante(Copy(p, k + 1, MaxInt));
    trovata := False;
    if (n > 0) then
      for m := maAmd to High(TMarca) do
        if Trim(Copy(p, 1, k - 1)) = Marche[m] then begin R.Schede[m] := n; trovata := True; end;
    if not trovata then Exit(False);
  end;
  Result := True;
end;

function DataBuona(const S: string): Boolean;
var d: TDateTime;
begin
  Result := (S = '') or ((Length(S) = 10) and (S[5] = '-') and (S[8] = '-') and
    TryEncodeDate(Quante(Copy(S, 1, 4)) and $FFFF, Quante(Copy(S, 6, 2)) and $FFFF, Quante(Copy(S, 9, 2)) and $FFFF, d));
end;

function WineBuono(const S: string): Boolean;
var c: Char;
begin
  Result := Length(S) <= 40;
  for c in S do if not (c in ['0'..'9', 'A'..'Z', 'a'..'z', '.', '-']) then Result := False;
end;

{ Aggiunge a ANuove le ricette di quel testo. }
function LeggiElenco(const ATesto: string; AQuale: TQuale; var ANuove: TRicette; var AScartate: string): Boolean;
var
  s: TStringStream; ini: TMemIniFile; l: TStringList; nome, v, no: string; r: TRicettaProgramma;
  n: TNomeRimedio; t: TSintomo; st: TStatoRicetta; k: Integer; trovato: Boolean;
begin
  Result := False;
  if (Length(ATesto) > Massimo) or not StartsStr('[' + Testata + ']', TrimLeft(ATesto)) then Exit;
  s := TStringStream.Create(ATesto);
  l := TStringList.Create;
  ini := nil;
  try
    ini := TMemIniFile.Create(s);
    { Un formato piu' nuovo e' per i Travaso di domani. }
    if ini.ReadString(Testata, 'formato', '') <> '1' then Exit;
    ini.ReadSections(l);
    for nome in l do
    begin
      if (nome = Testata) or (Length(ANuove) >= 3000) then Continue;
      r := Default(TRicettaProgramma);
      no := '';
      r.Exe := nome;
      { "Programma.exe#2": un'altra ricetta per lo stesso programma. }
      k := RPos('#', nome);
      if (k > 0) and (Quante(Copy(nome, k + 1, MaxInt)) > 0) then r.Exe := Copy(nome, 1, k - 1);
      if (Length(r.Exe) > 100) or not EndsText('.exe', r.Exe) or (Pos('/', nome) + Pos('\', nome) > 0) then
        no := 'nome';
      v := LowerCase(Trim(ini.ReadString(nome, 'sintomo', '')));
      trovato := False;
      for t in TSintomo do if Sintomi[t] = v then begin r.Sintomo := t; trovato := True; end;
      if not trovato then no := 'sintomo';
      v := LowerCase(Trim(ini.ReadString(nome, 'rimedio', '')));
      trovato := False;
      for n in NomiRimedi do
        if n.Nome = v then
        begin
          r.Tipo := n.Tipo; r.A := n.A; r.B := n.B; r.C := n.C;
          r.Mac := n.Mac and SameText(Trim(ini.ReadString(nome, 'mac', '')), 'si');
          trovato := True;
        end;
      if not trovato then no := 'rimedio';
      { Nell'elenco pubblico solo le confermate, nell'altro solo le altre. }
      v := LowerCase(Trim(ini.ReadString(nome, 'stato', IfThen(AQuale = quPubblico, Stati[srConfermata], Stati[srDaProvare]))));
      trovato := False;
      for st in TStatoRicetta do if Stati[st] = v then begin r.Stato := st; trovato := True; end;
      if not trovato or ((AQuale = quPubblico) <> (r.Stato = srConfermata)) then no := 'stato';
      r.Subito := SameText(Trim(ini.ReadString(nome, 'subito', '')), 'si');
      if r.Subito and (r.Stato <> srConfermata) then no := 'subito';
      r.Conferme := Quante(Trim(ini.ReadString(nome, 'conferme', '')));
      r.Fallite := Quante(Trim(ini.ReadString(nome, 'fallite', '')));
      if r.Conferme < 0 then no := 'conferme';
      if r.Fallite < 0 then no := 'fallite';
      if not LeggiSchede(LowerCase(Trim(ini.ReadString(nome, 'schede', ''))), r) then no := 'schede';
      if not WineBuono(Trim(ini.ReadString(nome, 'wine', ''))) then no := 'wine';
      r.Data := Trim(ini.ReadString(nome, 'data', ''));
      if not DataBuona(r.Data) then no := 'data';
      { La fonte serve a chi scrive le ricette: Travaso non la mostra e non la apre. }
      v := Trim(ini.ReadString(nome, 'fonte', ''));
      if (v <> '') and (not StartsStr('https://', v) or (Length(v) > 300) or (Pos(' ', v) > 0)) then no := 'fonte';
      r.Avviso := Trim(ini.ReadString(nome, 'avviso.it', ''));
      r.AvvisoEn := Trim(ini.ReadString(nome, 'avviso.en', ''));
      r.Consiglio := Trim(ini.ReadString(nome, 'consiglio.it', ''));
      r.ConsiglioEn := Trim(ini.ReadString(nome, 'consiglio.en', ''));
      if not (TestoSano(r.Avviso) and TestoSano(r.AvvisoEn) and TestoSano(r.Consiglio) and TestoSano(r.ConsiglioEn)) then
        no := 'testo';
      if no <> '' then
      begin
        AScartate := AScartate + nome + ': ' + no + LineEnding;
        Continue;
      end;
      SetLength(ANuove, Length(ANuove) + 1);
      ANuove[High(ANuove)] := r;
    end;
    Result := True;
  finally
    ini.Free;
    l.Free;
    s.Free;
  end;
end;

function StessoRimedio(const A, B: TRicettaProgramma): Boolean;
begin
  Result := (A.Tipo = B.Tipo) and (A.A = B.A) and (A.B = B.B) and (A.C = B.C);
end;

{ Solo dalla testata dell'elenco, e solo "si": qualunque altra cosa vale no. }
procedure LeggiOpzioni(const ATesto: string);
var s: TStringStream; ini: TMemIniFile;
begin
  s := TStringStream.Create(ATesto);
  ini := nil;
  try
    ini := TMemIniFile.Create(s);
    RicercaWeb := Trim(ini.ReadString(Testata, 'ricerca-web', '')) = 'si';
    InvioEsiti := Trim(ini.ReadString(Testata, 'invio-esiti', '')) = 'si';
  finally
    ini.Free;
    s.Free;
  end;
end;

function UsaElenco(const ATesto: string; out AScartate: string; const AProva: string; const AMie: string): Boolean;
var nuove: TRicette; r: TRicettaProgramma; k: Integer; gia: Boolean; no: string;
begin
  AScartate := '';
  nuove := nil;
  Result := LeggiElenco(ATesto, quPubblico, nuove, AScartate);
  RicercaWeb := False;
  InvioEsiti := False;
  if Result then LeggiOpzioni(ATesto);
  LeggiElenco(AProva, quProva, nuove, AScartate);
  no := '';
  LeggiElenco(AMie, quMie, nuove, no);
  for r in RicetteInterne do
  begin
    gia := False;
    for k := 0 to High(nuove) do
      { Sul Mac quella del server conta solo se e' anche per il Mac. }
      if SameText(nuove[k].Exe, r.Exe) {$IFDEF DARWIN} and nuove[k].Mac {$ENDIF} and
        ((nuove[k].Stato = srConfermata) or ((nuove[k].Stato = srMorta) and StessoRimedio(nuove[k], r))) then gia := True;
    if gia then Continue;
    SetLength(nuove, Length(nuove) + 1);
    nuove[High(nuove)] := r;
  end;
  RicetteProgrammi := nuove;
end;

function RicettePer(const AExe: string; ASintomo: TSintomo; AMarca: TMarca): TIndici;
var k, j, x: Integer;

  function Punti(const R: TRicettaProgramma): Integer;
  begin
    Result := R.Conferme - 2 * R.Fallite;
    if AMarca <> maNessuna then Inc(Result, 3 * R.Schede[AMarca]);
  end;

  function Meglio(const P, Q: TRicettaProgramma): Boolean;
  begin
    if P.Stato <> Q.Stato then Exit(P.Stato < Q.Stato);
    if Punti(P) <> Punti(Q) then Exit(Punti(P) > Punti(Q));
    Result := P.Data > Q.Data;
  end;

begin
  Result := nil;
  for k := 0 to High(RicetteProgrammi) do
    with RicetteProgrammi[k] do
    begin
      if (Stato = srMorta) or not SameText(ExtractFileName(AExe), Exe) {$IFDEF DARWIN} or not Mac {$ENDIF} then Continue;
      if (Sintomo <> ASintomo)
        { Un Wine che si blocca puo' sembrare qualunque guasto. }
        {$IFDEF DARWIN} and (Tipo <> trWine) {$ENDIF} then Continue;
      SetLength(Result, Length(Result) + 1);
      j := High(Result);
      while (j > 0) and Meglio(RicetteProgrammi[k], RicetteProgrammi[Result[j - 1]]) do
      begin
        x := Result[j - 1]; Result[j] := x;
        Dec(j);
      end;
      Result[j] := k;
    end;
end;

function AggiungiMia(const ATesto, AExe, ARimedio, AFonte: string; ASintomo: TSintomo; AMarca: TMarca;
  const AWine: string): string;
var n: Integer; nome: string;
begin
  Result := ATesto;
  if not StartsStr('[' + Testata + ']', Result) then
    Result := '[' + Testata + ']'#10'formato=1'#10;
  nome := ExtractFileName(AExe);
  n := 1;
  while Pos(LowerCase('[' + nome + IfThen(n > 1, '#' + IntToStr(n)) + ']'), LowerCase(Result)) > 0 do Inc(n);
  Result := Result + #10'[' + nome + IfThen(n > 1, '#' + IntToStr(n)) + ']'#10 +
    'sintomo=' + Sintomi[ASintomo] + #10'rimedio=' + ARimedio + #10'stato=' + Stati[srDaProvare] + #10'conferme=1'#10;
  if AMarca <> maNessuna then Result := Result + 'schede=' + Marche[AMarca] + ':1'#10;
  if WineBuono(AWine) then Result := Result + 'wine=' + AWine + #10;
  if AFonte <> '' then Result := Result + 'fonte=' + AFonte + #10;
  Result := Result + 'data=' + FormatDateTime('yyyy-mm-dd', Date) + #10;
end;

function ExeDaInviare(const AFile: string): string;
const Alfanumerico = ['a'..'z', 'A'..'Z', '0'..'9'];
var exe: string; c: Char;
begin
  Result := '';
  exe := ExtractFileName(AFile);
  if (Length(exe) < 5) or (Length(exe) > 100) or not EndsText('.exe', exe) then Exit;
  if not (exe[1] in Alfanumerico) then Exit;
  for c in exe do
    if not (c in Alfanumerico + [' ', '.', '_', '+', '(', ')', '-', '''']) then Exit;
  Result := exe;
end;

function InviaEsitiRicette(const AExe, AVersione: string; ASintomo: TSintomo;
  const AEsiti: TEsitiRicette): Boolean;
const Destinazione = 'https://ita.demicons.it/ricette-travaso/ricevi-esiti.php';
var invio, voce: TJSONObject; esiti: TJSONArray; esito: TEsitoRicetta;
  id: TGUID; codice, c, o: string; n: TNomeRimedio; valido: Boolean;
begin
  Result := False;
  if (AExe = '') or (ExeDaInviare(AExe) <> AExe) or not WineBuono(AVersione) or
    (Length(AEsiti) = 0) or (Length(AEsiti) > 30) then Exit;
  c := ExeSearch('curl', GetEnvironmentVariable('PATH'));
  if (c = '') or (CreateGUID(id) <> 0) then Exit;
  codice := LowerCase(Copy(GUIDToString(id), 2, 36));
  invio := TJSONObject.Create;
  try
    invio.Add('formato', 1);
    invio.Add('invio', codice);
    invio.Add('travaso', AVersione);
    invio.Add('sistema', {$IFDEF DARWIN}'macos'{$ELSE}'linux'{$ENDIF});
    invio.Add('exe', AExe);
    invio.Add('sintomo', Sintomi[ASintomo]);
    esiti := TJSONArray.Create;
    invio.Add('esiti', esiti);
    for esito in AEsiti do
    begin
      valido := False;
      for n in NomiRimedi do
        if n.Nome = esito.Rimedio then
        begin
          valido := True;
          Break;
        end;
      if not valido or not WineBuono(esito.Wine) then Exit;
      voce := TJSONObject.Create;
      esiti.Add(voce);
      voce.Add('rimedio', esito.Rimedio);
      voce.Add('wine', esito.Wine);
      voce.Add('scheda', Marche[esito.Scheda]);
      voce.Add('funziona', esito.Funziona);
    end;
    try
      Result := RunCommand(c, ['--disable', '-fsS', '--proto', '=https',
        '--max-time', '8', '--retry', '1', '--retry-max-time', '9', '--max-filesize', '1024',
        '--header', 'Content-Type: application/json', '--data-binary', invio.AsJSON, '--', Destinazione],
        o) and (Trim(o) = '{"ricevuto":true}');
    except
      on E: EProcess do Result := False;
    end;
  finally
    invio.Free;
  end;
end;

function ScaricaElenco(const AFile: string): Boolean;
var c, o, t, u: string; l: TStringList; nuove: TRicette;
begin
  Result := False;
  c := ExeSearch('curl', GetEnvironmentVariable('PATH'));
  if c = '' then Exit;
  t := AFile + '.' + IntToStr(GetProcessID);
  l := TStringList.Create;
  try
    for u in RicetteUrl do
    try
      if RunCommand(c, ['-fsSL', '--proto', '=https', '--proto-redir', '=https', '--max-time', '15',
        '--max-filesize', IntToStr(Massimo), '-o', t, '--', u + ExtractFileName(AFile)], o) then
      begin
        { Una pagina d'errore del server non deve prendere il posto dell'elenco. }
        l.LoadFromFile(t);
        nuove := nil;
        Result := LeggiElenco(l.Text, quPubblico, nuove, o) and (fpRename(t, AFile) = 0);
      end;
      if Result then Break;
    except
      on E: Exception do Result := False;
    end;
  finally
    l.Free;
    if not Result then DeleteFile(t);
  end;
end;

procedure Prepara;
var k: Integer;
begin
  SetLength(RicetteProgrammi, Length(RicetteInterne));
  for k := 0 to High(RicetteInterne) do RicetteProgrammi[k] := RicetteInterne[k];
end;

initialization
  Prepara;

end.
