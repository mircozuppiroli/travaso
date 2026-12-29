program travaso;

{$mode objfpc}{$H+}

uses
  cthreads, {$IFNDEF DARWIN}cmem, uprima,{$ELSE}uriapri,{$ENDIF} BaseUnix, termio, Interfaces, Forms, ulingua, SysUtils, StrUtils, umain, uanalisi, uprogrammi, umotore, usistema, Process, ufinestre, uappimage, ulinux, {$IFNDEF DARWIN}upacchetti,{$ENDIF} unvidia, uaspetto, uwinget{$IFNDEF DARWIN}, usfondo, urete, Dialogs, Controls{$ENDIF};

{ Prove da terminale, senza finestra:
    travaso --analizza file.exe
    travaso --prova file.exe }
function DaTerminale: Boolean;
var a: TAnalisi; m: TMotore; i: Integer; s, d: string;
begin
  Result := (ParamCount = 2) and ((ParamStr(1) = '--analizza') or (ParamStr(1) = '--prova'));
  if not Result then Exit;
  a := TAnalisi.Create;
  a.Leggi(ExpandFileName(ParamStr(2)));
  WriteLn(a.Nome, ' | ', a.Descrizione);
  if a.Genere = gAppImage then
  begin
    d := NomeTemporaneo;
    a.Nome := LeggiAppImage(a.FilePath, d, False).Nome;
    TogliTemporanea(d);
  end;
  if a.Impossibile <> '' then begin WriteLn('NO: ', a.Impossibile); Exit; end;
  m := TMotore.Create(a, nil);
  if (a.Genere <> gAppImage) and (GetEnvironmentVariable('TRAVASO_SOLO_WINE') = '') then
  begin
    {$IFNDEF DARWIN}
    if a.Genere = gDeb then m.Linux := EsaminaPacco(a.FilePath, paDeb)
    else if a.Genere = gRpm then m.Linux := EsaminaPacco(a.FilePath, paRpm)
    else
    {$ENDIF}
    m.Linux := CercaVersione(a.Nome, a.Azienda, a.FilePath);
    if (m.Linux.Modo = mNessuno) and (m.Linux.Frase <> '') then WriteLn('PACCHETTO: ', m.Linux.Frase);
    if m.Linux.Modo <> mNessuno then WriteLn('LINUX: ', m.Linux.Nome, ' | ', m.Linux.Id, ' | ', m.Linux.Frase, ' | ', m.Linux.Presente);
    { Senza finestra nessuno puo' confermare: nel dubbio resta Windows. }
    if m.Linux.Dubbio and (GetEnvironmentVariable('TRAVASO_SI') = '') then m.Linux := Default(TVersione);
    if (m.Linux.Presente <> '') or (m.Linux.Modo = mUfficiale) then Exit;
  end;
  if (a.Genere in [gStore, gDeb, gRpm]) and (m.Linux.Modo = mNessuno) then Exit;
  m.Pianifica;
  for i := 0 to High(m.Passi) do WriteLn('  - ', m.Passi[i].Testo);
  if m.Informazione <> '' then WriteLn('  i ', m.Informazione);
  for s in m.Avvisi do WriteLn('  ! ', s);
  if ParamStr(1) = '--prova' then
  begin
    m.Vai;
    WriteLn('Riuscito: ', m.Riuscito, ' | ', a.Nome, ' | ', m.Messaggio);
    WriteLn(m.Scheda);
    if not m.Riuscito then ExitCode := 1;
  end;
  m.Free;
  a.Free;
end;

{ Per le prove: "--cerca nome" elenca; "--cerca nome scheda|scarica" fa anche
  quello, sul primo trovato. }
procedure Cerca;
var t: TTrovati; l: TVersioni; s: TScheda; i: Integer; cod: string;

  { La versione in deb dello stesso programma. }
  function Deb(K: Integer): string;
  begin
    Result := '';
    if (K <= High(l)) and l[K].Gemella then Result := 'deb ' + l[K].Id + ' ' + l[K].Versione +
      ' | consigliata ' + IntToStr(Consigliata(l[K - 1], l[K])) + IfThen(l[K - 1].Presente <> '', ' | apri Flatpak') + IfThen(l[K].Presente <> '', ' | apri deb');
  end;

begin
  if (Indirizzo(ParamStr(2), cod) = inNo) and not CatalogoPronto then begin WriteLn('senza catalogo'); Exit; end;
  CercaTutto(ParamStr(2), True, l, t);
  for i in OrdineTrovati(ParamStr(2), l, t) do
    if i < 0 then WriteLn('LINUX ', l[-1 - i].Nome, ' | ', l[-1 - i].Id, ' | dubbio ', l[-1 - i].Dubbio,
      ' | ', Ord(l[-1 - i].Modo), ' ', l[-1 - i].Versione, ' | ', Deb(-i))
    else WriteLn(t[i].Voto, ' ', t[i].Nome, ' | ', t[i].Id, ' | ', t[i].Versione, ' | ', t[i].Autore);
  if (t = nil) or (ParamCount < 3) then Exit;
  try
    s := LeggiScheda(t[0]);
    WriteLn('SCHEDA ', s.Nome, ' ', s.Versione, ' | ', s.Autore, ' | ', s.Tipo, ' | ', s.Dentro, ' | ', s.Url, ' | ', s.Impronta);
    if ParamStr(3) = 'scarica' then WriteLn('FILE ', ScaricaVerificato(s, nil));
  except
    on E: EWinget do WriteLn('ERRORE ', E.Message);
  end;
end;

{ Prende il posto di questo processo: chi lancia da terminale vede l'uscita,
  puo' scrivere e riceve il codice finale. }
procedure EseguiQui(const ADir: string);
var a: array of string; v: array of PChar; i: Integer;
begin
  a := nil;
  SetLength(a, 4 + ParamCount - PosFile);
  a[0] := 'sh';
  a[1] := '-c';
  a[2] := 'TRAVASO_QUI=:qui exec "$0" "$@"';
  a[3] := ADir + '/avvia.sh';
  for i := PosFile + 1 to ParamCount do a[3 + i - PosFile] := ParamStr(i);
  v := nil;
  SetLength(v, Length(a) + 1);
  for i := 0 to High(a) do v[i] := PChar(a[i]);
  v[High(v)] := nil;
  fpExecv('/bin/sh', PPChar(@v[0]));
end;

{ Doppio clic su un programma gia' pronto: si apre e basta. Se il file e'
  cambiato (una versione nuova) si passa dalla finestra. }
function GiaPronto: Boolean;
var d, f: string;
begin
  Result := False;
  if (ParamCount < PosFile) or ((PosFile = 1) and StartsStr('--', ParamStr(1))) then Exit;
  f := ExpandFileName(ParamStr(PosFile));
  if not FileExists(f) then Exit;
  d := DirPronta(f);
  if d = '' then Exit;
  if (PosFile = 2) or (ParamCount > PosFile) or (IsATTY(0) = 1) or (IsATTY(1) = 1) then
    EseguiQui(d);
  ApriProgramma(d);
  Result := True;
end;

{$IFDEF DARWIN}
{ Aperto dal Finder, i messaggi d'errore andrebbero persi: finiscono in un file
  accanto ai dati di Travaso, riscritto a ogni avvio. }
procedure ErroriSuFile;
var h: cint;
begin
  if IsATTY(2) = 1 then Exit;
  ForceDirectories(Dati + 'travaso');
  h := fpOpen(Dati + 'travaso/errori.txt', O_WRONLY or O_CREAT or O_TRUNC, &644);
  if h < 0 then Exit;
  fpDup2(h, 2);
  if h <> 2 then fpClose(h);
end;
{$ENDIF}

{$IFNDEF DARWIN}
{ Il server non risponde: si dice subito, invece di un programma che non si apre. }
procedure ControllaServer(const AScheda: string);
var n: string; pronto: Boolean;
begin
  if ServerPronto(AScheda, n) then fpExit(0);
  Application.Title := 'Travaso';
  Application.Scaled := True;
  Application.Initialize;
  repeat
    if QuestionDlg('Travaso', Tr('Il server «') + n + Tr('» non risponde.') + LineEnding +
      Tr('Controlla che sia acceso e che questo computer sia in rete.'), mtWarning,
      [mrRetry, Tr('Riprova'), 'IsDefault', mrCancel, Tr('Chiudi'), 'IsCancel'], 0) <> mrRetry then fpExit(1);
    Screen.Cursor := crHourGlass;
    pronto := ServerPronto(AScheda, n);
    Screen.Cursor := crDefault;
  until pronto;
  fpExit(0);
end;
{$ENDIF}

procedure ControllaRicette(const AFile, AProva: string);
var no, prova: string; r: TRicettaProgramma;
begin
  RicetteProgrammi := nil;
  prova := '';
  if AProva <> '' then prova := LeggiTutto(AProva);
  if not UsaElenco(LeggiTutto(AFile), no, prova) then begin WriteLn('NON VALIDO'); Flush(Output); fpExit(2); end;
  for r in RicetteProgrammi do
    WriteLn('OK ', r.Exe, ': ', NomeRimedio(r), IfThen(r.Stato <> srConfermata, ', da provare'), IfThen(r.Subito, ', subito'), IfThen(r.Mac, ', anche Mac'));
  WriteLn('ricerca-web=', IfThen(RicercaWeb, 'si', 'no'));
  if no <> '' then Write('SCARTATE'#10, no);
  Flush(Output);
  fpExit(Ord(no <> ''));
end;

{$IFNDEF DARWIN}
{ Il programma che sta per aprirsi ha la finestra a parte: un Travaso senza
  finestra la tiene d'occhio. Senza TRAVASO_ID, che lo farebbe sembrare un
  pezzo del programma. }
procedure FaiVegliare(const APrefix: string);
var p: TProcess; d: string; i: Integer;
begin
  d := Dati + 'travaso/programmi/' + GetEnvironmentVariable('TRAVASO_ID');
  if (GetEnvironmentVariable('TRAVASO_ID') = '') or
    not HaDesktop(APrefix, LeggiIni(d + '/travaso.ini', 'programma', 'exe')) then Exit;
  p := TProcess.Create(nil);
  try
    p.Executable := ParamStr(0);
    p.Parameters.Add('--desktop');
    p.Parameters.Add(d);
    for i := 1 to GetEnvironmentVariableCount do
      if not StartsStr('TRAVASO_ID=', GetEnvironmentString(i)) then p.Environment.Add(GetEnvironmentString(i));
    p.Execute;
  except
    on E: EProcess do ;
  end;
  p.Free;
end;
{$ENDIF}

{$R *.res}

begin
  ImpostaLingua(LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'lingua'));
  { Prima di preparare la finestra: qui non serve. Uscita diretta, perche'
    GTK3 chiuso senza essere mai partito va in errore. }
  if GiaPronto then fpExit(0);
  if (ParamCount >= 2) and (ParamStr(1) = '--cerca') then begin Cerca; Exit; end;
  { Per avvia.sh: la scheda NVIDIA si puo' usare adesso? Un Travaso piu' vecchio
    cerca un ambiente con quel nome e risponde no. }
  if (ParamCount = 2) and (ParamStr(1) = '--aspetto') and (ParamStr(2) = 'nvidia') then
    fpExit(Ord(not NvidiaPronta));
  if (ParamCount = 2) and (ParamStr(1) = '--aspetto') then
  begin
    {$IFNDEF DARWIN} FaiVegliare(ParamStr(2)); {$ELSE} PrimaDiAprire(ParamStr(2)); {$ENDIF}
    fpExit(Ord(not Aspetto(ParamStr(2))));
  end;
  { Per 0_ricette.sh: dice quali ricette di quel file Travaso prende e quali no. }
  if (ParamCount in [2, 3]) and (ParamStr(1) = '--ricette') then ControllaRicette(ParamStr(2), ParamStr(3));
  if (ParamCount = 2) and (ParamStr(1) = '--desktop') then
  begin
    VegliaDesktop(ParamStr(2));
    fpExit(0);
  end;
  CaricaRicette;
  {$IFNDEF DARWIN}
  { Prende il posto del Travaso acceso, se non sta lavorando. }
  if (ParamCount = 2) and (ParamStr(1) = '--nascosto') and (ParamStr(2) = '--subentra') and
    PassaAlPrimo('') then fpExit(0);
  if (ParamCount = 3) and (ParamStr(1) = '--veglia') then
  begin
    Veglia(ParamStr(2), StrToIntDef(ParamStr(3), 0));
    fpExit(0);
  end;
  if (ParamCount = 2) and (ParamStr(1) = '--rete') then
  begin
    { Cosi' un Travaso piu' nuovo aggiorna la protezione anche di chi e' gia' pronto. }
    ProteggiFileInRete(VersioneDi(GetEnvironmentVariable('WINEPREFIX')));
    ControllaServer(ParamStr(2));
  end;
  {$ENDIF}
  {$IFDEF DARWIN} ErroriSuFile; {$ELSE}
  { Se Travaso e' gia' vicino all'orologio, ci pensa lui. }
  if (ParamCount = 0) or ((PosFile = 1) and (ParamCount = 1) and FileExists(ParamStr(1))) then
  begin
    if PassaAlPrimo(IfThen(ParamCount = 1, ExpandFileName(ParamStr(1)))) then fpExit(0);
  end;
  {$ENDIF}
  RequireDerivedFormResource := True;
  Application.Title:='Travaso';
  Application.Scaled:=True;
  Application.Initialize;
  if DaTerminale then Exit;
  if (ParamCount = 2) and (ParamStr(1) = '--rimuovi') then Application.ShowMainForm := False;
  { Partito insieme al computer: solo l'icona, senza finestra. }
  if ParamStr(1) = '--nascosto' then
  begin
    Application.ShowMainForm := False;
    Application.CreateForm(TfMain, fMain);
    fMain.SoloBarra;
    if not Application.Terminated then Application.Run;
    Exit;
  end;
  Application.CreateForm(TfMain, fMain);
  if not Application.ShowMainForm then
  begin
    fMain.RimuoviDaMenu(ParamStr(2));
    Exit;
  end;
  Application.Run;
end.
