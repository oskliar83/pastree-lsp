unit CmHelpUse;

// Uses both helper units: CmHelp2 is named last, its helpers win.

interface

procedure HelpFar;

implementation

uses
  CmHelp, CmHelp2;

procedure HelpFar;
var
  Animal: TAnimal;
  Dog: TDog;
  Num: Integer;
begin
  Animal := nil;
  Dog := nil;
  Num := 0;
  {@far}
end;

end.
