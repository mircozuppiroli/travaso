unit usaluto;

{ Il saluto in cima alla finestra, con il nome di chi sta usando il computer. }

{$mode objfpc}{$H+}

interface

function Saluto: string;
{ ANome: nome completo dell'account; AUtente: nome di accesso. }
function SalutoPer(const ANome, AUtente: string; AOra: Integer): string;

implementation

uses ulingua, SysUtils, StrUtils, LazUTF8
  {$IFDEF LCLGtk3}, BaseUnix, pwd{$ENDIF}
  {$IFDEF DARWIN}, Process{$ENDIF};

function SalutoPer(const ANome, AUtente: string; AOra: Integer): string;
var n: string;
begin
  case AOra of
    5..12: if Inglese and (AOra = 12) then Result := Tr('Buon pomeriggio') else Result := Tr('Buongiorno');
    13..17: Result := Tr('Buon pomeriggio');
  else
    Result := Tr('Buonasera');
  end;
  { Account di servizio e delle versioni "dal vivo": non sono persone. }
  if MatchText(AUtente, ['root', 'mint', 'ubuntu', 'liveuser', 'user', 'utente']) then Exit;
  n := ExtractWord(1, ExtractDelimited(1, ANome, [',']), [' ']);
  if n = '' then n := ExtractWord(1, AUtente, ['.', '-', '_', ' ']);
  if n = '' then Exit;
  n := UTF8UpperCase(UTF8Copy(n, 1, 1)) + UTF8Copy(n, 2, MaxInt);
  Result := Result + ', ' + n;
end;

function Saluto: string;
{$IFDEF LCLGtk3}
var p: PPasswd; o, m, s, c: Word;
{$ELSE}
var u, n: string; o, m, s, c: Word;
{$ENDIF}
begin
  DecodeTime(Now, o, m, s, c);
  {$IFDEF LCLGtk3}
  p := fpgetpwuid(fpGetuid);
  if p = nil then Exit(SalutoPer('', '', o));
  Result := SalutoPer(p^.pw_gecos, p^.pw_name, o);
  {$ELSE}
  u := GetEnvironmentVariable('USER');
  if u = '' then u := GetEnvironmentVariable('USERNAME');
  n := '';
  { Il nome per esteso, come lo mostra il sistema. }
  {$IFDEF DARWIN} if not RunCommand('/usr/bin/id', ['-F'], n) then n := ''; {$ENDIF}
  Result := SalutoPer(Trim(n), u, o);
  {$ENDIF}
end;

end.
