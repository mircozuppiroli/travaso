unit uprima;

{ I comandi chiamati dal pacchetto (postinst e prerm), senza uno schermo. GTK
  invece lo pretende appena parte: per questo stanno nell'inizio di una unit che
  in travaso.lpr viene prima di Interfaces. Non spostarla da li'. }

{$mode objfpc}{$H+}

interface

implementation

uses BaseUnix, ulingua, usistema, usfondo;

initialization
  if (ParamCount = 1) and ((ParamStr(1) = '--insediati') or (ParamStr(1) = '--congedati')) then
  begin
    ImpostaLingua(LeggiIni(Dati + 'travaso/travaso.ini', 'travaso', 'lingua'));
    if ParamStr(1) = '--insediati' then Insediati else Congedati;
    fpExit(0);
  end;
end.
