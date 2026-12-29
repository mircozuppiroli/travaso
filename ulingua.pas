unit ulingua;

{ Lingua di Travaso: italiano (scritto nel codice) o inglese (utesti_en.pas).
  Tr traduce un testo italiano; se manca la traduzione resta l'italiano.
  Senza una scelta dell'utente vale la lingua del computer: italiano se e'
  italiano, altrimenti inglese.
  Per un testo nuovo: scriverlo dentro Tr('...') e aggiungere la coppia in
  utesti_en.pas; strumenti/verifica_traduzioni.py controlla che non ne manchi. }

{$mode objfpc}{$H+}

interface

var
  Inglese: Boolean = False;

function Tr(const S: string): string;
{ AScelta: 'it', 'en' o '' (come il computer). Prima di avviare altri thread. }
procedure ImpostaLingua(const AScelta: string);

implementation

uses
  Classes, SysUtils, StrUtils{$IFDEF DARWIN}, Process{$ENDIF}, utesti_en;

var
  Indice: TStringList = nil;

function Tr(const S: string): string;
var i: Integer;
begin
  Result := S;
  if Inglese and Indice.Find(S, i) then Result := TestiEN[PtrInt(Indice.Objects[i])].En;
end;

function DelComputer: string;
begin
  Result := '';
  {$IFDEF DARWIN}
  if not RunCommand('/usr/bin/defaults', ['read', '-g', 'AppleLocale'], Result) then Result := '';
  Result := Trim(Result);
  {$ENDIF}
  if Result = '' then Result := GetEnvironmentVariable('LC_ALL');
  if Result = '' then Result := GetEnvironmentVariable('LC_MESSAGES');
  if Result = '' then Result := GetEnvironmentVariable('LANG');
end;

procedure ImpostaLingua(const AScelta: string);
begin
  if AScelta <> '' then Inglese := AScelta = 'en'
  else Inglese := not StartsText('it', DelComputer);
end;

procedure Prepara;
var i: Integer;
begin
  Indice := TStringList.Create;
  Indice.CaseSensitive := True;
  Indice.UseLocale := False;
  for i := 0 to High(TestiEN) do Indice.AddObject(TestiEN[i].It, TObject(PtrInt(i)));
  Indice.Sorted := True;
end;

initialization
  Prepara;

finalization
  FreeAndNil(Indice);

end.
