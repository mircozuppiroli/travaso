unit uriapri;
{ Solo Mac. "travaso --riapri" lavora senza finestra: deve partire e finire prima
  di Interfaces, altrimenti macOS lo prende per un secondo Travaso aperto, con la
  sua icona nel Dock. Per questo sta per prima fra le unit di travaso.lpr. }

{$mode objfpc}{$H+}

interface

implementation

uses BaseUnix, SysUtils, usistema;

initialization
  if (ParamCount = 1) and (ParamStr(1) = '--riapri') then
  begin
    try
      RiapriSeCade;
    except
      on E: Exception do ;
    end;
    fpExit(0);
  end;
end.
