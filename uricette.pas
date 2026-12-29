unit uricette;
{ Le ricette di winetricks che Travaso usa da solo. Sono poche e scelte: solo
  file che Wine non ha, e che non peggiorano gli altri programmi. }

{$mode objfpc}{$H+}

interface

type
  TRicetta = record
    Id, Nome: string;
    Dll: string;        // inizio dei nomi dei file che porta
    Bit: Integer;       // 32 = solo programmi a 32 bit; 0 = tutti
    Forzate: string;    // librerie da preferire a quelle di Wine, per quel programma
    Strumento: string;  // comando che winetricks usa per aprire il pacchetto
  end;

const
  { Versione fissa, con la sua impronta: cambia solo aggiornando Travaso. }
  WTVersione = '20260125';
  WTUrl = 'https://raw.githubusercontent.com/Winetricks/winetricks/' + WTVersione + '/src/winetricks';
  WTImpronta = '431f82fc74000e6c864409f1d8fb495d696c03928808e3e8acffc45179312a7b';

  Ricette: array[0..12] of TRicetta = (
    (Id: 'mfc42'; Nome: 'librerie di Visual C++ 6'; Dll: 'mfc42';
     Bit: 32; Forzate: ''; Strumento: 'cabextract'),
    (Id: 'mfc70'; Nome: 'librerie di Visual C++ 2002'; Dll: 'mfc70';
     Bit: 32; Forzate: ''; Strumento: 'cabextract'),
    (Id: 'vcrun2005'; Nome: 'Microsoft Visual C++ 2005'; Dll: 'mfc80 mfcm80 msvcm80';
     Bit: 0; Forzate: 'atl80 msvcm80 msvcp80 msvcr80 vcomp'; Strumento: ''),
    (Id: 'vcrun2008'; Nome: 'Microsoft Visual C++ 2008'; Dll: 'mfc90 mfcm90 msvcm90';
     Bit: 0; Forzate: 'atl90 msvcm90 msvcp90 msvcr90 vcomp90'; Strumento: ''),
    (Id: 'vb6run'; Nome: 'supporto per Visual Basic 6'; Dll: 'msvbvm60';
     Bit: 32; Forzate: ''; Strumento: 'cabextract'),
    (Id: 'vb4run'; Nome: 'supporto per Visual Basic 4'; Dll: 'vb40032';
     Bit: 32; Forzate: ''; Strumento: 'unzip'),
    (Id: 'comctl32ocx'; Nome: 'controlli di Visual Basic'; Dll: 'mscomctl.ocx comctl32.ocx mscomct2.ocx';
     Bit: 32; Forzate: ''; Strumento: '7z'),
    (Id: 'comdlg32ocx'; Nome: 'finestre di dialogo di Visual Basic'; Dll: 'comdlg32.ocx';
     Bit: 32; Forzate: ''; Strumento: '7z'),
    (Id: 'richtx32'; Nome: 'casella di testo di Visual Basic'; Dll: 'richtx32.ocx';
     Bit: 32; Forzate: ''; Strumento: '7z'),
    (Id: 'tabctl32'; Nome: 'schede di Visual Basic'; Dll: 'tabctl32.ocx';
     Bit: 32; Forzate: ''; Strumento: '7z'),
    (Id: 'msflxgrd'; Nome: 'tabelle di Visual Basic'; Dll: 'msflxgrd.ocx';
     Bit: 32; Forzate: ''; Strumento: '7z'),
    (Id: 'mshflxgd'; Nome: 'tabelle avanzate di Visual Basic'; Dll: 'mshflxgd.ocx';
     Bit: 32; Forzate: ''; Strumento: '7z'),
    (Id: 'openal'; Nome: 'audio OpenAL'; Dll: 'openal32 wrap_oal';
     Bit: 0; Forzate: ''; Strumento: 'unzip'));

{ La ricetta che porta quel file, o -1. }
function RicettaPer(const AFile: string; ABit: Integer): Integer;

implementation

uses SysUtils, StrUtils;

function RicettaPer(const AFile: string; ABit: Integer): Integer;
var i, k: Integer;
begin
  Result := -1;
  if AFile = '' then Exit;
  for i := 0 to High(Ricette) do
    if (Ricette[i].Bit = 0) or (Ricette[i].Bit = ABit) then
      for k := 1 to WordCount(Ricette[i].Dll, [' ']) do
        if StartsText(ExtractWord(k, Ricette[i].Dll, [' ']), AFile) then Exit(i);
end;

end.
