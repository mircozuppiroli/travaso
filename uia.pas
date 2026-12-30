unit uia;
{ L'aiuto dell'IA, sul computer dell'utente e senza rete. Serve solo quando i
  rimedi conosciuti non bastano: legge gli errori e sceglie da un elenco chiuso.
  Usa il processore: impiega pochi secondi e va su qualsiasi scheda video. }

{$mode objfpc}{$H+}

interface

type
  TCura = record
    Id: string;        // ricetta di winetricks
    Che: string;       // spiegazione per il modello
  end;

const
  {$IFDEF DARWIN}
  MotoreUrl = 'https://github.com/ggml-org/llama.cpp/releases/download/b12393/llama-b12393-bin-macos-x64.tar.gz';
  MotoreImpronta = '14354032e3e2e72848c8f49eeb68acbe0ebc5afd2dbed766893dd42eed31740b';
  {$ELSE}
  MotoreUrl = 'https://github.com/ggml-org/llama.cpp/releases/download/b13721/llama-b13721-bin-ubuntu-vulkan-x64.tar.gz';
  MotoreImpronta = 'ccf4c5691d82352832cb7db4f019e2dac875ad92654ce5b706ad89db42bb3e01';
  {$ENDIF}
  ModelloUrl = 'https://huggingface.co/Qwen/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q4_K_M.gguf';
  ModelloImpronta = '7485fe6f11af29433bc51cab58009521f205840f5b4ae3a32fa7f92e8534fdf5';

  Cure: array[0..13] of TCura = (
    (Id: 'd3dx9'; Che: 'DirectX 9 helper libraries (D3DX9 shaders, effects, textures, meshes)'),
    (Id: 'd3dcompiler_47'; Che: 'Microsoft HLSL shader compiler'),
    (Id: 'dxvk'; Che: 'Direct3D 9/10/11 implemented on Vulkan, replaces Wine 3D rendering'),
    (Id: 'vcrun2022'; Che: 'Visual C++ 2015-2022 runtime'),
    (Id: 'msxml6'; Che: 'Microsoft XML parser 6 (MSXML2.DOMDocument.6.0)'),
    (Id: 'msxml3'; Che: 'Microsoft XML parser 3 (MSXML2.DOMDocument.3.0)'),
    (Id: 'gdiplus'; Che: 'Microsoft GDI+ 2D drawing library'),
    (Id: 'corefonts'; Che: 'Microsoft fonts: Arial, Times New Roman, Verdana, Courier New'),
    (Id: 'riched20'; Che: 'Microsoft RichEdit text control'),
    (Id: 'quartz'; Che: 'DirectShow video and audio playback'),
    (Id: 'xact'; Che: 'XACT and XAudio2 game audio engine'),
    (Id: 'dotnet48'; Che: 'Complete Microsoft .NET Framework 4.8: every System.* and Microsoft.* assembly and method that Mono lacks. Not third-party assemblies'),
    (Id: 'ie8'; Che: 'Internet Explorer 8: embedded web pages, mshtml, wininet, jscript'),
    (Id: 'vb6run'; Che: 'Visual Basic 6 runtime required by 32-bit VB6 applications and ActiveX OCX controls'));

