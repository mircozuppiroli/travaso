unit umain;
{ La finestra di Travaso: trascini, leggi cosa verra' fatto, un pulsante. }

{$mode objfpc}{$H+}

interface

uses
  ulingua, Classes, SysUtils, StrUtils, Math, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Menus, Process, Clipbrd, LCLIntf, LCLType, uanalisi, uprogrammi, umotore, usistema, ufinestre,
  uappimage, ulinux, usaluto, uwinget{$IFDEF DARWIN}, umac{$ELSE}, upacchetti, usfondo, urete{$ENDIF};

type
  TLavoro = class(TThread)
  protected
    procedure Execute; override;
  public
    Motore: TMotore;
  end;

  { Cerca nei cataloghi, legge la scheda o scarica, senza fermare la finestra. }
  TCosa = (cosaCerca, cosaScheda, cosaScarica, cosaPagina);
  TRicerca = class(TThread)
  private
    FFatti, FTotale: Int64;
    Generiche: Boolean;
    procedure MostraAvanti;
    procedure MettiIcone;
    function Avanza(AFatti, ATotale: Int64): Boolean;
  protected
    procedure Execute; override;
  public
    Cosa: TCosa;
    Nome, Errore, Risultato: string;
    Linux: TVersioni;
    Trovati: TTrovati;
    Scelto: TTrovato;
    Scheda: TScheda;
    Basta: Boolean;
  end;

  TGruppoCerca = (gcWindows, gcDistro, gcFlatpak, gcAppImage, gcAltri);

  { Scarica l'elenco delle ricette senza far aspettare nessuno. }
  TElencoRicette = class(TThread)
  protected
    procedure Execute; override;
  end;

  TfMain = class(TForm)
    btnAltro: TButton;
    btnVai: TButton;
    dlgApri: TOpenDialog;
    imgIcona: TImage;
    lblElenco: TLabel;
    lblEsito: TLabel;
    lblNome: TLabel;
    lblTipo: TLabel;
    pbInvito: TPaintBox;
    pbPassi: TPaintBox;
    pbAvanza: TProgressBar;
    pnlSopra: TPanel;
    pnlBarra: TPanel;
    pnlCasa: TPanel;
    pnlElenco: TPanel;
    pnlProg: TPanel;
    sbElenco: TScrollBox;
    procedure btnAltroClick(Sender: TObject);
    procedure btnDettagliClick(Sender: TObject);
    procedure btnVaiClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure FormShow(Sender: TObject);
    procedure pbInvitoClick(Sender: TObject);
    procedure pbInvitoPaint(Sender: TObject);
    procedure pbPassiPaint(Sender: TObject);
  private
    FAnalisi: TAnalisi;
    FMotore: TMotore;
    FLavoro: TLavoro;
    FFinito: Boolean;
    FAvviso: string;
    FNotizia: string;          // un avviso che non e' un errore: non va in rosso
    FAttesa: TDateTime;        // aperta la pagina di un'AppImage: la si aspetta in Scaricati
    FPrimaCercato: Integer;    // quanto era lungo il testo in Cerca
    FElenco: TProgrammi;
    FLargo: Integer;
    FDomanda, FDomandaSi, FDomandaNo: string;
    FRisposta: Boolean;
    FLinux: TVersione;
    btnAltra: TButton;       // chi vuole comunque la versione Windows
    lblDettagli: TLabel;
    pnlRiga: TPanel;         // tra l'elenco e la barra
    edCerca: TEdit;
    btnInstallate, btnMenu, btnChiudi: TButton;
    mnu: TPopupMenu;
    miDiretti: TMenuItem;
    miWeb: TMenuItem;
    FVediPassi: Boolean;
    {$IFDEF DARWIN}
    FSfondo: Pointer;        // la vista che fa da sfondo alla barra
    FDalFinder: Boolean;
    miDoppio: TMenuItem;
    {$ELSE}
    FDatiRete: TDatiRete;
    FArrivati: TStringList;  // programmi appena comparsi in Scaricati
    {$ENDIF}
    FEsci: Boolean;
    FBarra: TTrayIcon;       // Mac: nella barra in alto; Linux: vicino all'orologio
    mnuBarra: TPopupMenu;
    miAvvio: TMenuItem;
    FAperto: Boolean;        // l'elenco sopra la barra
    FAltoElenco: Integer;
    FSpostata: Boolean;      // l'utente l'ha fatta scorrere di lato
    FPresa: TPoint;
    FPresaX: Integer;
    FPosto: TPoint;          // dove deve stare
    tmPosto: TTimer;
    tmAccesi: TTimer;        // guarda quali programmi sono aperti
    FApri, FValuta: array of TButton;
    FChiude: array of Integer;   // 0 no; 1.. = secondi da quando l'ho chiesto; -1 = non risponde
    FRicette: TThread;
    FRicetteQuando: TDateTime;
    FGiriPosto: Integer;
    mnuSintomi: TPopupMenu;
    FDaValutare: Integer;
    FAspetto: Boolean;       // il programma e' aperto: va meglio?
    FRiprovo: Boolean;       // non si e' aperto: riprovo?
    FScelta: Integer;        // -1 = non ha ancora risposto
    tmApre: TTimer;
    FApreId, FApre: string;  // il programma che si sta aprendo
    FApreGiri, FApreErrori: Integer;
    FApreCome: (acWindows, acAppImage, acLinux);
    FRicerca: TRicerca;
    FTrovati: TTrovati;
    FTrovateLinux: TVersioni;
    FApertiCerca: set of TGruppoCerca;
    FGruppiCerca: array[TGruppoCerca] of TButton;
    FScheda: TScheda;        // Url <> '': programma Windows da scaricare
    FScaricato: string;      // il file preso dal catalogo
    procedure Testi;
    procedure Allarga;
    procedure LinguaClick(Sender: TObject);
    procedure LinguaDopo(Data: PtrInt);
    procedure MettiBarra;
    procedure RifaiBarra;
    procedure Mostra;
    procedure Nascondi;
    procedure MostraClick(Sender: TObject);
    procedure EsciClick(Sender: TObject);
    procedure ScegliFileClick(Sender: TObject);
    procedure ProgrammaClick(Sender: TObject);
    procedure AvvioClick(Sender: TObject);
    {$IFNDEF DARWIN}
    function Richiesta(const AFile: string; AStessa: Boolean): Boolean;
    procedure Arrivato(const AFile: string);
    procedure PreparaArrivato(const AFile: string);
    procedure ArrivatoClick(Sender: TObject);
    {$ENDIF}
    {$IFDEF DARWIN}
    procedure DoppioClick(Sender: TObject);
    procedure AperturaFile(Sender: TObject; const FileNames: array of string);
    procedure FineSessione(var Cancel: Boolean);
    procedure Dock;
    {$ENDIF}
    procedure Disponi;
    procedure PostoTic(Sender: TObject);
    procedure Angoli;
    procedure InstallateClick(Sender: TObject);
    procedure MenuClick(Sender: TObject);
    procedure ChiudiClick(Sender: TObject);
    procedure RegistroClick(Sender: TObject);
    procedure Prendi(Sender: TObject; B: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure Sposta(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure Trascinabile(const A: array of TControl);
    procedure ValutaClick(Sender: TObject);
    procedure CartellaClick(Sender: TObject);
    procedure SintomoClick(Sender: TObject);
    function Meglio: TMeglio;
    procedure MostraMeglio;
    function NonAperto: TMeglio;
    procedure MostraNonAperto;
    procedure Apri(const ADir, ANome: string);
    procedure ApreTic(Sender: TObject);
    procedure AccesiTic(Sender: TObject);
    procedure ChiudiClick(I: Integer);
    procedure RicetteArrivate(Sender: TObject);
    procedure CercaClick(Sender: TObject);
    procedure CercaDopo(Data: PtrInt);
    procedure Scegli(I: Integer);
    procedure CercaTasto(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure CercaCambia(Sender: TObject);
    procedure Avvia(ACosa: TCosa);
    procedure RicercaFinita(Sender: TObject);
    procedure MostraTrovati;
    procedure GruppoCercaClick(Sender: TObject);
    procedure GruppoCercaDopo(Data: PtrInt);
    {$IFNDEF DARWIN}
    procedure ApriDownloadAppImage(const AUrl: string);
    {$ENDIF}
    procedure ScegliClick(Sender: TObject);
    procedure PaginaClick(Sender: TObject);
    procedure PresentaScheda;
    procedure SvuotaElenco;
    procedure AltoElenco(H: Integer);
    function Riga(I: Integer; const ANome, ASotto, AIcona: string; ALibero: Integer = 170; ATagPagina: Integer = MaxInt): TPanel;
    function Tasto(ARiga: TPanel; const S: string; ADestra, ATag: Integer; AClic: TNotifyEvent;
      ALargo: Integer = 100): TButton;
    procedure DirettiClick(Sender: TObject);
    procedure WebClick(Sender: TObject);
    procedure AltraClick(Sender: TObject);
    procedure Presenta;
    procedure Casa;
    procedure CasaDopo(Data: PtrInt);
    procedure Aspetta;
    function Togli(const ADir, ANome: string): Boolean;
    procedure ApriClick(Sender: TObject);
    procedure RimuoviClick(Sender: TObject);
    procedure RimettiClick(Sender: TObject);
    procedure VociTolte(Data: PtrInt);
    procedure Carica(const AFile: string; const ANome: string = '');
    procedure Libera;
    procedure Cambiato;
    procedure Ridisegna;
    procedure Finito(Sender: TObject);
    function Chiedi(const S, ASi, ANo: string): Boolean;
    procedure ChiediOra;
    {$IFNDEF DARWIN}
    function ChiediRete(var D: TDatiRete): Boolean;
    procedure ChiediReteOra;
    {$ENDIF}
    procedure RifaiMotore;
    function Rimuovi(const P: TProgramma): Boolean;
  public
    { Dal menu del sistema: tasto destro sul programma, Rimuovi. }
    procedure RimuoviDaMenu(const AId: string);
    procedure SoloBarra;     // senza finestra
  end;

var
  fMain: TfMain;

implementation

{$IFDEF LCLGtk3}
uses LazGtk3, LazGdk3, LazGObject2, Gtk3Widgets;
{$ENDIF}

{$R *.lfm}

const
  Verde = TColor($5AA83A);

{$IFDEF DARWIN}
function sel_registerName(N: PChar): Pointer; cdecl; external 'objc';
procedure objc_msgSend; cdecl; external 'objc';
type
  TObjP = function(O, S: Pointer): Pointer; cdecl;
  TObjB = procedure(O, S: Pointer; B: ByteBool); cdecl;
  TObjD = procedure(O, S: Pointer; D: Double); cdecl;
  TRettangolo = record X, Y, W, H: Double; end;
  TObjQuadro = procedure(O, S: Pointer; R: TRettangolo); cdecl;
  TObjV = procedure(O, S: Pointer; V: Pointer; Dove: PtrInt; Chi: Pointer); cdecl;
  TObjI = procedure(O, S: Pointer; I: PtrInt); cdecl;
  TObjR = function(O, S: Pointer): Double; cdecl;
  TObjPP = function(O, S, P: Pointer): Pointer; cdecl;
  TObjO = procedure(O, S, P: Pointer); cdecl;

function objc_getClass(N: PChar): Pointer; cdecl; external 'objc';

{ I colori di sistema si leggono secondo il tema di Travaso in questo momento:
  fuori dal disegno il Mac darebbe quelli del tema chiaro. }
procedure TemaDelMac;
var a: Pointer;
begin
  a := TObjP(@objc_msgSend)(objc_getClass('NSApplication'), sel_registerName('sharedApplication'));
  a := TObjP(@objc_msgSend)(a, sel_registerName('effectiveAppearance'));
  if a <> nil then
    TObjO(@objc_msgSend)(objc_getClass('NSAppearance'), sel_registerName('setCurrentAppearance:'), a);
end;
{$ENDIF}

{ Il tema del sistema e' scuro? }
function Scuro: Boolean;
var c: TColor;
begin
  {$IFDEF DARWIN} TemaDelMac; {$ENDIF}
  c := ColorToRGB(clWindow);
  Result := Red(c) + Green(c) + Blue(c) < 384;
end;

{ Rosso leggibile su entrambi i temi. }
function Rosso: TColor;
begin
  if Scuro then Result := TColor($7A7AF0) else Result := TColor($3030C8);
end;

{ Una via di mezzo tra due colori, per i bordi leggeri. }
function Misto(A, B: TColor; Quanto: Integer): TColor;
begin
  {$IFDEF DARWIN} TemaDelMac; {$ENDIF}
  A := ColorToRGB(A); B := ColorToRGB(B);
  Result := RGBToColor((Red(A) * (100 - Quanto) + Red(B) * Quanto) div 100,
    (Green(A) * (100 - Quanto) + Green(B) * Quanto) div 100,
    (Blue(A) * (100 - Quanto) + Blue(B) * Quanto) div 100);
end;

{ Le scritte meno importanti, ma sempre leggibili. }
function Tenue: TColor;
begin
  Result := Misto(clWindowText, clBtnFace, 40);
end;

{ Il colore scelto dall'utente per il suo sistema. }
function Accento: TColor;
{$IFDEF LCLGtk3}
var c: PGtkStyleContext; k: TGdkRGBA;
begin
  Result := TColor($C87828);
  c := gtk_style_context_new;
  gtk_style_context_set_screen(c, gdk_screen_get_default);
  FillChar(k, SizeOf(k), 0);
  if gtk_style_context_lookup_color(c, 'accent_bg_color', @k) or
    gtk_style_context_lookup_color(c, 'theme_selected_bg_color', @k) then
    Result := RGBToColor(Round(k.red * 255), Round(k.green * 255), Round(k.blue * 255));
  g_object_unref(PGObject(c));
  { Un colore troppo chiaro su sfondo chiaro non si vedrebbe. }
  if not Scuro and (Red(Result) + Green(Result) + Blue(Result) > 480) then
    Result := Misto(Result, clWindowText, 35);
end;
{$ELSE}
{$IFDEF DARWIN}
var c: Pointer;
begin
  c := TObjP(@objc_msgSend)(objc_getClass('NSColor'), sel_registerName('controlAccentColor'));
  c := TObjPP(@objc_msgSend)(c, sel_registerName('colorUsingColorSpace:'),
    TObjP(@objc_msgSend)(objc_getClass('NSColorSpace'), sel_registerName('sRGBColorSpace')));
  if c = nil then Exit(ColorToRGB(clHighlight));
  Result := RGBToColor(Round(TObjR(@objc_msgSend)(c, sel_registerName('redComponent')) * 255),
    Round(TObjR(@objc_msgSend)(c, sel_registerName('greenComponent')) * 255),
    Round(TObjR(@objc_msgSend)(c, sel_registerName('blueComponent')) * 255));
end;
{$ELSE}
begin
  Result := ColorToRGB(clHighlight);
end;
{$ENDIF}
{$ENDIF}

procedure TLavoro.Execute;
begin
  Motore.Vai;
end;

const
  Largo = 800;
  AltaBarra = 92;
  Alt = 52;                  // una riga dell'elenco
  { Nell'ordine di TSintomo. }
  Sintomi: array[0..4] of string = ('Si vede nero o male', 'Non si sente',
    'Caratteri strani', 'È lento o si blocca', 'Altro...');

function Invito: string;
begin
  Result := {$IFDEF DARWIN}Tr('Trascina qui un programma Windows'){$ELSE}Tr('Trascina qui un programma Windows, un''AppImage o un .deb'){$ENDIF};
end;

{ Il riquadro cresce se l'invito non ci sta, e con lui tutta la finestra: la
  larghezza della scritta dipende dalla lingua e dal carattere del computer. }
procedure TfMain.Allarga;
var b: TBitmap; n: Integer;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font := pbInvito.Font;
    b.Canvas.Font.Height := -13;
    n := b.Canvas.TextWidth(Invito) + 56 + 16;
  finally
    b.Free;
  end;
  if n < 356 then n := 356;
  pbInvito.Width := n;
  edCerca.Left := n + 32;
  btnInstallate.Left := n + 214;
  btnMenu.Left := n + 344;
  btnChiudi.Left := n + 388;
  FLargo := n + 444;
end;

{ I testi che non cambiano mentre si lavora, nella lingua scelta. }
procedure TfMain.Testi;

  function Aggiungi(APadre: TMenuItem; const S: string; AClic: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(mnu);
    Result.Caption := S;
    Result.OnClick := AClic;
    APadre.Add(Result);
  end;

  function Voce(const S: string; AClic: TNotifyEvent): TMenuItem;
  begin
    Result := Aggiungi(mnu.Items, S, AClic);
  end;

const
  Lingue: array[0..2] of string = ('', 'it', 'en');
var i: Integer; l, v: TMenuItem; s: string;
begin
  edCerca.TextHint := Tr('Clicca e cerca applicazioni');
  edCerca.Hint := {$IFDEF DARWIN}''{$ELSE}Tr('Scrivi un nome, o incolla l''indirizzo della pagina di Flathub o AppImageHub'){$ENDIF};
  edCerca.ShowHint := edCerca.Hint <> '';
  btnInstallate.Caption := Tr('Installate');
  btnMenu.Hint := Tr('Opzioni');
  pbInvito.Hint := Tr('Trascina qui un programma, o fai clic');
  pbInvito.ShowHint := True;
  Allarga;
  btnAltra.Caption := Tr('Versione Windows');
  btnVai.Caption := Tr('Installa');
  btnAltro.Caption := Tr('Indietro');
  lblDettagli.Caption := Tr('Dettagli');
  dlgApri.Title := Tr('Scegli il programma');
  dlgApri.Filter := Tr('Programmi') + '|*.exe;*.EXE;*.msi;*.MSI;*.msix;*.msixbundle;*.appx;*.AppImage;*.appimage' + {$IFNDEF DARWIN}';*.deb;*.rpm' +{$ENDIF} '|' +
    Tr('Tutti i file') + '|*';
  for i := 0 to High(Sintomi) do mnuSintomi.Items[i].Caption := Tr(Sintomi[i]);
  FreeAndNil(mnu);
  mnu := TPopupMenu.Create(Self);
  Voce('Travaso ' + VersioneTravaso, nil).Enabled := False;
  Voce('-', nil);
  { Il clic diretto sui .exe e' una funzione del nucleo di Linux. }
  {$IFDEF DARWIN}
  btnChiudi.Hint := Tr('Nascondi: Travaso resta nella barra in alto');
  Voce(Tr('Mostra il registro degli errori'), @RegistroClick);
  if AppInstallata <> '' then
  begin
    miDoppio := Voce(Tr('Apri i file .exe con Travaso (doppio clic)'), @DoppioClick);
    miAvvio := Voce(Tr('Avvia Travaso insieme al Mac'), @AvvioClick);
  end;
  {$ELSE}
  btnChiudi.Hint := Tr('Chiudi: Travaso resta vicino all''orologio');
  miDiretti := Voce(Tr('Apri i file .exe anche dal terminale (chiede la password)'), @DirettiClick);
  miAvvio := Voce(Tr('Avvia Travaso insieme al computer'), @AvvioClick);
  miWeb := Voce(Tr('Cerca le soluzioni anche sul web (manda solo il nome del programma)'), @WebClick);
  {$ENDIF}
  { In tutte e due le lingue: la cerca chi non capisce quella in uso. }
  l := Voce('Lingua / Language', nil);
  s := LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'lingua');
  for i := 0 to 2 do
  begin
    v := Aggiungi(l, IfThen(i = 0, Tr('Come il computer'), IfThen(i = 1, 'Italiano', 'English')), @LinguaClick);
    v.Hint := Lingue[i];
    v.RadioItem := True;
    v.Checked := s = Lingue[i];
  end;
  Voce(Tr('Esci da Travaso'), @EsciClick);
end;

procedure TfMain.LinguaClick(Sender: TObject);
var s: string;
begin
  s := TMenuItem(Sender).Hint;
  ForceDirectories(Dati + 'travaso');
  ScriviIniIn(Dati + 'travaso/travaso.ini', 'travaso', 'lingua', s);
  ImpostaLingua(s);
  Application.QueueAsyncCall(@LinguaDopo, 0);   // il menu si rifa' quando e' chiuso
end;

procedure TfMain.LinguaDopo(Data: PtrInt);
begin
  Testi;
  RifaiBarra;
  FAvviso := '';
  RegistraTravaso('');
  Casa;
  pbInvito.Invalidate;
end;

procedure TfMain.FormCreate(Sender: TObject);

  function Bottone(AParent: TWinControl; const S: string; X, W: Integer; AClic: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := AParent;
    Result.Caption := S;
    Result.SetBounds(X, 29, W, 34);
    Result.OnClick := AClic;
  end;

var i: Integer;
begin
  edCerca := TEdit.Create(Self);
  edCerca.Parent := pnlCasa;
  edCerca.SetBounds(388, 32, 170, 28);
  edCerca.OnKeyDown := @CercaTasto;
  edCerca.OnChange := @CercaCambia;
  btnInstallate := Bottone(pnlCasa, '', 570, 124, @InstallateClick);
  btnMenu := Bottone(pnlCasa, #$E2#$9A#$99, 700, 40, @MenuClick);        // ingranaggio
  btnMenu.ShowHint := True;
  btnChiudi := Bottone(pnlBarra, #$E2#$9C#$95, Largo - 56, 40, @ChiudiClick);
  { I due pannelli si fermano prima della X: quando uno compare, GTK lo mette
    sopra a tutto e il clic sulla X se lo prendeva lui. }
  pnlCasa.BorderSpacing.Right := 58;
  pnlProg.BorderSpacing.Right := 58;
  btnChiudi.ShowHint := True;
  mnu := TPopupMenu.Create(Self);
  btnAltra := Bottone(pnlProg, '', 0, 150, @AltraClick);
  btnAltra.Hide;
  lblDettagli := TLabel.Create(Self);
  lblDettagli.Parent := pnlProg;
  lblDettagli.Font.Height := -12;
  lblDettagli.Font.Style := [fsUnderline];
  lblDettagli.Font.Color := Tenue;
  lblTipo.Font.Color := Tenue;
  lblDettagli.Cursor := crHandPoint;
  lblDettagli.OnClick := @btnDettagliClick;
  pnlRiga := TPanel.Create(Self);
  pnlRiga.Parent := pnlSopra;
  pnlRiga.BevelOuter := bvNone;
  pnlRiga.Height := 1;
  pnlRiga.Align := alBottom;
  pnlRiga.Color := Misto(clBtnFace, clWindowText, 18);
  Trascinabile([pnlBarra, pnlCasa, pnlProg, imgIcona, lblNome, lblTipo, lblEsito, lblElenco]);
  mnuSintomi := TPopupMenu.Create(Self);
  for i := 0 to High(Sintomi) do
  begin
    mnuSintomi.Items.Add(TMenuItem.Create(Self));
    mnuSintomi.Items[i].Tag := i;
    mnuSintomi.Items[i].OnClick := @SintomoClick;
  end;
  Testi;
  tmApre := TTimer.Create(Self);
  tmApre.Enabled := False;
  tmApre.Interval := 500;
  tmApre.OnTimer := @ApreTic;
  tmPosto := TTimer.Create(Self);
  tmPosto.Enabled := False;
  tmPosto.Interval := 30;
  tmPosto.OnTimer := @PostoTic;
  tmAccesi := TTimer.Create(Self);
  tmAccesi.Interval := 1000;
  tmAccesi.OnTimer := @AccesiTic;
  RimediInterrotti;
  FAvviso := '';
  {$IFDEF DARWIN}
  { Sul Mac sta sotto la barra dei menu, e quello che si apre scende. }
  pnlBarra.Align := alTop;
  pnlRiga.Align := alTop;
  {$ELSE}
  FArrivati := TStringList.Create;
  {$ENDIF}
  Disponi;
end;

{ La finestra e' ancorata alla barra del sistema: si puo' solo far scorrere di
  lato, prendendola da un punto vuoto. }
procedure TfMain.Trascinabile(const A: array of TControl);
var c: TControl;
begin
  for c in A do
  begin
    TPanel(c).OnMouseDown := @Prendi;
    TPanel(c).OnMouseMove := @Sposta;
  end;
end;

procedure TfMain.Prendi(Sender: TObject; B: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FPresaX := Mouse.CursorPos.X;
  FPresa := Point(FPresaX - Left, 0);
end;

procedure TfMain.Sposta(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if not (ssLeft in Shift) then Exit;
  { Un clic con la mano poco ferma non e' uno spostamento. }
  if not FSpostata and (Abs(Mouse.CursorPos.X - FPresaX) < 8) then Exit;
  FSpostata := True;
  x := Mouse.CursorPos.X - FPresa.X;
  FPosto.X := x;
  if x <> Left then SetBounds(x, FPosto.Y, Width, Height);
end;

{ Quanto e' alta una scritta che va a capo in quello spazio. }
function AltaScritta(ALabel: TLabel; const S: string; W: Integer): Integer;
var b: TBitmap; r: TRect;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font := ALabel.Font;
    r := Rect(0, 0, W, 0);
    DrawText(b.Canvas.Handle, PChar(S), Length(S), r, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX);
    Result := r.Bottom + 4;
  finally
    b.Free;
  end;
end;

function LargaScritta(ALabel: TLabel): Integer;
var b: TBitmap;
begin
  b := TBitmap.Create;
  try
    b.Canvas.Font := ALabel.Font;
    Result := b.Canvas.TextWidth(ALabel.Caption) + 6;
  finally
    b.Free;
  end;
end;

{ Tutte le misure in un posto solo: la barra sta appoggiata al pannello e
  quello che si apre cresce verso l'alto. }
procedure TfMain.Disponi;
var x, y, w, n, hb, hs: Integer; b: TButton; a: TRect; lavora: Boolean;
{$IFDEF DARWIN}
var q: TRettangolo;
{$ENDIF}
begin
  if btnChiudi = nil then Exit;
  hb := AltaBarra;
  if pnlProg.Visible then
  begin
    lavora := (FLavoro <> nil) or ((FRicerca <> nil) and (FRicerca.Cosa = cosaScarica));
    btnVai.Visible := not lavora or FAspetto;
    x := btnChiudi.Left - 10;
    for b in [btnVai, btnAltra, btnAltro] do
      if b.Visible then
      begin
        Dec(x, b.Width);
        b.Left := x;
        Dec(x, 8);
      end;
    w := x - 76 - 4;
    n := AltaScritta(lblEsito, lblEsito.Caption, w);
    y := 25 + n;
    if pbAvanza.Visible then Inc(y, 14);
    if y + 24 > hb then hb := y + 24;
    y := (hb - y) div 2;
    n := LargaScritta(lblNome);
    if n > w then n := w;
    lblNome.SetBounds(76, y - 3, n, 27);
    x := 76 + n + 6;
    n := LargaScritta(lblTipo);
    if n > 76 + w - x - 60 then n := 0;          // mezza parola non serve
    if n < 0 then n := 0;
    lblTipo.SetBounds(x, y + 3, n, 16);
    lblDettagli.SetBounds(x + n + 6, y + 3, lblDettagli.Width, 16);
    lblEsito.SetBounds(76, y + 25, w, AltaScritta(lblEsito, lblEsito.Caption, w));
    pbAvanza.SetBounds(76, lblEsito.Top + lblEsito.Height + 2, w, 8);
    imgIcona.Top := (hb - imgIcona.Height) div 2;
    for b in [btnVai, btnAltra, btnAltro] do b.Top := (hb - b.Height) div 2;
  end
  else if FAvviso <> '' then
  begin
    n := AltaScritta(lblEsito, FAvviso, pbInvito.Width - 70) + 70;
    if n > hb then hb := n;
  end;
  pbInvito.Height := hb - 28;
  edCerca.Top := (hb - edCerca.Height) div 2;
  btnInstallate.Top := (hb - btnInstallate.Height) div 2;
  btnMenu.Top := btnInstallate.Top;
  btnChiudi.Top := btnInstallate.Top;

  hs := 0;
  pbPassi.Visible := pnlProg.Visible and FVediPassi and (FMotore <> nil);
  pnlElenco.Visible := pnlCasa.Visible and FAperto;
  if pbPassi.Visible then hs := Length(FMotore.Passi) * 30 + 24
  else if pnlElenco.Visible then hs := FAltoElenco + 18;
  pnlSopra.Visible := hs > 0;

  a := Monitor.WorkareaRect;
  if a.Height <= 0 then a := Screen.WorkAreaRect;
  if hs + hb > a.Height - 40 then hs := a.Height - 40 - hb;
  { Sempre attaccata alla barra del sistema: la posizione si calcola da quella,
    mai da dov'era prima, altrimenti a ogni cambio di altezza scivola. }
  x := a.Left + (a.Width - FLargo) div 2;
  if FSpostata then x := EnsureRange(FPosto.X, a.Left, Max(a.Left, a.Right - FLargo));
  pnlBarra.Height := hb;
  y := {$IFDEF DARWIN}a.Top + 8{$ELSE}a.Bottom - 8 - hs - hb{$ENDIF};
  FPosto := Point(x, y);
  SetBounds(x, y, FLargo, hs + hb);
  FGiriPosto := 0;
  tmPosto.Enabled := True;
  {$IFDEF DARWIN}
  { Il Mac puo' passare da chiaro a scuro mentre Travaso e' aperto. }
  lblDettagli.Font.Color := Tenue;
  lblTipo.Font.Color := Tenue;
  pnlRiga.Color := Misto(clBtnFace, clWindowText, 18);
  { Lo sfondo e l'ombra seguono la forma nuova. }
  if FSfondo <> nil then
  begin
    q.X := 0; q.Y := 0; q.W := Width; q.H := Height;
    TObjQuadro(@objc_msgSend)(FSfondo, sel_registerName('setFrame:'), q);
    TObjP(@objc_msgSend)(TObjP(@objc_msgSend)(Pointer(Handle), sel_registerName('window')), sel_registerName('invalidateShadow'));
  end;
  {$ENDIF}
  pbInvito.Invalidate;
  pbPassi.Invalidate;
end;

{ Quando la finestra si accorcia, il gestore delle finestre la sposta mentre e'
  ancora alta: per non farla uscire dallo schermo la ferma prima, e resterebbe
  li', ogni volta un po' piu' su. Si ricontrolla finche' non e' al suo posto. }
procedure TfMain.PostoTic(Sender: TObject);
{$IFDEF LCLGtk3}
var w: PGtkWindow; x, y, larga, alta: LongInt;
begin
  Inc(FGiriPosto);
  if not Visible or (FGiriPosto > 15) then begin tmPosto.Enabled := False; Exit; end;
  w := PGtkWindow(TGtk3Widget(Handle).Widget);
  gtk_window_get_position(w, @x, @y);
  gtk_window_get_size(w, @larga, @alta);
  if (alta = Height) and ((x <> FPosto.X) or (y <> FPosto.Y)) then
    gtk_window_move(w, FPosto.X, FPosto.Y);
end;
{$ELSE}
begin
  tmPosto.Enabled := False;
end;
{$ENDIF}

{$IFDEF DARWIN}
{ Angoli tondi e ombra, come le finestre del Mac. }
procedure TfMain.Angoli;
var v, w, b: Pointer; r: TRettangolo;

  function S(const N: string): Pointer;
  begin
    Result := sel_registerName(PChar(N));
  end;

begin
  v := Pointer(Handle);
  w := TObjP(@objc_msgSend)(v, S('window'));
  if w = nil then Exit;
  v := TObjP(@objc_msgSend)(w, S('contentView'));
  { Lo sfondo e' una vista vera, sotto a tutto: il colore dato al solo strato
    grafico spariva, e il Mac faceva l'ombra attorno a ogni scritta. }
  b := TObjP(@objc_msgSend)(TObjP(@objc_msgSend)(objc_getClass('NSBox'), S('alloc')), S('init'));
  r.X := 0; r.Y := 0; r.W := Width; r.H := Height;
  TObjQuadro(@objc_msgSend)(b, S('setFrame:'), r);
  TObjI(@objc_msgSend)(b, S('setBoxType:'), 4);             // disegnato come diciamo noi
  TObjI(@objc_msgSend)(b, S('setTitlePosition:'), 0);
  TObjD(@objc_msgSend)(b, S('setBorderWidth:'), 0);
  TObjD(@objc_msgSend)(b, S('setCornerRadius:'), 14);
  TObjO(@objc_msgSend)(b, S('setFillColor:'),               // segue il tema chiaro o scuro
    TObjP(@objc_msgSend)(objc_getClass('NSColor'), S('windowBackgroundColor')));
  TObjV(@objc_msgSend)(v, S('addSubview:positioned:relativeTo:'), b, -1, nil);
  FSfondo := b;
  TObjB(@objc_msgSend)(w, S('setOpaque:'), False);
  TObjO(@objc_msgSend)(w, S('setBackgroundColor:'),
    TObjP(@objc_msgSend)(objc_getClass('NSColor'), S('clearColor')));
  TObjB(@objc_msgSend)(w, S('setHasShadow:'), True);
  TObjI(@objc_msgSend)(Pointer(edCerca.Handle), S('setBezelStyle:'), 1);      // campo con gli angoli tondi
end;
{$ELSE}
procedure TfMain.Angoli;
{$IFDEF LCLGtk3}
var w: PGtkWindow;
begin
  { Senza bordo GTK la crede una finestrella di servizio: coperta da un'altra
    finestra non si ritroverebbe piu', perche' manca dalla barra di Mint. }
  w := PGtkWindow(TGtk3Widget(Handle).Widget);
  gtk_window_set_type_hint(w, GDK_WINDOW_TYPE_HINT_NORMAL);
  gtk_window_set_skip_taskbar_hint(w, False);
  gtk_window_set_skip_pager_hint(w, False);
end;
{$ELSE}
begin
end;
{$ENDIF}
{$ENDIF}

procedure TfMain.InstallateClick(Sender: TObject);
begin
  if FRicerca <> nil then Exit;
  { Con i risultati di una ricerca in vista, torna ai propri programmi. }
  if FAperto and (Trim(edCerca.Text) <> '') then
  begin
    FAperto := True;
    edCerca.OnChange := nil;
    edCerca.Text := '';
    edCerca.OnChange := @CercaCambia;
  end
  else FAperto := not FAperto;
  FAvviso := '';
  Casa;
end;

procedure TfMain.MenuClick(Sender: TObject);
var p: TPoint;
begin
  if miDiretti <> nil then miDiretti.Checked := ExeDiretti;
  if miWeb <> nil then
  begin
    miWeb.Visible := RicercaWeb;
    miWeb.Checked := CercaSulWeb = 'si';
  end;
  {$IFNDEF DARWIN}
  miAvvio.Checked := AvvioColComputer;
  {$ELSE}
  if miDoppio <> nil then miDoppio.Checked := DoppioClicMio;
  if miAvvio <> nil then miAvvio.Checked := AvvioColMac;
  {$ENDIF}
  p := btnMenu.ClientToScreen(Point(0, btnMenu.Height));
  mnu.PopUp(p.X, p.Y);
end;

procedure TfMain.ChiudiClick(Sender: TObject);
begin
  Close;
end;

procedure TfMain.RegistroClick(Sender: TObject);
begin
  if FileExists(Dati + 'travaso/errori.txt') then OpenDocument(Dati + 'travaso/errori.txt');
end;

procedure TfMain.FormShow(Sender: TObject);
var r: TResourceStream; png: string;
begin
  if Tag = 0 then
  begin
    Tag := 1;
    png := NomeTemporaneo;
    try
      r := TResourceStream.Create(HInstance, 'TRAVASO_PNG', RT_RCDATA);
      try
        r.SaveToFile(png);
      finally
        r.Free;
      end;
      RegistraTravaso(png);
    except
      on E: Exception do ;   // senza la voce di menu si lavora lo stesso
    end;
    DeleteFile(png);
    Angoli;
    Casa;
    MettiBarra;
    {$IFNDEF DARWIN}
    if ParamCount < PosFile then Application.QueueAsyncCall(@VociTolte, 0);
    {$ENDIF}
  end
  else Exit;
  { Funziona anche con "Apri con > Travaso". }
  if (FAnalisi = nil) and (ParamCount >= PosFile) and FileExists(ParamStr(PosFile)) then
    Carica(ExpandFileName(ParamStr(PosFile)));
end;

{$IFDEF DARWIN}
type
  { Ai programmi installati prima di questa versione manca l'app. Una volta
    fatta non si rifa': se l'utente la butta, resta buttata. }
  TFaiApp = class(TThread)
  protected
    procedure Execute; override;
  end;

procedure TFaiApp.Execute;
var p: TProgramma; f: string;
begin
  for p in Programmi do
  begin
    f := p.Dir + '/travaso.ini';
    if not p.Completo or p.AppImage or p.Sito or (p.Flatpak <> '') or (p.Pacchetto <> '') or
      (LeggiIni(f, 'programma', 'app') <> '') then Continue;
    if CreaApp(p.Dir, p.Nome, p.Icona, p.Exe, p.Wine) then ScriviIniIn(f, 'programma', 'app', '1');
  end;
end;

procedure Risveglia;
begin
  if fMain <> nil then fMain.Mostra;
end;
{$ELSE}
{ Cose che riguardano solo il Dock del Mac. }
procedure NelDock(ASi: Boolean);
begin
end;
{$ENDIF}

procedure TfMain.MettiBarra;
{$IFNDEF DARWIN}
var disegno: TPortableNetworkGraphic;
{$ENDIF}
begin
  if FBarra <> nil then Exit;
  {$IFNDEF DARWIN}
  { Uno solo per utente resta vicino all'orologio. }
  if not Ascolta(@Richiesta, @Arrivato) then Exit;
  {$ENDIF}
  mnuBarra := TPopupMenu.Create(Self);
  FBarra := TTrayIcon.Create(Self);
  RifaiBarra;
  FBarra.PopUpMenu := mnuBarra;
  {$IFNDEF DARWIN}
  FBarra.Hint := 'Travaso';
  disegno := TPortableNetworkGraphic.Create;
  disegno.LoadFromResourceName(HInstance, 'TRAVASO_PNG');
  FBarra.Icon.Assign(disegno);
  FreeAndNil(disegno);
  FBarra.Show;
  if FBarra.Handle = 0 then
  begin
    { Questo desktop non ha posto per le icone: Travaso si chiude davvero,
      altrimenti resterebbe acceso senza che si veda. }
    FreeAndNil(FBarra);
    FreeAndNil(mnuBarra);
    SmettiDiAscoltare;
    Exit;
  end;
  PrimoAvvio;
end;
  {$ELSE}
  FBarra.Show;
  IconaBarra(FBarra.Handle);
  QuandoRiaperto(@Risveglia);
  Application.OnDropFiles := @AperturaFile;
  Application.OnQueryEndSession := @FineSessione;
  with TFaiApp.Create(True) do
  begin
    FreeOnTerminate := True;
    Start;
  end;
end;
  {$ENDIF}

procedure TfMain.SoloBarra;
begin
  HandleNeeded;
  MettiBarra;
  {$IFNDEF DARWIN}
  { Partito col computer ma senza posto per l'icona, o con un altro Travaso
    gia' acceso: qui non serve. }
  if FBarra = nil then begin Application.Terminate; Exit; end;
  Tag := 1;
  {$ENDIF}
  Casa;
  NelDock(False);
end;

{ I programmi pronti stanno anche nel menu della barra in alto. }
procedure TfMain.RifaiBarra;

  function V(const S: string; AClic: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(mnuBarra);
    Result.Caption := S;
    Result.OnClick := AClic;
    mnuBarra.Items.Add(Result);
  end;

var p: TProgramma; n: Integer;
begin
  if mnuBarra = nil then Exit;
  mnuBarra.Items.Clear;
  V(Tr('Apri Travaso'), @MostraClick);
  V({$IFDEF DARWIN}Tr('Installa un programma Windows...'){$ELSE}Tr('Installa un programma...'){$ENDIF}, @ScegliFileClick);
  {$IFNDEF DARWIN}
  for n := FArrivati.Count - 1 downto 0 do
    if FileExists(FArrivati[n]) then
      V(Tr('Prepara ') + StringReplace(ExtractFileName(FArrivati[n]), '&', '&&', [rfReplaceAll]), @ArrivatoClick).Hint := FArrivati[n];
  {$ENDIF}
  V('-', nil);
  n := 0;
  for p in Programmi do
    if p.Completo then
    begin
      V(StringReplace(p.Nome, '&', '&&', [rfReplaceAll]), @ProgrammaClick).Hint := p.Dir;
      Inc(n);
    end;
  if n > 0 then V('-', nil);
  V(Tr('Esci da Travaso'), @EsciClick);
end;

procedure TfMain.Mostra;
begin
  NelDock(True);
  if Visible then begin BringToFront; Exit; end;
  Show;
  {$IFNDEF DARWIN} Angoli; {$ENDIF}
  Disponi;
  BringToFront;
end;

{ Senza finestra Travaso lascia il Dock e resta nella barra in alto. }
procedure TfMain.Nascondi;
begin
  FAperto := False;
  FAvviso := '';
  FFinito := False;
  edCerca.OnChange := nil;
  edCerca.Text := '';
  edCerca.OnChange := @CercaCambia;
  { Prima di nascondersi: a finestra nascosta GTK non spegne i tasti del
    pannello, e al ritorno restano sopra la barra. }
  Casa;
  Hide;
  NelDock(False);
  {$IFNDEF DARWIN}
  if LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'spiegato') <> '1' then
  begin
    ScriviIniIn(Dati + 'travaso/travaso.ini', 'travaso', 'spiegato', '1');
    Avvisa(Tr('Travaso resta qui'), Tr('Lo trovi vicino all''orologio, e ti avvisa quando scarichi un programma. ' +
      'Per spegnerlo, scegli Esci dal suo menu.'), '', '', nil);
  end;
  {$ENDIF}
end;

procedure TfMain.MostraClick(Sender: TObject);
begin
  Mostra;
end;

procedure TfMain.EsciClick(Sender: TObject);
begin
  if (FLavoro <> nil) or (FRicerca <> nil) or not Enabled then Mostra;
  FEsci := True;
  Close;
  FEsci := False;
end;

procedure TfMain.ScegliFileClick(Sender: TObject);
begin
  Mostra;
  if (FLavoro = nil) and Enabled then pbInvitoClick(Sender);
end;

procedure TfMain.ProgrammaClick(Sender: TObject);
var d: string; {$IFNDEF DARWIN}p: TProgramma;{$ENDIF}
begin
  d := TMenuItem(Sender).Hint;
  if (FLavoro <> nil) or (FRicerca <> nil) or tmApre.Enabled then
  begin
    ApriProgramma(d);
    Exit;
  end;
  FApreCome := acWindows;
  {$IFNDEF DARWIN}
  for p in Programmi do
    if p.Dir = d then
    begin
      if p.AppImage then FApreCome := acAppImage;
      if p.Sito or (p.Flatpak <> '') or (p.Pacchetto <> '') then FApreCome := acLinux;
    end;
  {$ENDIF}
  Apri(d, LeggiIni(d + '/travaso.ini', 'programma', 'nome'));
end;

{$IFNDEF DARWIN}
procedure TfMain.AvvioClick(Sender: TObject);
begin
  MettiAvvioColComputer(not AvvioColComputer);
end;

{ Arriva dal thread che ascolta, ma gira in quello della finestra. }
function TfMain.Richiesta(const AFile: string; AStessa: Boolean): Boolean;
begin
  Result := False;
  if not AStessa and (FLavoro = nil) and (FRicerca = nil) and Enabled and not tmApre.Enabled then
  begin
    { Travaso e' stato aggiornato: questo e' quello vecchio. }
    Application.Terminate;
    Exit(True);
  end;
  Mostra;
  if AFile <> '' then PreparaArrivato(AFile);
end;

procedure TfMain.Arrivato(const AFile: string);
begin
  { Gia' preparato: per esempio un AppImage che si e' aggiornato da solo. }
  if DirPronta(AFile) <> '' then Exit;
  if FArrivati.IndexOf(AFile) >= 0 then FArrivati.Delete(FArrivati.IndexOf(AFile));
  FArrivati.Add(AFile);
  while FArrivati.Count > 3 do FArrivati.Delete(0);
  RifaiBarra;
  { L'ha appena presa dalla pagina aperta da Travaso: si presenta da sola. }
  if (Now - FAttesa < 0.5 / 24) and SameText(ExtractFileExt(AFile), '.appimage') and
    (FLavoro = nil) and (FRicerca = nil) and Enabled and pnlCasa.Visible then
  begin
    FAttesa := 0;
    PreparaArrivato(AFile);
    Exit;
  end;
  Avvisa(Tr('È arrivato un programma'), ExtractFileName(AFile), Tr('Prepara con Travaso'), AFile, @PreparaArrivato);
end;

procedure TfMain.PreparaArrivato(const AFile: string);
begin
  Mostra;
  if (FLavoro = nil) and (FRicerca = nil) and Enabled and FileExists(AFile) then Carica(AFile);
end;

procedure TfMain.ArrivatoClick(Sender: TObject);
begin
  PreparaArrivato(TMenuItem(Sender).Hint);
end;
{$ELSE}
procedure TfMain.DoppioClick(Sender: TObject);
begin
  if not MettiDoppioClic(not DoppioClicMio) then
    ShowMessage(Tr('Prima nessun programma apriva questi file, quindi non posso tornare indietro. ' +
      'Per cambiarlo, dal Finder scegli Ottieni informazioni su un file .exe, poi Apri con.'));
end;

procedure TfMain.AvvioClick(Sender: TObject);
begin
  MettiAvvioColMac(not AvvioColMac);
end;

{ Doppio clic o "Apri con" dal Finder. Il Mac chiama prima questa, poi la
  finestra: un programma gia' pronto si apre e basta. }
procedure TfMain.AperturaFile(Sender: TObject; const FileNames: array of string);
var d: string;
begin
  FDalFinder := False;
  if Length(FileNames) = 0 then Exit;
  d := DirPronta(FileNames[0]);
  if d = '' then Exit;
  ApriProgramma(d);
  FDalFinder := True;
end;

{ Spegnere il Mac a meta' di un'installazione la lascerebbe rotta. }
procedure TfMain.FineSessione(var Cancel: Boolean);
begin
  Cancel := (FLavoro <> nil) or not Enabled;
  if Cancel then Mostra;
end;

procedure TfMain.Dock;
begin
  if pbAvanza.Max > 0 then AvanzaDock(pbAvanza.Position / pbAvanza.Max);
end;
{$ENDIF}

procedure TfMain.DirettiClick(Sender: TObject);
begin
  MettiExeDiretti(not ExeDiretti);
end;

procedure TfMain.WebClick(Sender: TObject);
begin
  MettiCercaSulWeb(IfThen(CercaSulWeb = 'si', 'no', 'si'));
end;

procedure TfMain.AltoElenco(H: Integer);
begin
  FAltoElenco := H;
  Disponi;
end;

procedure TElencoRicette.Execute;
begin
  ScaricaElenco(FileRicette);
  ScaricaElenco(FileDaProvare);
end;

procedure TfMain.SvuotaElenco;
var gruppo: TGruppoCerca;
begin
  for gruppo := Low(TGruppoCerca) to High(TGruppoCerca) do
    FGruppiCerca[gruppo] := nil;
  FApri := nil;
  FValuta := nil;
  FChiude := nil;
  while sbElenco.ControlCount > 0 do sbElenco.Controls[0].Free;
end;

{ Una riga dell'elenco: icona, nome e, se c'e', una scritta piu' piccola. }
function TfMain.Riga(I: Integer; const ANome, ASotto, AIcona: string; ALibero, ATagPagina: Integer): TPanel;
var im: TImage; la: TLabel; larg: Integer;
begin
  larg := sbElenco.ClientWidth;
  Result := TPanel.Create(sbElenco);
  Result.BevelOuter := bvNone;
  Result.SetBounds(0, I * Alt, larg, Alt);
  Result.Align := alTop;
  Result.Top := I * Alt;
  Result.Parent := sbElenco;
  im := TImage.Create(Result);
  im.Parent := Result;
  im.SetBounds(4, 8, 36, 36);
  im.Stretch := True;
  im.Proportional := True;
  im.Center := True;
  if FileExists(IconaTravaso) then im.Picture.LoadFromFile(IconaTravaso);
  if AIcona <> '' then
  try
    im.Picture.LoadFromFile(AIcona);
  except
    on E: Exception do ;
  end;
  la := TLabel.Create(Result);
  la.Parent := Result;
  la.AutoSize := False;
  la.SetBounds(52, 0, Result.Width - ALibero, Alt);
  if ASotto <> '' then la.SetBounds(52, 6, Result.Width - ALibero, 22);
  la.Anchors := [akTop, akLeft, akRight];
  la.Layout := tlCenter;
  la.ShowAccelChar := False;
  la.Font.Height := -15;
  la.Caption := ANome;
  if ATagPagina <> MaxInt then
  begin
    la.Font.Style := la.Font.Style + [fsUnderline];
    la.Cursor := crHandPoint;
    la.Tag := ATagPagina;
    la.OnClick := @PaginaClick;
    la.Hint := ANome + LineEnding + Tr('Apri la pagina del programma');
    la.ShowHint := True;
  end;
  if ASotto = '' then Exit;
  la := TLabel.Create(Result);
  la.Parent := Result;
  la.AutoSize := False;
  la.SetBounds(52, 27, Result.Width - ALibero, 18);
  la.Anchors := [akTop, akLeft, akRight];
  la.ShowAccelChar := False;
  la.Font.Height := -12;
  la.Font.Color := Tenue;
  la.Caption := ASotto;
end;

function TfMain.Tasto(ARiga: TPanel; const S: string; ADestra, ATag: Integer; AClic: TNotifyEvent;
  ALargo: Integer = 100): TButton;
begin
  Result := TButton.Create(ARiga);
  Result.Parent := ARiga;
  Result.Caption := S;
  Result.SetBounds(ARiga.Width - ADestra, 9, ALargo, 34);
  Result.Anchors := [akTop, akRight];
  Result.Tag := ATag;
  Result.OnClick := AClic;
end;

{ Torna alla barra a riposo e rilegge l'elenco. }
procedure TfMain.Casa;
var i, x: Integer; r: TPanel; n: string; windows, cartella: Boolean; b: TButton;
begin
  Libera;
  FScheda := Default(TScheda);
  pnlProg.Hide;
  pnlCasa.Show;
  SvuotaElenco;
  {$IFNDEF DARWIN} TogliDoppioni; {$ENDIF}
  FElenco := Programmi;
  if FElenco = nil then FAperto := False;
  btnInstallate.Caption := Format(Tr('Installate · %d'), [Length(FElenco)]);
  btnInstallate.Enabled := FElenco <> nil;
  RifaiBarra;
  lblElenco.Caption := Tr('Applicazioni installate');
  SetLength(FApri, Length(FElenco));
  SetLength(FValuta, Length(FElenco));
  SetLength(FChiude, Length(FElenco));
  for i := 0 to High(FElenco) do
  begin
    if not FElenco[i].Completo then n := Tr('Non completato')
    else if FElenco[i].AppImage then n := 'AppImage'
    else if FElenco[i].Sito then n := 'Online'
    else if FElenco[i].Flatpak <> '' then n := 'Linux · Flatpak'
    else if FElenco[i].Pacchetto <> '' then n := 'Linux · deb'
    else n := 'Windows';
    windows := n = 'Windows';
    { I programmi Linux dei pacchetti e i siti non hanno una cartella loro. }
    cartella := FElenco[i].Completo and (FElenco[i].Exe <> '') and (windows or FElenco[i].AppImage);
    if cartella then x := 552 else x := 460;
    r := Riga(i, FElenco[i].Nome, n, FElenco[i].Icona, x);
    if FElenco[i].Completo then n := Tr('Apri') else n := Tr('Riprova');
    FApri[i] := Tasto(r, n, 212, i, @ApriClick);
    { Un pacchetto senza voce di menu non ha niente da aprire. }
    if FElenco[i].Completo and (FElenco[i].Pacchetto <> '') then
      FApri[i].Visible := FileExists(FElenco[i].Dir + '/avvia.sh');
    Tasto(r, Tr('Disinstalla'), 104, i, @RimuoviClick);
    if SenzaVoce(FElenco[i]) then Tasto(r, Tr('Rimetti nel menu'), 400, i, @RimettiClick, 180)
    else if windows then FValuta[i] := Tasto(r, Tr('Valuta Malfunzionamenti'), 400, i, @ValutaClick, 180);
    if cartella then
    begin
      if windows or SenzaVoce(FElenco[i]) then x := 492 else x := 304;
      b := Tasto(r, Tr('Cartella'), x, i, @CartellaClick, 84);
      b.Hint := Tr('Apre la cartella dove sta il programma');
      b.ShowHint := True;
    end;
  end;
  AccesiTic(nil);
  { Fino a sei righe in vista, poi si scorre. }
  i := Length(FElenco);
  if i > 6 then i := 6;
  AltoElenco(30 + i * Alt);
end;

{ --- Cerca un programma --- }

procedure TRicerca.MostraAvanti;
begin
  if fMain.FRicerca <> Self then Exit;
  if FTotale > 0 then
  begin
    fMain.pbAvanza.Style := pbstNormal;
    fMain.pbAvanza.Max := 1000;
    fMain.pbAvanza.Position := Integer(FFatti * 1000 div FTotale);
    {$IFDEF DARWIN} fMain.Dock; {$ENDIF}
    fMain.lblEsito.Caption := Format(Tr('Lo scarico: %d MB di %d'), [FFatti div 1000000, FTotale div 1000000 + 1]);
  end
  else fMain.lblEsito.Caption := Format(Tr('Lo scarico: %d MB'), [FFatti div 1000000]);
end;

function TRicerca.Avanza(AFatti, ATotale: Int64): Boolean;
begin
  FFatti := AFatti;
  FTotale := ATotale;
  Synchronize(@MostraAvanti);
  Result := not Basta;
end;

{$IFNDEF DARWIN}
{ L'icona vera di un programma, da un file che si puo' mostrare. Prima quella del
  catalogo; poi quella della sua voce di menu, se e' installato; poi quella che il
  tema del sistema ha per lui. AGenerica: va bene anche una qualunque del suo
  genere, come una calcolatrice. Usa GTK: solo dal filo principale. }
procedure MettiIcona(var V: TVersione; AGenerica: Boolean);
var n, f, g, tema, png: string; i: PGtkIconInfo;
begin
  if (V.Icona <> '') and not FileExists(V.Icona) then V.Icona := '';
  if V.Icona = '' then
  begin
    n := '';
    if V.Presente <> '' then
      for f in SplitString(LeggiTutto(V.Presente), #10) do
        if StartsStr('Icon=', f) then begin n := Trim(Copy(f, 6, MaxInt)); Break; end;
    if StartsStr('/', n) and FileExists(n) then V.Icona := n;
    tema := V.Tema;
    if not AGenerica then
      for g in SplitString('accessories-|applications-|utilities-|system-|multimedia-|preferences-|internet-|office-|graphics-|image-|text-|x-office-|audio-|video-', '|') do
        if StartsStr(g, V.Tema) then tema := '';
    for f in SplitString(n + '|' + tema + '|' + ChangeFileExt(V.Voce, '') + '|' + V.Id, '|') do
    begin
      if (V.Icona <> '') or (f = '') or (Pos('/', f) > 0) then Continue;
      i := gtk_icon_theme_lookup_icon(gtk_icon_theme_get_default, PChar(f), 64, []);
      if i = nil then Continue;
      if gtk_icon_info_get_filename(i) <> nil then V.Icona := gtk_icon_info_get_filename(i);
      g_object_unref(i);
    end;
  end;
  if MatchText(ExtractFileExt(V.Icona), ['', '.png']) then Exit;
  ForceDirectories(Cache + 'icone');
  png := Cache + 'icone/' + ExtractFileName(V.Icona) + '.png';
  if ImmagineInPng(V.Icona, png) then V.Icona := png else V.Icona := '';
end;
{$ENDIF}

procedure TRicerca.MettiIcone;
{$IFNDEF DARWIN} var i: Integer; {$ENDIF}
begin
  {$IFNDEF DARWIN} for i := 0 to High(Linux) do MettiIcona(Linux[i], Generiche); {$ENDIF}
end;

procedure TRicerca.Execute;
var pronto: Boolean; t: string;
begin
  try
    case Cosa of
      cosaCerca:
        begin
          pronto := (Indirizzo(Nome, t) <> inNo) or CatalogoPronto;
          CercaTutto(Nome, pronto, Linux, Trovati);
          Synchronize(@MettiIcone);
          ScaricaIcone(Linux);
          Generiche := True;
          Synchronize(@MettiIcone);
          if (not pronto) and (Linux = nil) then
            Errore := Tr('Non riesco a leggere il catalogo dei programmi. Controlla la connessione.');
        end;
      cosaScheda: Scheda := LeggiScheda(Scelto);
      cosaPagina: Risultato := PaginaWinget(Scelto);
      cosaScarica: Risultato := ScaricaVerificato(Scheda, @Avanza);
    end;
  except
    on E: EWinget do Errore := E.Message;
    on E: Exception do Errore := Tr('Qualcosa non ha funzionato: ') + E.Message;
  end;
end;

procedure TfMain.Avvia(ACosa: TCosa);
begin
  FRicerca := TRicerca.Create(True);
  FRicerca.Cosa := ACosa;
  FRicerca.Nome := Trim(edCerca.Text);
  FRicerca.Scheda := FScheda;
  FRicerca.OnTerminate := @RicercaFinita;
  FRicerca.FreeOnTerminate := True;
  if ACosa = cosaScarica then
  begin
    lblEsito.Font.Color := clWindowText;
    lblEsito.Caption := Tr('Lo scarico...');
    pbAvanza.Style := pbstNormal;
    pbAvanza.Position := 0;
    pbAvanza.Show;
    btnVai.Enabled := False;
    btnAltro.Caption := Tr('Annulla');
    Disponi;
  end;
end;

procedure TfMain.CercaTasto(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then begin Key := 0; CercaClick(nil); end
  else if Key = VK_ESCAPE then begin Key := 0; edCerca.Text := ''; end;
end;

procedure TfMain.CercaDopo(Data: PtrInt);
begin
  CercaClick(nil);
end;

procedure TfMain.CercaCambia(Sender: TObject);
var n: Integer; t: string;
begin
  { Un indirizzo incollato parte da solo; a chi lo scrive serve Invio. }
  n := Length(Trim(edCerca.Text));
  if (n > FPrimaCercato + 10) and (Indirizzo(edCerca.Text, t) in [inFlathub, inAppImageHub]) then
    Application.QueueAsyncCall(@CercaDopo, 0);
  FPrimaCercato := n;
  { Casella vuota: tornano i propri programmi. }
  if (Trim(edCerca.Text) = '') and (FRicerca = nil) then
  begin
    FAperto := False;
    FAvviso := '';
    Casa;
  end;
end;

{$IFNDEF DARWIN}
procedure TfMain.ApriDownloadAppImage(const AUrl: string);
begin
  if OpenURL(AUrl) then
  begin
    FAvviso := Tr('Ti ho aperto la pagina: premi Download e scegli il file AppImage. Appena arriva in Scaricati ti avviso e lo preparo.');
    FNotizia := FAvviso;
    FAttesa := Now;
  end
  else FAvviso := Tr('Non riesco ad aprire il browser.');
  Disponi;
  pbInvito.Invalidate;
end;
{$ENDIF}

procedure TfMain.CercaClick(Sender: TObject);
var tipo: TIndirizzo; cod: string;
begin
  if (FRicerca <> nil) or (FLavoro <> nil) or (Trim(edCerca.Text) = '') then Exit;
  FAvviso := '';
  pbInvito.Invalidate;
  tipo := Indirizzo(edCerca.Text, cod);
  if (tipo = inAppImageHub) or (tipo = inAltro){$IFDEF DARWIN} or (tipo = inFlathub){$ENDIF} then
  begin
    FAperto := False;
    Casa;
    if tipo = inAltro then
      FAvviso := Tr('Riconosco gli indirizzi dei programmi su Flathub e AppImageHub. Da un altro sito scarica il file, poi trascinalo qui.')
    {$IFDEF DARWIN}
    else FAvviso := Tr('È un programma per Linux: sul Mac non si può installare.');
    {$ELSE}
    { Il sito non vuole che un programma legga le sue pagine: scarica l'utente. }
    else ApriDownloadAppImage(cod);
    {$ENDIF}
    Disponi;
    pbInvito.Invalidate;
    Exit;
  end;
  FApertiCerca := [];
  SvuotaElenco;
  if tipo = inFlathub then lblElenco.Caption := Tr('Un momento...')
  else lblElenco.Caption := Tr('Cerco «') + Trim(edCerca.Text) + Tr('»...');
  FAperto := True;
  AltoElenco(30);
  Avvia(cosaCerca);
  FRicerca.Start;
end;

{ Apre un programma Linux dalla sua voce di menu. }
procedure ApriVoce(const AFile: string);
var o: string;
begin
  RunCommand('/bin/sh', ['-c', 'gio launch "$0" >/dev/null 2>&1 </dev/null &', AFile], o);
end;

{ Il colore dei pulsanti consigliati e' quello del tema. }
procedure Evidenzia(B: TButton);
begin
  {$IFDEF LCLGtk3}
  B.HandleNeeded;
  gtk_style_context_add_class(gtk_widget_get_style_context(TGtk3Widget(B.Handle).Widget), 'suggested-action');
  {$ELSE}
  B.Font.Style := [fsBold];
  {$ENDIF}
end;

{ Il programma Windows gia' installato con Travaso che si chiama cosi', o -1. }
function Installato(const L: TProgrammi; const ANome: string): Integer;
begin
  for Result := 0 to High(L) do
    with L[Result] do
      if Completo and not AppImage and not Sito and (Flatpak = '') and (Pacchetto = '') and
        (Prodotto(Nome) = Prodotto(ANome)) then Exit;
  Result := -1;
end;

function GruppoVersione(const V: TVersione): TGruppoCerca;
begin
  case V.Modo of
    mPacchetto, mRpmCatalogo: Result := gcDistro;
    mFlatpak: Result := gcFlatpak;
    mAppImageCatalogo: Result := gcAppImage;
  else
    Result := gcAltri;
  end;
end;

procedure TfMain.MostraTrovati;
var gruppo: TGruppoCerca; n, i, k, conta, tagPagina: Integer; t, azione, tipoPacco: string;
  ri, testata: TPanel; v: TVersione; b: TButton;

  procedure TestataGruppo(AGruppo: TGruppoCerca; const ATitolo: string);
  begin
    testata := TPanel.Create(sbElenco);
    testata.BevelOuter := bvNone;
    testata.SetBounds(0, n * Alt, sbElenco.ClientWidth, Alt);
    testata.Align := alTop;
    testata.Top := n * Alt;
    testata.Parent := sbElenco;
    b := TButton.Create(testata);
    b.Parent := testata;
    b.SetBounds(4, 7, testata.Width - 8, 38);
    b.Anchors := [akLeft, akTop, akRight];
    b.Caption := IfThen(AGruppo in FApertiCerca, '▾ ', '▸ ') + Format('%s (%d)', [ATitolo, conta]);
    b.Tag := Ord(AGruppo);
    b.OnClick := @GruppoCercaClick;
    FGruppiCerca[AGruppo] := b;
    if AGruppo = gcDistro then Evidenzia(b);
    Inc(n);
  end;

begin
  FElenco := Programmi;
  SvuotaElenco;
  n := 0;
  sbElenco.DisableAlign;
  try
    for gruppo := Low(TGruppoCerca) to High(TGruppoCerca) do
    begin
      conta := 0;
      tipoPacco := 'DEB';
      if gruppo = gcWindows then conta := Length(FTrovati)
      else
        for v in FTrovateLinux do
          if GruppoVersione(v) = gruppo then
          begin
            Inc(conta);
            if v.Modo = mRpmCatalogo then tipoPacco := 'RPM';
          end;
      if conta = 0 then Continue;
      case gruppo of
        gcWindows: t := 'Windows · WinGet';
        gcDistro: t := Format('%s / %s · %s', [NomeDistro, tipoPacco, Tr('Consigliata')]);
        gcFlatpak: t := 'Flatpak · Flathub';
        gcAppImage: t := 'AppImage';
        gcAltri: t := Tr('Altre alternative');
      end;
      TestataGruppo(gruppo, t);
      if not (gruppo in FApertiCerca) then Continue;
      if gruppo = gcWindows then
        for i := 0 to High(FTrovati) do
        begin
          k := Installato(FElenco, FTrovati[i].Nome);
          if k >= 0 then
          begin
            ri := Riga(n, FTrovati[i].Nome, Tr('Ce l''hai già') + ' (Windows)', FElenco[k].Icona, 170, i);
            azione := Tr('Apri');
          end
          else
          begin
            ri := Riga(n, FTrovati[i].Nome, Tr('Per Windows, versione ') + FTrovati[i].Versione, '', 170, i);
            azione := Tr('Scegli');
          end;
          Tasto(ri, azione, 104, i, @ScegliClick);
          Inc(n);
        end
      else
        for i := 0 to High(FTrovateLinux) do
        begin
          v := FTrovateLinux[i];
          if GruppoVersione(v) <> gruppo then Continue;
          t := Provenienza(v);
          if v.Versione <> '' then t := t + Tr(', versione ') + v.Versione;
          azione := Tr('Scegli');
          if v.Presente <> '' then
          begin
            t := Tr('Ce l''hai già. ') + t;
            azione := Tr('Apri');
          end
          else
          begin
            if v.Autore <> '' then t := t + Tr(', di ') + v.Autore;
            if v.Descr <> '' then t := t + ': ' + v.Descr;
            case v.Modo of
              mRpmCatalogo: azione := Tr('Copia nome');
              mAppImageCatalogo: azione := Tr('Scarica');
            end;
          end;
          tagPagina := MaxInt;
          if v.Pagina <> '' then tagPagina := -1 - i;
          ri := Riga(n, v.Nome, t, v.Icona, 170, tagPagina);
          Tasto(ri, azione, 104, -1 - i, @ScegliClick);
          Inc(n);
        end;
    end;
    if n = 0 then lblElenco.Caption := Tr('Non trovo «') + Trim(edCerca.Text) + Tr('»')
    else lblElenco.Caption := Tr('Ho trovato');
  finally
    sbElenco.EnableAlign;
  end;
  FAperto := True;
  AltoElenco(30 + Min(n, 6) * Alt);
end;

procedure TfMain.GruppoCercaClick(Sender: TObject);
begin
  Application.QueueAsyncCall(@GruppoCercaDopo, TButton(Sender).Tag);
end;

procedure TfMain.GruppoCercaDopo(Data: PtrInt);
var gruppo: TGruppoCerca; posizione: Integer;
begin
  gruppo := TGruppoCerca(Data);
  if (FGruppiCerca[gruppo] = nil) or not pnlCasa.Visible or (FRicerca <> nil) then Exit;
  posizione := sbElenco.VertScrollBar.Position;
  if gruppo in FApertiCerca then Exclude(FApertiCerca, gruppo)
  else Include(FApertiCerca, gruppo);
  sbElenco.VertScrollBar.Position := 0;
  MostraTrovati;
  sbElenco.VertScrollBar.Position := posizione;
  if FGruppiCerca[gruppo].CanFocus then FGruppiCerca[gruppo].SetFocus;
end;

procedure TfMain.PaginaClick(Sender: TObject);
var i: Integer;
begin
  if (FRicerca <> nil) or (FLavoro <> nil) then Exit;
  i := TLabel(Sender).Tag;
  if i >= 0 then
  begin
    Avvia(cosaPagina);
    FRicerca.Scelto := FTrovati[i];
    lblElenco.Caption := Tr('Un momento...');
    FRicerca.Start;
  end
  else if not OpenURL(FTrovateLinux[-1 - i].Pagina) then
  begin
    FAvviso := Tr('Non riesco ad aprire il browser.');
    Disponi;
    pbInvito.Invalidate;
  end;
end;

procedure TfMain.ScegliClick(Sender: TObject);
var i, k: Integer;
begin
  if FRicerca <> nil then Exit;
  i := TButton(Sender).Tag;
  if i >= 0 then
  begin
    k := Installato(FElenco, FTrovati[i].Nome);
    if k >= 0 then
    begin
      FApreCome := acWindows;
      Apri(FElenco[k].Dir, FElenco[k].Nome);
      Exit;
    end;
  end
  else if FTrovateLinux[-1 - i].Presente <> '' then
  begin
    ApriVoce(FTrovateLinux[-1 - i].Presente);
    Close;
    Exit;
  end;
  {$IFNDEF DARWIN}
  if i < 0 then
    case FTrovateLinux[-1 - i].Modo of
      mAppImageCatalogo:
        begin
          ApriDownloadAppImage(FTrovateLinux[-1 - i].Url);
          Exit;
        end;
      mRpmCatalogo:
        begin
          Clipboard.AsText := FTrovateLinux[-1 - i].Id;
          FAvviso := Format(Tr('Ho copiato «%s». Cercalo nel gestore dei pacchetti.'), [Clipboard.AsText]);
          FNotizia := FAvviso;
          Disponi;
          pbInvito.Invalidate;
          Exit;
        end;
    end;
  {$ENDIF}
  Scegli(i);
end;

procedure TfMain.Scegli(I: Integer);
begin
  Libera;
  FFinito := False;
  if i >= 0 then
  begin
    lblElenco.Caption := Tr('Un momento...');
    FScheda := Default(TScheda);
    Avvia(cosaScheda);
    FRicerca.Scelto := FTrovati[i];
    FRicerca.Start;
    Exit;
  end;
  { La versione Linux: non c'e' un file da leggere, basta il nome. }
  FLinux := FTrovateLinux[-1 - i];
  if FLinux.Dubbio then
  begin
    FLinux.Dubbio := False;      // l'ha scelto l'utente, vedendo di chi e'
    FLinux.Frase := FLinux.Descr;
    if FLinux.Presente <> '' then FLinux.Frase := Tr('Ce l''hai già.')
    else if FLinux.Modo = mPacchetto then
      FLinux.Frase := FLinux.Frase + LineEnding + Tr('Ti chiederò la password del computer.');
  end;
  FAnalisi := TAnalisi.Create;
  FAnalisi.Nome := FLinux.Nome;
  FAnalisi.FilePath := 'catalogo:' + FLinux.Id;
  FAnalisi.Genere := gStore;
  imgIcona.Picture.Clear;
  if FLinux.Icona <> '' then imgIcona.Picture.LoadFromFile(FLinux.Icona)
  else if FileExists(IconaTravaso) then imgIcona.Picture.LoadFromFile(IconaTravaso);
  RifaiMotore;
  Presenta;
end;

procedure TfMain.PresentaScheda;
begin
  lblNome.Caption := FScheda.Nome;
  lblTipo.Caption := Tr('Programma per Windows');
  lblEsito.Font.Color := clWindowText;
  lblEsito.Caption := Tr('Versione ') + FScheda.Versione;
  if FScheda.Autore <> '' then lblEsito.Caption := lblEsito.Caption + Tr(', di ') + FScheda.Autore;
  lblEsito.Caption := lblEsito.Caption + '.' + LineEnding +
    Tr('Lo scarico io e controllo che sia quello originale.');
  if FileExists(IconaTravaso) then imgIcona.Picture.LoadFromFile(IconaTravaso);
  btnAltra.Hide;
  lblDettagli.Hide;       // non c'e' ancora niente da raccontare
  btnVai.Caption := Tr('Installa');
  btnVai.Enabled := True;
  btnAltro.Caption := Tr('Indietro');
  btnAltro.Enabled := True;
  pbAvanza.Hide;
  FVediPassi := False;
  pnlCasa.Hide;
  pnlProg.Show;
  Disponi;
end;

procedure TfMain.RicercaFinita(Sender: TObject);
var r: TRicerca; s: TScheda; t: string;
begin
  r := FRicerca;
  FRicerca := nil;
  btnAltro.Enabled := True;
  case r.Cosa of
    cosaCerca:
      begin
        { Intanto ha svuotato la casella. }
        if Trim(edCerca.Text) = '' then begin FAperto := False; Casa; Exit; end;
        FTrovati := r.Trovati;
        FTrovateLinux := r.Linux;
        MostraTrovati;
        if (r.Errore <> '') and (r.Trovati = nil) and (r.Linux = nil) then lblElenco.Caption := Tr('Non riesco a cercare');
        FAvviso := r.Errore;
        if (r.Errore = '') and (Indirizzo(r.Nome, t) = inFlathub) then
        begin
          if r.Linux <> nil then begin Scegli(-1); Exit; end;
          FAvviso := Tr('Per i programmi di Flathub serve Flatpak, che su questo computer non c''è. Installalo dal gestore dei programmi.');
        end;
        Disponi;
      end;
    cosaPagina:
      begin
        if Trim(edCerca.Text) = '' then begin FAperto := False; Casa; Exit; end;
        lblElenco.Caption := Tr('Ho trovato');
        FAvviso := r.Errore;
        if (FAvviso = '') and ((r.Risultato = '') or not OpenURL(r.Risultato)) then
          FAvviso := Tr('Non riesco ad aprire il browser.');
        Disponi;
        pbInvito.Invalidate;
      end;
    cosaScheda:
      begin
        FAvviso := r.Errore;
        if r.Errore <> '' then
        begin
          MostraTrovati;
          Exit;
        end;
        FScheda := r.Scheda;
        PresentaScheda;
      end;
    cosaScarica:
      if r.Errore <> '' then
      begin
        PresentaScheda;
        lblEsito.Font.Color := Rosso;
        lblEsito.Caption := r.Errore;
        btnVai.Caption := Tr('Riprova');
        Disponi;
      end
      else if r.Risultato = '' then PresentaScheda
      else begin
        s := r.Scheda;
        FScaricato := r.Risultato;
        Carica(FScaricato, s.Nome);
        if FAnalisi <> nil then btnVaiClick(nil);
      end;
  end;
end;

{ I file del programma, nel gestore dei file. }
procedure TfMain.CartellaClick(Sender: TObject);
var d: string;
begin
  d := ExtractFileDir(FElenco[TButton(Sender).Tag].Exe);
  if not DirectoryExists(d) then
    ShowMessage(Tr('Non trovo più questa cartella: ') + d)
  else if not OpenDocument(d) then
    ShowMessage(Tr('Non riesco ad aprire questa cartella: ') + d);
end;

{ Il programma e' ancora aperto da un'altra parte? I rimedi lo chiuderebbero. }
procedure TfMain.ValutaClick(Sender: TObject);
var p: TPoint; t: string;
begin
  FDaValutare := TButton(Sender).Tag;
  if FinestraDi(ExtractFileName(FElenco[FDaValutare].Dir), t) <> efNessuna then
  begin
    ShowMessage(Tr('«') + FElenco[FDaValutare].Nome + Tr('» è aperto. Salva, chiudilo, poi riprova.'));
    Exit;
  end;
  p := TButton(Sender).ClientToScreen(Point(0, TButton(Sender).Height));
  mnuSintomi.PopUp(p.X, p.Y);
end;

procedure TfMain.SintomoClick(Sender: TObject);
var p: TProgramma; s: TSintomo; d: string;
begin
  if (FLavoro <> nil) or (FRicerca <> nil) or (FDaValutare > High(FElenco)) then Exit;
  p := FElenco[FDaValutare];
  s := TSintomo(TMenuItem(Sender).Tag);
  d := '';
  if (s = siAltro) and (not InputQuery(Tr('Valuta Malfunzionamenti'), Tr('Che cosa non va in «') + p.Nome + Tr('»?'), d)
    or (Trim(d) = '')) then Exit;
  Libera;
  FScheda := Default(TScheda);
  FLinux := Default(TVersione);
  FAnalisi := TAnalisi.Create;
  FAnalisi.Nome := p.Nome;
  FMotore := TMotore.Create(FAnalisi, @Cambiato);
  FMotore.Chiedi := @Chiedi;
  {$IFNDEF DARWIN} FMotore.ChiediRete := @ChiediRete; {$ENDIF}
  FMotore.Meglio := @Meglio;
  FMotore.NonAperto := @NonAperto;
  FMotore.Descrizione := d;
  FMotore.Schermo := Point(Monitor.WorkareaRect.Width, Monitor.WorkareaRect.Height);
  FMotore.PianificaRimedi(p, s);
  lblNome.Caption := p.Nome;
  if s = siAltro then lblTipo.Caption := d else lblTipo.Caption := Tr(Sintomi[Ord(s)]);
  imgIcona.Picture.Clear;
  if FileExists(p.Icona) then imgIcona.Picture.LoadFromFile(p.Icona)
  else if FileExists(IconaTravaso) then imgIcona.Picture.LoadFromFile(IconaTravaso);
  btnAltra.Hide;
  lblDettagli.Show;
  FVediPassi := False;
  FFinito := False;
  pnlCasa.Hide;
  pnlProg.Show;
  btnVaiClick(nil);
end;

{ Dal thread di lavoro: aspetta che l'utente provi il programma e risponda. }
function TfMain.Meglio: TMeglio;
begin
  FScelta := -1;
  TThread.Synchronize(nil, @MostraMeglio);
  while (FScelta < 0) and not FMotore.Annullato do Sleep(100);
  if FScelta < 0 then Result := mgBasta else Result := TMeglio(FScelta);
end;

procedure TfMain.MostraMeglio;
begin
  FAspetto := True;
  FRiprovo := False;
  lblEsito.Caption := Trim(FMotore.Limite + ' ' + Tr('Ho riaperto il programma: provalo. Adesso va meglio?'));
  btnVai.Caption := Tr('Sì, tienilo');
  btnVai.Enabled := True;
  btnAltra.Caption := Tr('No, prova altro');
  btnAltra.Show;
  pbAvanza.Hide;
  Disponi;
end;

{ Dal thread di lavoro: il programma non si e' aperto, si riprova? }
function TfMain.NonAperto: TMeglio;
begin
  FScelta := -1;
  TThread.Synchronize(nil, @MostraNonAperto);
  while (FScelta < 0) and not FMotore.Annullato do Sleep(100);
  if FScelta < 0 then Result := mgBasta else Result := TMeglio(FScelta);
end;

procedure TfMain.MostraNonAperto;
begin
  FAspetto := True;
  FRiprovo := True;
  lblEsito.Caption := Tr('Il programma non si è aperto. Può capitare: di solito basta riprovare.');
  btnVai.Caption := Tr('Riprova');
  btnVai.Enabled := True;
  btnAltra.Caption := Tr('Prova altro');
  btnAltra.Show;
  pbAvanza.Hide;
  Disponi;
end;

{ Travaso si toglie di mezzo solo quando il programma si vede davvero. }
procedure TfMain.Apri(const ADir, ANome: string);
begin
  if tmApre.Enabled then Exit;
  FApreId := ExtractFileName(ExcludeTrailingPathDelimiter(ADir));
  FApre := ANome;
  FApreGiri := 0;
  FApreErrori := 0;
  FAvviso := '';
  ApriProgramma(ADir);
  lblEsito.Font.Color := clWindowText;
  lblEsito.Caption := Tr('Si sta aprendo...');
  btnVai.Enabled := False;
  tmApre.Enabled := True;
  Disponi;
end;

procedure TfMain.ApreTic(Sender: TObject);
var e: TEsitoFinestra; t: string; pid: Integer; vivo: Boolean;
begin
  Inc(FApreGiri);
  e := FinestraDi(FApreId, t);
  vivo := False;
  if e <> efAperta then
    for pid in Processi do if (pid > 1) and HaId(pid, FApreId) then begin vivo := True; Break; end;
  { Un errore di Wine con il programma ancora vivo: mezzo minuto di pazienza, poi
    decide se risponde. }
  if (e = efErrore) and vivo then
  begin
    Inc(FApreErrori);
    if FApreErrori < 60 then Exit;
    if FinestraRisponde(FApreId) then e := efAperta;
  end;
  { Aperto, oppure vivo da un po' senza finestre: sta nella barra, o e' un
    programma Linux di cui le finestre non si vedono da qui. }
  if FApreCome = acWindows then t := 'x' else t := '';
  if (e = efAperta) or (vivo and (e = efNessuna) and (FApreGiri >= IfThen(t <> '', 120, 24)))
    { Un sito o un Flatpak passa la mano al programma vero e finisce. }
    or (not vivo and (e = efNessuna) and (FApreCome = acLinux) and (FApreGiri >= 6)) then
  begin
    tmApre.Enabled := False;
    Close;
    Exit;
  end;
  if (e = efNessuna) and (vivo or (FApreGiri < 16)) then Exit;
  { Con la scheda NVIDIA non va: si riapre da soli con quella normale. }
  if ProvatoConNvidia(CartellaSchede + FApreId) then
  begin
    ChiudiProgramma(FApreId);
    FApreGiri := 0;
    FApreErrori := 0;
    ApriProgramma(CartellaSchede + FApreId);
    lblEsito.Caption := Tr('Con la scheda NVIDIA non va: lo riapro con quella normale...');
    Disponi;
    Exit;
  end;
  tmApre.Enabled := False;
  t := Tr('«') + FApre + Tr('» non si è aperto. ');
  if e = efErrore then t := Tr('«') + FApre + Tr('» si è aperto con un errore. ');
  t := t + Tr('Riprova');
  if FApreCome = acWindows then t := t + Tr('; se succede ancora, usa Valuta Malfunzionamenti in Installate');
  t := t + '.';
  FApre := '';
  if FBarra <> nil then Mostra;
  if pnlProg.Visible then
  begin
    lblEsito.Font.Color := Rosso;
    lblEsito.Caption := t;
    btnVai.Enabled := True;
  end
  else FAvviso := t;
  Disponi;
end;

{ Accanto a un programma Windows in corso, "Apri" diventa "Chiudi". }
procedure TfMain.AccesiTic(Sender: TObject);
var i, k: Integer; vivo: Boolean; n: string; r: TRect;
begin
  if (FRicette = nil) and (FLavoro = nil) and (FRicerca = nil) and (Now - FRicetteQuando > 0.25) then
  begin
    FRicetteQuando := Now;
    FRicette := TElencoRicette.Create(True);
    FRicette.FreeOnTerminate := True;
    FRicette.OnTerminate := @RicetteArrivate;
    FRicette.Start;
  end;
  if (FApri = nil) or not Visible or not pnlCasa.Visible or ((Sender <> nil) and not pnlElenco.Visible) then Exit;
  for i := 0 to High(FApri) do
  begin
    if not FElenco[i].Completo then Continue;
    vivo := InCorso(FElenco[i]);
    if not vivo then FChiude[i] := 0
    else if FChiude[i] > 0 then
    begin
      Inc(FChiude[i]);
      if (FChiude[i] > 3) and SoloResti(FElenco[i]) then
      begin
        ForzaChiusura(FElenco[i]);
        FChiude[i] := 0;
        vivo := InCorso(FElenco[i]);
      end
      else if FChiude[i] > 8 then FChiude[i] := -1;
    end;
    if not vivo then n := Tr('Apri')
    else if FChiude[i] < 0 then n := Tr('Forza la chiusura')
    else if FChiude[i] > 0 then n := Tr('Chiudo...')
    else n := Tr('Chiudi');
    if FApri[i].Caption = n then Continue;
    FApri[i].Caption := n;
    FApri[i].Enabled := FChiude[i] <= 0;
    if FChiude[i] < 0 then k := 150 else k := 100;
    r := FApri[i].BoundsRect;
    FApri[i].SetBounds(r.Right - k, r.Top, k, r.Bottom - r.Top);
    if FValuta[i] <> nil then FValuta[i].Visible := FChiude[i] >= 0;
  end;
end;

procedure TfMain.ChiudiClick(I: Integer);
begin
  if FChiude[I] < 0 then
  begin
    if QuestionDlg(Tr('Forza la chiusura'), Tr('Chiudo «') + FElenco[I].Nome +
      Tr('» con la forza? Quello che non hai salvato va perso.'), mtWarning,
      [mrYes, Tr('Forza la chiusura'), mrNo, Tr('Annulla'), 'IsDefault', 'IsCancel'], 0) <> mrYes then Exit;
    if I > High(FElenco) then Exit;
    Screen.Cursor := crHourGlass;
    ForzaChiusura(FElenco[I]);
    Screen.Cursor := crDefault;
    FChiude[I] := 0;
  end
  else if SoloResti(FElenco[I]) then ForzaChiusura(FElenco[I])
  { Nessuna finestra a cui chiederlo: resta solo la forza. }
  else if ChiediChiusura(ExtractFileName(ExcludeTrailingPathDelimiter(FElenco[I].Dir))) = 0 then FChiude[I] := -1
  else FChiude[I] := 1;
  AccesiTic(nil);
end;

{ Le ricette nuove valgono da adesso, se nessun lavoro le sta usando. }
procedure TfMain.RicetteArrivate(Sender: TObject);
begin
  FRicette := nil;
  if FLavoro = nil then CaricaRicette;
end;

procedure TfMain.ApriClick(Sender: TObject);
var p: TProgramma;
begin
  p := FElenco[TButton(Sender).Tag];
  if p.Completo and InCorso(p) then begin ChiudiClick(TButton(Sender).Tag); Exit; end;
  if p.Completo then
  begin
    FApreCome := acWindows;
    if p.AppImage then FApreCome := acAppImage;
    if p.Sito or (p.Flatpak <> '') or (p.Pacchetto <> '') then FApreCome := acLinux;
    Apri(p.Dir, p.Nome);
    Exit;
  end;
  if FileExists(p.Origine) then Carica(p.Origine)
  else begin
    FAvviso := Tr('Non trovo più ') + ExtractFileName(p.Origine) + Tr(': trascinalo di nuovo qui.');
    Disponi;
  end;
end;

procedure TfMain.Aspetta;
begin
  Application.ProcessMessages;
end;

{ Toglie una cartella nostra: cestino, oppure per sempre se l'utente accetta. }
function TfMain.Togli(const ADir, ANome: string): Boolean;
begin
  if not DirectoryExists(ADir) then Exit(True);
  Result := NelCestino(ADir);
  if not Result and (QuestionDlg(Tr('Disinstalla'), Tr('Non riesco a usare il cestino. Elimino «') + ANome +
    Tr('» per sempre? Non si potrà recuperare.'), mtWarning,
    [mrYes, Tr('Elimina per sempre'), mrNo, Tr('Annulla'), 'IsDefault', 'IsCancel'], 0) = mrYes) then
    Result := EliminaPerSempre(ADir);
end;

function TfMain.Rimuovi(const P: TProgramma): Boolean;
var l: TStringList; s, t{$IFNDEF DARWIN}, punto{$ENDIF}: string; r: Integer; {$IFNDEF DARWIN}q: TProgramma;{$ENDIF}
begin
  Result := False;
  {$IFNDEF DARWIN} punto := LeggiIni(p.Dir + '/travaso.ini', 'rete', 'punto'); {$ENDIF}
  if FinestraDi(ExtractFileName(p.Dir), t) <> efNessuna then
  begin
    ShowMessage(Tr('«') + p.Nome + Tr('» è aperto. Chiudilo, poi riprova.'));
    Exit;
  end;
  s := '';
  l := TStringList.Create;
  try
    FileSalvati(p, l);
    if l.Count > 0 then
    begin
      s := Tr('Attenzione: dentro ci sono file che potresti aver salvato tu:') + LineEnding;
      for r := 0 to l.Count - 1 do
        if r < 5 then s := s + '  • ' + ExtractFileName(l[r]) + LineEnding;
      if l.Count > 5 then s := s + Format(Tr('  e altri %d'), [l.Count - 5]) + LineEnding;
      s := s + LineEnding;
    end;
  finally
    l.Free;
  end;
  s := s + Tr('Disinstallo «') + p.Nome + Tr('»? ');
  if p.Disinstalla <> '' then s := s + Tr('Si apre il suo programma di disinstallazione.')
  else if (p.Flatpak <> '') or (p.Pacchetto <> '') then s := s + Tr('I tuoi documenti restano dove sono.')
  else if p.Sito then s := s + Tr('Esci anche dal tuo accesso.')
  else if (p.Cartella <> '') or p.AppImage then s := s + Tr('Finisce nel cestino.')
  else s := s + Tr('Lo tolgo dal menu; i suoi file restano dove sono.');
  if QuestionDlg(Tr('Disinstalla'), s, mtConfirmation,
    [mrYes, Tr('Disinstalla'), mrNo, Tr('Annulla'), 'IsDefault', 'IsCancel'], 0) <> mrYes then Exit;
  Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    if p.Disinstalla <> '' then
    begin
      Disinstalla(p, @Aspetta);
      if FileExists(NelComune(p)) then
      begin
        ShowMessage(Tr('«') + p.Nome + Tr('» risulta ancora installato: lo lascio nell''elenco.'));
        Exit;
      end;
    end;
    if (p.Pacchetto <> '') and not TogliPacchetto(p.Pacchetto) then
    begin
      ShowMessage(Tr('Non riesco a rimuovere «') + p.Nome + Tr('». Se è aperto, chiudilo e riprova.'));
      Exit;
    end;
    if p.Flatpak <> '' then
    begin
      RunCommand('flatpak', ['uninstall', Ambito, '-y', '--noninteractive', p.Flatpak], t);
      if RunCommand('flatpak', ['info', Ambito, p.Flatpak], t) then
      begin
        ShowMessage(Tr('Non riesco a rimuovere «') + p.Nome + Tr('». Se è aperto, chiudilo e riprova.'));
        Exit;
      end;
    end;
    if (p.Cartella <> '') and not Togli(p.Cartella, p.Nome) then Exit;
    {$IFNDEF DARWIN} TogliAltreVoci(p); {$ENDIF}
    Result := Togli(p.Dir, p.Nome);
    if Result then TogliVoceMenu(IdMenu(p.Dir));
    {$IFNDEF DARWIN}
    { L'ultimo programma di quella cartella di rete: si toglie anche il collegamento. }
    if Result and (punto <> '') then
    begin
      for q in Programmi do
        if LeggiIni(q.Dir + '/travaso.ini', 'rete', 'punto') = punto then punto := '';
      if (punto <> '') and Scollega(punto) then TogliDisco(AmbienteDi(p.Wine), punto);
    end;
    {$ENDIF}
    {$IFDEF DARWIN} if Result then TogliApp(ExtractFileName(p.Dir)); {$ENDIF}
    if Result then TogliComando(p.Dir);
    FAvviso := '';
  finally
    Screen.Cursor := crDefault;
    Enabled := True;
  end;
end;

{ Distrugge i pulsanti, quindi l'elenco si rifa' dopo il clic. }
procedure TfMain.RimuoviClick(Sender: TObject);
begin
  Rimuovi(FElenco[TButton(Sender).Tag]);
  Application.QueueAsyncCall(@CasaDopo, 0);
end;

procedure TfMain.RimettiClick(Sender: TObject);
begin
  RimettiVoce(FElenco[TButton(Sender).Tag]);
  Application.QueueAsyncCall(@CasaDopo, 0);
end;

{ Disinstalla di Mint toglie solo la voce dal menu: il programma resta sul disco.
  Si chiede una volta, poi decide l'utente dall'elenco. }
procedure TfMain.VociTolte(Data: PtrInt);
var p: TProgramma; f: string; r: Integer;
begin
  for p in Programmi do
  begin
    f := p.Dir + '/travaso.ini';
    if not SenzaVoce(p) then
    begin
      if LeggiIni(f, 'programma', 'senzavoce') <> '' then ScriviIniIn(f, 'programma', 'senzavoce', '');
      Continue;
    end;
    if LeggiIni(f, 'programma', 'senzavoce') = '1' then Continue;
    r := QuestionDlg('Travaso', Tr('«') + p.Nome + Tr('» non è più nel menu, ma è ancora installato.'),
      mtConfirmation, [mrYes, Tr('Rimetti nel menu'), mrNo, Tr('Disinstalla'), mrCancel, Tr('Lascia così'), 'IsCancel'], 0);
    if r = mrYes then RimettiVoce(p)
    else if (r <> mrNo) or not Rimuovi(p) then ScriviIniIn(f, 'programma', 'senzavoce', '1');
  end;
  Casa;
end;

procedure TfMain.RimuoviDaMenu(const AId: string);
var p: TProgramma;
begin
  for p in Programmi do
    if ExtractFileName(p.Dir) = AId then Rimuovi(p);
end;

procedure TfMain.CasaDopo(Data: PtrInt);
begin
  Casa;
end;

procedure TfMain.Libera;
begin
  FreeAndNil(FMotore);
  FreeAndNil(FAnalisi);
end;

procedure TfMain.FormDestroy(Sender: TObject);
begin
  {$IFNDEF DARWIN}
  SmettiDiAscoltare;
  FArrivati.Free;
  {$ENDIF}
  Libera;
end;

procedure TfMain.FormDropFiles(Sender: TObject; const FileNames: array of string);
begin
  {$IFDEF DARWIN}
  if FDalFinder then
  begin
    FDalFinder := False;
    if (FLavoro = nil) and (FRicerca = nil) and pnlCasa.Visible then Nascondi;
    Exit;
  end;
  Mostra;
  {$ENDIF}
  if (Length(FileNames) = 0) or (FLavoro <> nil) or (FRicerca <> nil) then Exit;
  { Un indirizzo trascinato dal browser vale come incollato nella ricerca. }
  if StartsText('https://', FileNames[0]) or StartsText('http://', FileNames[0]) then
  begin
    FAperto := False;
    Casa;
    edCerca.OnChange := nil;
    edCerca.Text := Trim(FileNames[0]);
    edCerca.OnChange := @CercaCambia;
    FPrimaCercato := Length(edCerca.Text);
    CercaClick(nil);
  end
  else Carica(FileNames[0]);
end;

procedure TfMain.pbInvitoClick(Sender: TObject);
begin
  if FRicerca <> nil then Exit;
  if dlgApri.Execute then Carica(dlgApri.FileName);
end;

{ Un AppImage che c'e' gia': la domanda da fare prima di sostituirlo, o ''.
  La versione si legge dal file com'e' adesso, perche' certi si aggiornano da soli. }
function AlPostoDi(const ANome, AVersione, AFile: string): string;
var p: TProgramma; d, f, v: string;
begin
  Result := '';
  for p in Programmi do
  begin
    f := p.Dir + '/programma.AppImage';
    if not p.AppImage or not p.Completo or not SameText(p.Nome, ANome) or not FileExists(f) then Continue;
    d := NomeTemporaneo;
    v := LeggiAppImage(f, d, False).Versione;
    TogliTemporanea(d);
    if (v <> '') and (v = AVersione) then Result := Tr('Hai già la ') + v + Tr('. La sostituisco con questa copia?')
    else if (v <> '') and (AVersione <> '') then
      Result := Tr('Sostituisco la ') + v + Tr(' con la ') + AVersione + '?'
    else Result := Tr('Ce l''hai già. La sostituisco con questa copia?');
    Result := Result + Tr(' Impostazioni e voce di menu restano.');
    Exit;
  end;
end;

procedure TfMain.Carica(const AFile: string; const ANome: string);
var uno: TVersioni; ico, png, dir: string; app: TDatiApp;
begin
  { Un file trascinato non c'entra con quello che si era cercato. }
  if ANome = '' then
  begin
    edCerca.OnChange := nil;
    edCerca.Text := '';
    edCerca.OnChange := @CercaCambia;
  end;
  Libera;
  FFinito := False;
  FScheda := Default(TScheda);
  FAnalisi := TAnalisi.Create;
  FAnalisi.Leggi(AFile);
  if FAnalisi.Impossibile <> '' then
  begin
    FAvviso := Tr('«') + ExtractFileName(ExcludeTrailingPathDelimiter(AFile)) + Tr('» ') +
      FAnalisi.Impossibile + '.';
    Casa;
    Exit;
  end;
  FLinux := Default(TVersione);
  { Dal catalogo: la versione Linux l'utente l'ha gia' vista. }
  if ANome <> '' then FAnalisi.Nome := ANome
  {$IFNDEF DARWIN}
  else if FAnalisi.Genere in [gDeb, gRpm] then
  begin
    { Un pacchetto grosso prende qualche secondo. }
    Screen.Cursor := crHourGlass;
    FAvviso := Tr('Controllo il pacchetto...');
    pbInvito.Repaint;
    Application.ProcessMessages;
    try
      if FAnalisi.Genere = gRpm then FLinux := EsaminaPacco(AFile, paRpm) else FLinux := EsaminaPacco(AFile, paDeb);
      MettiIcona(FLinux, False);
      SetLength(uno, 1);
      uno[0] := FLinux;
      ScaricaIcone(uno);
      FLinux := uno[0];
      MettiIcona(FLinux, True);
    finally
      Screen.Cursor := crDefault;
    end;
    if FLinux.Modo = mNessuno then
    begin
      FAvviso := Tr('«') + ExtractFileName(AFile) + Tr('» ') + LineEnding + FLinux.Frase;
      Casa;
      Exit;
    end;
  end
  {$ENDIF}
  else if FAnalisi.Genere <> gAppImage then
    FLinux := CercaVersione(FAnalisi.Nome, FAnalisi.Azienda, AFile);
  if (FAnalisi.Genere = gStore) and (FLinux.Modo = mNessuno) then
  begin
    FAvviso := Tr('«') + FAnalisi.Nome + Tr('» viene dal Microsoft Store e su Linux non si può installare. ' +
      'Cerca sul sito del programma un file .exe o la versione per Linux.');
    Casa;
    Exit;
  end;
  FAvviso := '';
  dir := '';
  if FAnalisi.Genere = gAppImage then
  begin
    dir := NomeTemporaneo;
    app := LeggiAppImage(AFile, dir, False);
    FAnalisi.Nome := app.Nome;
    FLinux.Frase := AlPostoDi(app.Nome, app.Versione, AFile);
  end;
  RifaiMotore;
  lblNome.Caption := FAnalisi.Nome;
  if FAnalisi.Genere = gAppImage then lblTipo.Caption := Tr('Programma per Linux')
  else lblTipo.Caption := Tr('Programma per Windows');
  imgIcona.Picture.Clear;
  ico := NomeTemporaneo;
  png := ico + '.png';
  try
    if FileExists(IconaTravaso) then imgIcona.Picture.LoadFromFile(IconaTravaso);
    if FAnalisi.Genere = gAppImage then
    begin
      if (app.Icona <> '') and ImmagineInPng(app.Icona, png) then imgIcona.Picture.LoadFromFile(png);
      TogliTemporanea(dir);
    end
    else if EstraiIcona(AFile, ico) and IcoInPng(ico, png) then
      imgIcona.Picture.LoadFromFile(png);
    if LowerCase(ExtractFileExt(FLinux.Icona)) = '.svg' then
    begin
      if ImmagineInPng(FLinux.Icona, png) then imgIcona.Picture.LoadFromFile(png);
    end
    else if FLinux.Icona <> '' then imgIcona.Picture.LoadFromFile(FLinux.Icona);
  except
    on E: Exception do ;   // un'icona che manca non ferma il resto
  end;
  DeleteFile(ico);
  DeleteFile(png);
  Presenta;
end;

procedure TfMain.Presenta;
var s: string;
begin
  s := '';
  if FMotore.Avvisi.Count > 0 then
  begin
    s := FMotore.Avvisi[0];
    if FMotore.Avvisi.Count > 1 then
      s := s + Format(Tr(' (e altri %d file)'), [FMotore.Avvisi.Count - 1]);
  end;
  lblEsito.Font.Color := Rosso;
  if s = '' then
  begin
    lblEsito.Font.Color := clWindowText;
    s := FMotore.Informazione;
  end;
  lblDettagli.Show;
  lblEsito.Caption := s;
  if FLinux.Modo <> mNessuno then
  begin
    lblNome.Caption := FLinux.Nome;
    lblTipo.Caption := Provenienza(FLinux);
  end;
  btnVai.Caption := Tr('Installa');
  btnAltra.Caption := Tr('Versione Windows');
  if FLinux.Aggiorna then btnVai.Caption := Tr('Aggiorna')
  else if FLinux.Presente <> '' then btnVai.Caption := Tr('Apri')
  else if FLinux.Modo = mUfficiale then btnVai.Caption := Tr('Apri il sito')
  else if (FAnalisi.Genere = gAppImage) and (FLinux.Frase <> '') then btnVai.Caption := Tr('Sostituisci');
  if FLinux.Dubbio then
  begin
    lblTipo.Caption := FLinux.Descr;
    if FLinux.Presente <> '' then btnVai.Caption := Tr('Sì, apri') else btnVai.Caption := Tr('Sì, installa');
    btnAltra.Caption := Tr('No, quello Windows');
  end;
  btnAltra.Visible := (FLinux.Modo <> mNessuno) and not (FAnalisi.Genere in [gStore, gDeb, gRpm]);
  btnVai.Enabled := True;
  btnAltro.Caption := Tr('Indietro');
  btnAltro.Enabled := True;
  pbAvanza.Hide;
  FVediPassi := False;
  pnlCasa.Hide;
  pnlProg.Show;
  Disponi;
end;

procedure TfMain.AltraClick(Sender: TObject);
begin
  if FAspetto then
  begin
    FAspetto := False;
    btnVai.Enabled := False;
    btnAltra.Hide;
    lblEsito.Caption := Tr('Va bene, torno indietro e provo altro...');
    pbAvanza.Show;
    FScelta := Ord(mgNo);
    Disponi;
    Exit;
  end;
  if FLavoro <> nil then Exit;
  FLinux := Default(TVersione);
  lblNome.Caption := FAnalisi.Nome;
  lblTipo.Caption := Tr('Programma per Windows');
  FFinito := False;
  RifaiMotore;
  Presenta;
end;

procedure TfMain.btnVaiClick(Sender: TObject);
var o: string;
begin
  if FAspetto then
  begin
    FAspetto := False;
    btnVai.Enabled := False;
    btnAltra.Hide;
    if FRiprovo then
    begin
      lblEsito.Caption := Tr('Riapro il programma...');
      pbAvanza.Show;
    end;
    FScelta := Ord(mgSi);
    Disponi;
    Exit;
  end;
  if FScheda.Url <> '' then
  begin
    if FRicerca <> nil then Exit;
    Avvia(cosaScarica);
    FRicerca.Start;
    Exit;
  end;
  if (not FFinito) and (FLinux.Presente <> '') then
  begin
    ApriVoce(FLinux.Presente);
    Close;
    Exit;
  end;
  if (not FFinito) and (FLinux.Modo = mUfficiale) then
  begin
    OpenURL(FLinux.Url);
    lblEsito.Caption := Tr('Scaricala da lì. Se è un file .AppImage, trascinalo qui.');
    Disponi;
    Exit;
  end;
  if FFinito and (FMotore.Riuscito or FMotore.Valuta) then
  begin
    { La prova l'ha gia' aperto: non serve un'altra volta. }
    if FinestraDi(ExtractFileName(FMotore.Scheda), o) = efAperta then begin Close; Exit; end;
    FApreCome := acWindows;
    if FLinux.Modo <> mNessuno then FApreCome := acLinux
    else if FAnalisi.Genere = gAppImage then FApreCome := acAppImage;
    Apri(FMotore.Scheda, FAnalisi.Nome);
    Exit;
  end;
  if FFinito then
  begin
    { Riprova: quello gia' fatto non si rifa'. }
    RifaiMotore;
  end;
  FFinito := False;
  lblEsito.Font.Color := clWindowText;
  lblEsito.Caption := '';
  pbAvanza.Style := pbstNormal;
  pbAvanza.Position := 0;
  pbAvanza.Show;
  btnAltra.Hide;
  btnVai.Enabled := False;
  btnAltro.Caption := Tr('Annulla');
  FLavoro := TLavoro.Create(True);
  FLavoro.Motore := FMotore;
  FLavoro.OnTerminate := @Finito;
  FLavoro.FreeOnTerminate := True;
  FLavoro.Start;
  {$IFDEF DARWIN} ChiediNotifiche; {$ENDIF}
  Disponi;
end;

procedure TfMain.Finito(Sender: TObject);
var s: string;
begin
  FAspetto := False;
  FLavoro := nil;
  FFinito := True;
  btnVai.Enabled := True;
  btnAltro.Enabled := True;
  btnAltro.Caption := Tr('Indietro');
  pbAvanza.Style := pbstNormal;
  pbAvanza.Hide;
  if FMotore.Valuta then
  begin
    btnAltra.Hide;
    lblEsito.Caption := FMotore.Messaggio;
    btnVai.Caption := Tr('Apri');
  end
  else if FMotore.Riuscito then
  begin
    lblNome.Caption := FAnalisi.Nome;
    lblEsito.Caption := {$IFDEF DARWIN}Tr('È pronto. Lo trovi con Spotlight, o dall''icona di Travaso in alto.'){$ELSE}Tr('È pronto. Lo trovi nel menu delle applicazioni.'){$ENDIF};
    btnVai.Caption := Tr('Apri');
    { Un pacchetto senza voce di menu: niente da aprire. }
    if not FileExists(FMotore.Scheda + '/avvia.sh') then
    begin
      lblEsito.Caption := FMotore.Messaggio;
      btnVai.Enabled := False;
    end;
    { L'installatore preso dal catalogo ha finito il suo compito. }
    if (FScaricato <> '') and (FAnalisi.FilePath = FScaricato) and
      (LeggiIni(FMotore.Scheda + '/travaso.ini', 'programma', 'exe') <> FScaricato) then
      EliminaPerSempre(ExcludeTrailingPathDelimiter(CartellaScaricati));
  end
  else begin
    if not FMotore.Annullato then lblEsito.Font.Color := Rosso;
    lblEsito.Caption := FMotore.Messaggio;
    btnVai.Caption := Tr('Riprova');
  end;
  {$IFDEF DARWIN}
  AvanzaDock(-1);
  if not Active and not FMotore.Annullato then
  begin
    Notifica(FAnalisi.Nome, lblEsito.Caption);
    RichiamaAttenzione;
  end;
  {$ENDIF}
  if FMotore.Riuscito then RifaiBarra;
  { Nascosto e riuscito: basta la notifica. Se serve l'utente, si fa vedere. }
  if not Visible and not FMotore.Riuscito then Mostra;
  { Se intanto l'utente faceva altro, lo avvisa il sistema. }
  if not Active and (Trova('notify-send') <> '') then
    RunCommand(Trova('notify-send'), ['-a', 'Travaso', '-i', IconaTravaso, '--',
      FAnalisi.Nome, lblEsito.Caption], s);
  Disponi;
  { Quello che c'e' da sapere di questo programma: una volta sola. }
  if FMotore.Riuscito and not FMotore.Valuta and (FMotore.Limite <> '') and
    (LeggiIni(FMotore.Scheda + '/travaso.ini', 'programma', 'avvisato') <> '1') then
  begin
    ScriviIniIn(FMotore.Scheda + '/travaso.ini', 'programma', 'avvisato', '1');
    MessageDlg(FAnalisi.Nome, FMotore.Limite, mtInformation, [mbOK], 0);
  end;
end;

procedure TfMain.btnAltroClick(Sender: TObject);
begin
  if FRicerca <> nil then
  begin
    btnAltro.Enabled := False;
    FRicerca.Basta := True;
    Exit;
  end;
  if FLavoro <> nil then
  begin
    btnAltro.Enabled := False;
    FMotore.Annulla;
    Exit;
  end;
  if (not FFinito) and (Trim(edCerca.Text) <> '') then
  begin
    { Scelto dalla ricerca e non ancora installato: si torna ai risultati. }
    Libera;
    FScheda := Default(TScheda);
    pnlProg.Hide;
    pnlCasa.Show;
    MostraTrovati;
    Exit;
  end;
  FAperto := False;
  if edCerca.Text <> '' then edCerca.Text := '' else Casa;
end;

procedure TfMain.btnDettagliClick(Sender: TObject);
begin
  { Primo clic: i passi. A lavoro finito, secondo clic: il registro. }
  if FMotore = nil then Exit;
  if FVediPassi and FFinito and FileExists(FMotore.Log) then OpenDocument(FMotore.Log)
  else FVediPassi := not FVediPassi;
  Disponi;
end;

procedure TfMain.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  { Sta togliendo un programma: chiudere adesso lascerebbe il lavoro a meta'. }
  if not Enabled then
  begin
    CanClose := False;
    Exit;
  end;
  if (FRicerca <> nil) and (FRicerca.Cosa <> cosaScarica) then
  begin
    FRicerca.OnTerminate := nil;
    FRicerca := nil;
  end;
  CanClose := (FLavoro = nil) and (FRicerca = nil);
  { Nascosto, il lavoro va avanti: alla fine avvisa. }
  if not CanClose and not FEsci and (FBarra <> nil) then
  begin
    Hide;
    Exit;
  end;
  if not CanClose then
    ShowMessage(Tr('Sto ancora preparando il programma. Premi Annulla, poi chiudi.'));
  if CanClose and not FEsci and (FBarra <> nil) then
  begin
    CanClose := False;
    Nascondi;
  end;
  FEsci := False;
end;

{ Chiamata dal thread di lavoro. }
procedure TfMain.Cambiato;
begin
  TThread.Synchronize(nil, @Ridisegna);
end;

procedure TfMain.Ridisegna;
var i, n: Integer;
begin
  pbPassi.Invalidate;
  if (FMotore = nil) or (FLavoro = nil) or FAspetto then Exit;
  n := 0;
  for i := 0 to High(FMotore.Passi) do if FMotore.Passi[i].Stato in [stFatto, stErrore] then Inc(n);
  pbAvanza.Max := Length(FMotore.Passi) * 2;
  pbAvanza.Position := n * 2 + 1;
  {$IFDEF DARWIN} Dock; {$ENDIF}
  if (FMotore.Fase <> '') and (lblEsito.Caption <> FMotore.Fase) then
  begin
    lblEsito.Caption := FMotore.Fase;
    Disponi;
  end;
end;

procedure TfMain.RifaiMotore;
begin
  FreeAndNil(FMotore);
  FMotore := TMotore.Create(FAnalisi, @Cambiato);
  FMotore.Chiedi := @Chiedi;
  {$IFNDEF DARWIN} FMotore.ChiediRete := @ChiediRete; {$ENDIF}
  FMotore.NonAperto := @NonAperto;
  FMotore.Linux := FLinux;
  FMotore.Schermo := Point(Monitor.WorkareaRect.Width, Monitor.WorkareaRect.Height);
  FMotore.Pianifica;
end;

{ Arriva dal thread di lavoro: la domanda si fa in quello grafico. }
function TfMain.Chiedi(const S, ASi, ANo: string): Boolean;
begin
  FDomanda := S;
  FDomandaSi := ASi;
  FDomandaNo := ANo;
  TThread.Synchronize(nil, @ChiediOra);
  Result := FRisposta;
end;

procedure TfMain.ChiediOra;
begin
  if FBarra <> nil then Mostra;
  FRisposta := QuestionDlg('Travaso', FDomanda, mtConfirmation,
    [mrYes, FDomandaSi, mrNo, FDomandaNo, 'IsDefault', 'IsCancel'], 0) = mrYes;
end;

{$IFNDEF DARWIN}
function TfMain.ChiediRete(var D: TDatiRete): Boolean;
begin
  FDatiRete := D;
  TThread.Synchronize(nil, @ChiediReteOra);
  D := FDatiRete;
  Result := FRisposta;
end;

{ Una volta sola per computer: come si entra nella cartella, e che disco diventa. }
procedure TfMain.ChiediReteOra;
var f: TForm; y: Integer; eNome, ePass: TEdit; cb: TComboBox; b: TButton; c: Char; frase: string;

  function Scritta(const S: string; X, W: Integer): TLabel;
  begin
    Result := TLabel.Create(f);
    Result.Parent := f;
    Result.WordWrap := True;
    Result.AutoSize := False;
    Result.SetBounds(X, y, W, 10);
    Result.Caption := S;
    Result.Height := Result.Canvas.TextHeight('Ag') * (1 + Result.Canvas.TextWidth(S) div (W - 20));
  end;

  function Casella(const S, V: string): TEdit;
  begin
    Inc(y, 8);
    Scritta(S, 20, 130);
    Dec(y, 8);
    Result := TEdit.Create(f);
    Result.Parent := f;
    Result.SetBounds(150, y, 270, 34);
    Result.Text := V;
    Inc(y, 44);
  end;

begin
  Mostra;
  f := TForm.CreateNew(Self);
  try
    f.Caption := Tr('Cartella di rete');
    f.BorderStyle := bsDialog;
    f.Position := poScreenCenter;
    f.ClientWidth := 440;
    eNome := nil; ePass := nil;
    y := 18;
    if FDatiRete.ChiediUtente then
    begin
      frase := FDatiRete.Errore;
      if frase = '' then
        frase := Tr('Scrivi il nome e la password che usi per entrare nella cartella «') + FDatiRete.Share +
          Tr('» del server «') + FDatiRete.Server + Tr('». Te li chiedo solo questa volta.');
      Inc(y, 14 + Scritta(frase, 20, 400).Height);
      eNome := Casella(Tr('Nome utente'), FDatiRete.Utente);
      ePass := Casella('Password', '');
      ePass.EchoMode := emPassword;
      ePass.PasswordChar := '*';
    end;
    if FDatiRete.DiscoFisso then
      Inc(y, 14 + Scritta(Tr('Sarà il disco ') + FDatiRete.Disco + Tr(':, come sugli altri computer.'), 20, 400).Height)
    else begin
      Inc(y, 10 + Scritta(Tr('Per il programma la cartella sarà un disco, con la stessa lettera su tutti i computer. ' +
        'Se in Windows ne usava una precisa, scegli quella.'), 20, 400).Height);
      Inc(y, 8);
      Scritta(Tr('Disco'), 20, 130);
      Dec(y, 8);
      cb := TComboBox.Create(f);
      cb.Parent := f;
      cb.Style := csDropDownList;
      cb.SetBounds(150, y, 90, 34);
      for c := 'D' to 'Y' do cb.Items.Add(c + ':');
      cb.ItemIndex := Ord(FDatiRete.Disco) - Ord('D');
      Inc(y, 48);
    end;
    b := TButton.Create(f);
    b.Parent := f;
    b.SetBounds(320, y, 100, 34);
    b.Caption := Tr('Continua');
    b.Default := True;
    b.ModalResult := mrOk;
    b := TButton.Create(f);
    b.Parent := f;
    b.SetBounds(212, y, 100, 34);
    b.Caption := Tr('Annulla');
    b.Cancel := True;
    b.ModalResult := mrCancel;
    f.ClientHeight := y + 52;
    if ePass <> nil then f.ActiveControl := ePass;
    FRisposta := f.ShowModal = mrOk;
    if not FRisposta then Exit;
    if eNome <> nil then
    begin
      FDatiRete.Utente := Trim(eNome.Text);
      FDatiRete.Password := ePass.Text;
    end;
    if not FDatiRete.DiscoFisso then FDatiRete.Disco := cb.Text[1];
  finally
    f.Free;
  end;
end;
{$ENDIF}

procedure TfMain.pbInvitoPaint(Sender: TObject);
var c: TCanvas; r: TRect; st: TTextStyle; m: Integer; s: string;
begin
  c := pbInvito.Canvas;
  r := pbInvito.ClientRect;
  c.Brush.Color := Misto(clBtnFace, Accento, 8);
  c.Pen.Color := Misto(clBtnFace, Accento, 60);
  c.Pen.Width := 1;
  c.Pen.Style := psDash;
  InflateRect(r, -1, -1);
  c.RoundRect(r, 18, 18);
  c.Pen.Style := psSolid;
  { Freccia in giu'. }
  m := pbInvito.Height div 2;
  c.Pen.Color := Accento;
  c.Pen.Width := 3;
  c.Line(30, m - 11, 30, m + 10);
  c.Line(22, m + 2, 30, m + 10);
  c.Line(38, m + 2, 30, m + 10);
  c.Pen.Width := 1;
  c.Brush.Style := bsClear;
  FillChar(st, SizeOf(st), 0);
  st.EndEllipsis := True;
  st.SingleLine := True;
  c.Font.Color := clWindowText;
  c.Font.Height := -16;
  c.Font.Style := [fsBold];
  r := Rect(56, 12, pbInvito.Width - 10, 34);
  if tmApre.Enabled then s := Tr('Apro ') + FApre + '...' else s := Saluto;
  c.TextRect(r, r.Left, r.Top, s, st);
  c.Font.Style := [];
  c.Font.Height := -13;
  s := Invito;
  if tmApre.Enabled then s := Tr('Travaso si chiude appena lo vedi');
  r := Rect(56, 34, pbInvito.Width - 10, pbInvito.Height - 4);
  if FAvviso <> '' then
  begin
    if FAvviso <> FNotizia then c.Font.Color := Rosso;
    s := FAvviso;
    st.SingleLine := False;
    st.Wordbreak := True;
    st.EndEllipsis := False;
  end;
  c.TextRect(r, r.Left, r.Top, s, st);
end;

procedure TfMain.pbPassiPaint(Sender: TObject);
var c: TCanvas; i, y, h: Integer; s: string; r: TRect; st: TTextStyle;
begin
  if FMotore = nil then Exit;
  c := pbPassi.Canvas;
  c.Brush.Style := bsClear;
  FillChar(st, SizeOf(st), 0);
  st.Layout := tlCenter;
  st.EndEllipsis := True;
  st.SingleLine := True;
  h := pbPassi.Height div Length(FMotore.Passi);
  if h > 30 then h := 30;
  for i := 0 to High(FMotore.Passi) do
  begin
    y := i * h + h div 2;
    c.Pen.Width := 2;
    c.Font.Style := [];
    c.Font.Height := -15;
    c.Font.Color := clWindowText;
    case FMotore.Passi[i].Stato of
      stAttesa: begin c.Pen.Color := {$IFDEF DARWIN}Tenue{$ELSE}clGrayText{$ENDIF}; c.Ellipse(4, y - 7, 18, y + 7); end;
      stInCorso:
        begin
          c.Pen.Color := Accento;
          c.Brush.Color := Accento;
          c.Ellipse(4, y - 7, 18, y + 7);
          c.Brush.Style := bsClear;
          c.Font.Style := [fsBold];
        end;
      stFatto:
        begin
          c.Pen.Width := 3;
          c.Pen.Color := Verde;
          c.Line(4, y, 9, y + 6);
          c.Line(9, y + 6, 19, y - 6);
        end;
      stErrore:
        begin
          c.Pen.Width := 3;
          c.Pen.Color := Rosso;
          c.Line(5, y - 6, 17, y + 6);
          c.Line(5, y + 6, 17, y - 6);
        end;
    end;
    s := FMotore.Passi[i].Testo;
    if FMotore.Passi[i].Nota <> '' then s := s + '  –  ' + FMotore.Passi[i].Nota;
    r := Rect(32, y - h div 2, pbPassi.Width, y + h div 2);
    c.TextRect(r, r.Left, r.Top, s, st);
  end;
end;

end.
