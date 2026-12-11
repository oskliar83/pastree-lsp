unit MissUnit;

interface

uses
  {@gone}NoSuchUnitAnywhere; // dcc: F2613 Unit 'NoSuchUnitAnywhere' not found.

function Compute(A: Integer): Integer;

implementation

function Compute(A: Integer): Integer;
var
  {@unused}NeverUsed: Integer;
  S: string;
begin
  // the missing unit may declare this name: not an error by default
  Result := A + {@maybe}DeclaredByTheMissingUnit;
  S := 'text';
  if S = '' then
    Result := 0;
{@s}
end;

end.
