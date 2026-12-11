unit CmHelpUse2;

// The same two units the other way round: CmHelp is named last.

interface

procedure HelpFar2;

implementation

uses
  CmHelp2, CmHelp;

procedure HelpFar2;
var
  Animal: TAnimal;
  Dog: TDog;
  Num: Integer;
begin
  Animal := nil;
  Dog := nil;
  Num := 0;
  {@far2}
end;

end.
