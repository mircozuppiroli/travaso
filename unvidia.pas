unit unvidia;
{ La scheda NVIDIA dei computer con due schede video (Linux).

  Di solito il programma usa quella integrata, che consuma meno. Per passare
  all'altra bastano tre variabili, ma solo se il driver risponde: dopo un suo
  aggiornamento, e fino al riavvio, ogni programma mandato li' non parte. Per
  questo si chiede al driver ogni volta, non si guarda solo se la scheda c'e'.
  Se la NVIDIA e' l'unica scheda i programmi la usano gia', e qui si dice no. }

{$mode objfpc}{$H+}

interface

uses uprogrammi;

const
  { Per OpenGL la prima e la seconda, per Vulkan (DXVK, giochi) la terza. }
  VariabiliNvidia = '__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only';

function NvidiaPronta: Boolean;
{ La marca della scheda video che disegna di solito. }
function MarcaScheda: TMarca;

implementation

{$IFDEF LINUX}
uses SysUtils, dynlibs, usistema;

{ C'e' una scheda NVIDIA, e lo schermo lo tiene un'altra. }
function DueSchede: Boolean;
var sr: TSearchRec; v: string; nvidia, altra: Boolean;
begin
  nvidia := False;
  altra := False;
  if FindFirst('/sys/class/drm/card*', faAnyFile or faSymLink, sr) = 0 then
  repeat
    if Pos('-', sr.Name) > 0 then Continue;          // le uscite: card1-HDMI-A-1
    v := Trim(LeggiProcTesto('/sys/class/drm/' + sr.Name + '/device/vendor'));
    if v = '0x10de' then nvidia := True
    else if (v = '0x1002') or (v = '0x8086') then altra := True;
  until FindNext(sr) <> 0;
  FindClose(sr);
  Result := nvidia and altra;
end;

function DriverRisponde: Boolean;
type
  TSenza = function: LongInt; cdecl;
  TConta = function(out N: LongWord): LongInt; cdecl;
var h: TLibHandle; avvia, chiudi: TSenza; conta: TConta; n: LongWord;
begin
  Result := False;
  h := LoadLibrary('libnvidia-ml.so.1');
  if h = NilHandle then Exit;
  avvia := TSenza(GetProcAddress(h, 'nvmlInit_v2'));
  chiudi := TSenza(GetProcAddress(h, 'nvmlShutdown'));
  conta := TConta(GetProcAddress(h, 'nvmlDeviceGetCount_v2'));
  if Assigned(avvia) and Assigned(chiudi) and Assigned(conta) and (avvia() = 0) then
  begin
    n := 0;
    Result := (conta(n) = 0) and (n > 0);
    chiudi();
  end;
  UnloadLibrary(h);
end;

function NvidiaPronta: Boolean;
begin
  { Per spegnerla a mano (0), o per le prove dove non c'e' (1). }
  if GetEnvironmentVariable('TRAVASO_NVIDIA') <> '' then
    Exit(GetEnvironmentVariable('TRAVASO_NVIDIA') = '1');
  Result := FileExists('/proc/driver/nvidia/version') and DueSchede and DriverRisponde;
end;

function MarcaScheda: TMarca;
var sr: TSearchRec; v: string;
begin
  Result := maNessuna;
  if FindFirst('/sys/class/drm/card*', faAnyFile or faSymLink, sr) = 0 then
  begin
    repeat
      if Pos('-', sr.Name) > 0 then Continue;          // le uscite: card1-HDMI-A-1
      v := Trim(LeggiProcTesto('/sys/class/drm/' + sr.Name + '/device/vendor'));
      { Se ce n'e' un'altra, la NVIDIA si usa solo quando lo si chiede. }
      if v = '0x1002' then Result := maAmd
      else if v = '0x8086' then Result := maIntel
      else if (v = '0x10de') and (Result = maNessuna) then Result := maNvidia;
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
end;
{$ELSE}
function NvidiaPronta: Boolean;
begin
  Result := False;
end;

function MarcaScheda: TMarca;
begin
  Result := maNessuna;
end;
{$ENDIF}

end.