function CartellaIA: string;
function IAPronta: Boolean;
{ Il computer ce la fa? Processore a 64 bit Intel/AMD, memoria e disco. }
function IAPossibile: Boolean;
{ Domanda gia' nel formato del modello. AEscluse: ricette provate, tra spazi. }
function Domanda(const ARegistro, AEscluse: string): string;
{ I casi che si riconoscono con certezza, senza IA; '' = nessuno. }
function Certa(const ARegistro, AEscluse: string): string;
{ Il testo dell'ultimo messaggio d'errore mostrato dal programma, o ''. }
function MessaggioErrore(const ARegistro: string): string;
function Grammatica(const AEscluse: string): string;
{ Dal testo del modello alla ricetta; '' = nessuna. }
function Risposta(const ATesto: string): string;
{ Le righe utili del registro di Wine, senza ripetizioni. }
function Riassunto(const ARegistro: string): string;

implementation

uses Classes, SysUtils, StrUtils, Process, usistema;

function CartellaIA: string;
begin
  Result := Dati + 'travaso/ia/';
end;

function IAPronta: Boolean;
begin
  Result := FileExists(CartellaIA + 'modello.gguf') and
    FileExists(CartellaIA + 'motore/llama-completion');
end;

{ AddDisk vuole una cartella che esista. }
function CartellaEsistente: string;
begin
  ForceDirectories(Dati + 'travaso');
  Result := Dati + 'travaso';
end;

function IAPossibile: Boolean;
var l: TStringList; s: string; kb: Int64; p: TProcess;
begin
  Result := False;
  {$IFDEF DARWIN}
  {$IFDEF CPUX86_64}
  p := TProcess.Create(nil);
  try
    p.Executable := '/usr/sbin/sysctl';
    p.Parameters.Add('-n');
    p.Parameters.Add('hw.memsize');
    p.Options := [poUsePipes, poWaitOnExit];
    p.Execute;
    l := TStringList.Create;
    try
      l.LoadFromStream(p.Output);
      kb := StrToInt64Def(Trim(l.Text), 0);
      Result := (p.ExitStatus = 0) and (kb >= Int64(8) * 1024 * 1024 * 1024) and
        (IAPronta or (DiskFree(AddDisk(CartellaEsistente)) > Int64(5) * 1024 * 1024 * 1024));
    finally
      l.Free;
    end;
  finally
    p.Free;
  end;
  {$ENDIF}
  {$ELSE}
  {$IFDEF CPUX86_64}
  l := TStringList.Create;
  try
    l.Text := LeggiProcTesto('/proc/meminfo');
    kb := 0;
    for s in l do
      if StartsStr('MemAvailable:', s) then kb := StrToInt64Def(ExtractWord(2, s, [' ']), 0);
    Result := (kb > 4 * 1024 * 1024) and (IAPronta or (DiskFree(AddDisk(CartellaEsistente)) > Int64(5) * 1024 * 1024 * 1024));
  finally
    l.Free;
  end;
  {$ENDIF}
  {$ENDIF}
end;

function Domanda(const ARegistro, AEscluse: string): string;
var c: TCura;
begin
  Result := '<|im_start|>system'#10 +
    'You diagnose Windows programs that fail under Wine. First name the failing component seen in the log, ' +
    'then pick the recipe that provides that component. Wine is always the platform. ' +
    'For a failed 32-bit OCX registration, choose vb6run only when the log indicates a missing Visual Basic 6 runtime; ' +
    'a regsvr32 exit code by itself does not prove that vb6run is missing. ' +
    'Answer none only when the cause is a missing program file, licence, network, hardware or disk. ' +
    'A .NET exception about a System.* or Microsoft.* assembly, type or method means dotnet48; ' +
    'an assembly from any other vendor means none.'#10'Recipes:'#10;
  for c in Cure do
    if Pos(' ' + c.Id + ' ', AEscluse) = 0 then Result := Result + '- ' + c.Id + ': ' + c.Che + #10;
  { Il registro non puo' chiudere la domanda e scriverne un'altra. }
  Result := Result + '- none: No recipe can help: missing program file, licence, network, hardware or disk problem' +
    '<|im_end|>'#10'<|im_start|>user'#10'Log:'#10 +
    StringReplace(ARegistro, '<|', '< |', [rfReplaceAll]) +
    #10'/no_think<|im_end|>'#10'<|im_start|>assistant'#10'<think>'#10#10'</think>'#10#10;
end;

function MessaggioErrore(const ARegistro: string): string;
const
  Segni: array[0..19] of string = ('error', 'impossibil', 'non riesc', 'non trovat',
    'non valid', 'non registrat', 'mancant', 'fallit', 'fail', 'cannot', 'can''t',
    'could not', 'couldn''t', 'unable', 'not found', 'missing', 'fehler', 'erreur',
    'exception', 'eccezione');
var s, t: string; k: Integer;
begin
  Result := '';
  for s in SplitString(ARegistro, #10) do
  begin
    k := Pos('msgbox:MSGBOX_OnInit L"', s);
    if k = 0 then Continue;
    t := Copy(s, k + 23, 600);
    if Pos('"', t) > 0 then SetLength(t, RPos('"', t) - 1);
    { Wine scrive gli a capo e le lettere accentate come sequenze. }
    t := StringReplace(StringReplace(t, '\n', ' ', [rfReplaceAll]), '\r', '', [rfReplaceAll]);
    k := Pos('\', t);
    while k > 0 do
    begin
      if (k + 4 <= Length(t)) and (StrToIntDef('$' + Copy(t, k + 1, 4), -1) >= 0) then
        t := Copy(t, 1, k - 1) + UTF8Encode(UnicodeString(WideChar(StrToInt('$' + Copy(t, k + 1, 4))))) +
          Copy(t, k + 5, MaxInt)
      else
        Delete(t, k, 1);
      k := PosEx('\', t, k + 1);
    end;
    Result := '';
    for k := 0 to High(Segni) do
      if Pos(Segni[k], LowerCase(t)) > 0 then Result := Trim(t);
  end;
end;

function Certa(const ARegistro, AEscluse: string): string;
const
  { Le firme con cui Microsoft pubblica i pezzi di .NET Framework. }
  Firme: array[0..2] of string = ('31bf3856ad364e35', 'b77a5c561934e089', 'b03f5f7f11d50a3a');
var f, s: string;
begin
  Result := '';
  if Pos(' dotnet48 ', AEscluse) > 0 then Exit;
  { Alcuni programmi .NET protetti contengono codice che solo l'originale accetta. }
  if Pos('Invalid IL code', ARegistro) > 0 then Exit('dotnet48');
  for s in SplitString(ARegistro, #10) do
    if (Pos('Could not load the file', s) > 0) or (Pos('Could not load file or assembly', s) > 0) then
      for f in Firme do
        if (Pos('PublicKeyToken=' + f, s) > 0) and
          ((Pos('''System.', s) > 0) or (Pos('''Microsoft.', s) > 0)) then Exit('dotnet48');
end;

function Grammatica(const AEscluse: string): string;
var c: TCura;
begin
  Result := 'root ::= "Component: " [^\n]{3,160} "\nRecipe: " r'#10'r ::= "none"';
  for c in Cure do
    if Pos(' ' + c.Id + ' ', AEscluse) = 0 then Result := Result + ' | "' + c.Id + '"';
  Result := Result + #10;
end;

function Risposta(const ATesto: string): string;
var k: Integer; c: TCura; s: string;
begin
  Result := '';
  k := RPos('Recipe: ', ATesto);
  if k = 0 then Exit;
  s := Trim(ExtractWord(1, Copy(ATesto, k + 8, 40), [' ', #10, #13, '[', '<']));
  for c in Cure do if c.Id = s then Exit(s);
end;

function Riassunto(const ARegistro: string): string;
var l, u: TStringList; s, r: string; k: Integer;
begin
  Result := '';
  l := TStringList.Create;
  u := TStringList.Create;
  try
    l.Text := ARegistro;
    for s in l do
    begin
      r := Trim(s);
      { "0658:trace:msgbox:MSGBOX_OnInit L"testo"" -> il messaggio mostrato. }
      k := Pos('msgbox:MSGBOX_OnInit ', r);
      if k > 0 then r := 'MessageBox: ' + Copy(r, k + 21, 400)
      else if Pos(':trace:', r) > 0 then Continue
      else begin
        k := Pos(':', r);
        if (k = 5) and (Pos(':err:', r) + Pos(':fixme:', r) + Pos(':warn:', r) = 5) then
          r := Copy(r, 6, MaxInt);
      end;
      if (r = '') or (Pos('winemenubuilder', r) > 0) or (Pos('.......', r) > 0) then Continue;
      r := Copy(r, 1, 300);
      if u.IndexOf(r) < 0 then u.Add(r);
    end;
    { I messaggi mostrati prima, poi le ultime righe. }
    for s in u do if StartsStr('MessageBox: ', s) and (Length(Result) < 1200) then Result := Result + s + #10;
    r := '';
    for k := u.Count - 1 downto 0 do
      if not StartsStr('MessageBox: ', u[k]) and (Length(r) < 2500) then r := u[k] + #10 + r;
    Result := Result + r;
  finally
    u.Free; l.Free;
  end;
end;

end.
