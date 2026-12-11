unit NavB;
// The later of the two units declaring Shared and Same.
interface

const
  {@d_b_same}Same = 20;

function {@d_b_shared}Shared: Integer;

implementation

function Shared: Integer;
begin
  Result := 200;
end;

end.
