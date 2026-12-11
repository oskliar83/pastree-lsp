unit {@d_unit_nava}NavA;
// One of two units declaring the same names: NavB comes later in the
// `uses` of NavShadow, so a bare name there is NavB's.
interface

const
  {@d_a_same}Same = 10;

function {@d_a_shared}Shared: Integer;
function {@d_a_onlya}OnlyA: Integer;

implementation

function Shared: Integer;
begin
  Result := 100;
end;

function OnlyA: Integer;
begin
  Result := 101;
end;

end.
