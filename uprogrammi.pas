unit uprogrammi;
{ Le ricette per programma: quando la soluzione e' gia' nota, Travaso la usa
  subito invece di provare i rimedi uno alla volta.

  Arrivano da due posti:
    - l'elenco sul server (ricette.txt), che si amplia senza rifare Travaso:
      vedi la cartella "ricette" e lo script 0_ricette.sh;
    - RicetteInterne, qui sotto, per quando l'elenco del server non c'e'.
      Per lo stesso programma vale quella del server.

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
  RicetteUrl = 'https://raw.githubusercontent.com/mircozuppiroli/travaso/main/catalogo/ricette.txt';

type
  TSintomo = (siNero, siMuto, siCaratteri, siLento, siAltro);
  TTipoRimedio = (trDxvk, trRegistro, trWinetricks, trWine, trCaratteri, trDesktop, trIA);

  TRicettaProgramma = record
    Exe: string;
    Sintomo: TSintomo;
    Tipo: TTipoRimedio;
    A, B, C: string;
    Subito: Boolean;
    Mac: Boolean;                // vale anche li'
    Avviso, Consiglio: string;
    AvvisoEn, ConsiglioEn: string;   // solo dal server: le interne passano da Tr
  end;

  TNomeRimedio = record
    Nome: string;                // come si scrive nei file delle ricette
    Tipo: TTipoRimedio;
    A, B, C: string;             // uguali a quelli di RimediNoti in umotore.pas
    Mac: Boolean;
  end;

const
  NomiRimedi: array[0..13] of TNomeRimedio = (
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
    (Nome: 'wine-nuovo'; Tipo: trWine; A: ''; B: ''; C: ''; Mac: True));

  RicetteInterne: array[0..{$IFDEF DARWIN}1{$ELSE}0{$ENDIF}] of TRicettaProgramma = (
    { L'anteprima del video resta coperta di nero (10.1, dicembre 2026). }
    (Exe: 'CapCut.exe'; Sintomo: siNero; Tipo: trDesktop; A: ''; B: ''; C: ''; Subito: True; Mac: False;
     Avviso: 'CapCut ora sta in una finestra a parte. Se l''anteprima è nera, clicca una volta nell''anteprima e una fuori: il video appare. Per ridimensionare clip, testi e adesivi usa il pannello a destra, non le maniglie.';
     Consiglio: 'In CapCut puoi provare a cambiare il formato del progetto (da 16:9 a 9:16 e ritorno) o a spegnere la decodifica hardware in Impostazioni, Prestazione. Può non bastare.';
     AvvisoEn: ''; ConsiglioEn: '')
    {$IFDEF DARWIN},
    { Sul Mac Wine 11.0 si blocca pochi secondi dopo l'avvio e la finestra non
      risponde piu' ai clic; con 11.23 no (10.1, dicembre 2026). }
    (Exe: 'CapCut.exe'; Sintomo: siAltro; Tipo: trWine; A: ''; B: ''; C: ''; Subito: True; Mac: True;
     Avviso: ''; Consiglio: ''; AvvisoEn: ''; ConsiglioEn: '')
    {$ENDIF});

var
  { Quelle in uso. Si cambiano solo quando nessun lavoro e' in corso. }
  RicetteProgrammi: array of TRicettaProgramma;

{ La ricetta di quel programma, o -1. AExe puo' avere anche la cartella. }
function RicettaProgramma(const AExe: string): Integer;
{ Il rimedio di quella ricetta, come si scrive nei file. }
function NomeRimedio(const R: TRicettaProgramma): string;
{ I testi, nella lingua di Travaso. }
function AvvisoDi(const R: TRicettaProgramma): string;
function ConsiglioDi(const R: TRicettaProgramma): string;
{ Mette in uso l'elenco del server, con le interne per i programmi che non ha.
  Falso, e resta tutto com'era, se il testo non e' un elenco di ricette.
  AScartate: perche' una ricetta non e' stata presa. }
function UsaElenco(const ATesto: string; out AScartate: string): Boolean;
{ Scarica l'elenco intero: il server non sa per quale programma serve. }
function ScaricaElenco(const AFile: string): Boolean;

implementation

uses Classes, SysUtils, StrUtils, IniFiles, Process, BaseUnix, ulingua;

const
  Testata = 'travaso-ricette';
  Massimo = 262144;

function RicettaProgramma(const AExe: string): Integer;
begin
  for Result := 0 to High(RicetteProgrammi) do
    if SameText(ExtractFileName(AExe), RicetteProgrammi[Result].Exe)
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

function UsaElenco(const ATesto: string; out AScartate: string): Boolean;
const Sintomi: array[TSintomo] of string = ('nero', 'muto', 'caratteri', 'lento', 'altro');
var
  s: TStringStream; ini: TMemIniFile; l: TStringList; nome, v, no: string; r: TRicettaProgramma;
  nuove: array of TRicettaProgramma; n: TNomeRimedio; t: TSintomo; k: Integer; trovato, gia: Boolean;
begin
  Result := False;
  AScartate := '';
  if (Length(ATesto) > Massimo) or not StartsStr('[' + Testata + ']', TrimLeft(ATesto)) then Exit;
  nuove := nil;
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
      if (nome = Testata) or (Length(nuove) >= 1000) then Continue;
      r := Default(TRicettaProgramma);
      no := '';
      r.Exe := nome;
      if (Length(nome) > 100) or not EndsText('.exe', nome) or (Pos('/', nome) + Pos('\', nome) > 0) then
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
      r.Subito := SameText(Trim(ini.ReadString(nome, 'subito', '')), 'si');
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
      SetLength(nuove, Length(nuove) + 1);
      nuove[High(nuove)] := r;
    end;
  finally
    ini.Free;
    l.Free;
    s.Free;
  end;
  for r in RicetteInterne do
  begin
    gia := False;
    for k := 0 to High(nuove) do
      { Sul Mac quella del server conta solo se e' anche per il Mac. }
      if SameText(nuove[k].Exe, r.Exe) {$IFDEF DARWIN} and nuove[k].Mac {$ENDIF} then gia := True;
    if gia then Continue;
    SetLength(nuove, Length(nuove) + 1);
    nuove[High(nuove)] := r;
  end;
  RicetteProgrammi := nuove;
  Result := True;
end;

function ScaricaElenco(const AFile: string): Boolean;
var c, o, t: string; f: TFileStream; n: Integer;
begin
  Result := False;
  c := ExeSearch('curl', GetEnvironmentVariable('PATH'));
  if c = '' then Exit;
  t := AFile + '.' + IntToStr(GetProcessID);
  try
    if not RunCommand(c, ['-fsSL', '--proto', '=https', '--proto-redir', '=https', '--max-time', '15',
      '--max-filesize', IntToStr(Massimo), '-o', t, '--', RicetteUrl], o) then begin DeleteFile(t); Exit; end;
    f := TFileStream.Create(t, fmOpenRead);
    try
      SetLength(o, Length('[' + Testata + ']'));
      n := f.Read(o[1], Length(o));
      { Una pagina d'errore del server non deve prendere il posto dell'elenco. }
      if (f.Size > Massimo) or (n <> Length(o)) or (o <> '[' + Testata + ']') then n := -1;
    finally
      f.Free;
    end;
    Result := (n > 0) and (fpRename(t, AFile) = 0);
  except
    on E: Exception do Result := False;
  end;
  if not Result then DeleteFile(t);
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
