unit CcFree;

// Class completion for free routines: declared in the interface section,
// forward-declared in the implementation section, external, and the reverse
// direction - a body whose declaration goes back into the interface section.

interface

type
  TFreeKind = (fkOne, fkTwo);

procedure FreeDelta;
{@decl}
function FreeMiddle(A: Integer): Integer;
procedure FreeTango(const S: string);

implementation

{@top}
procedure LocalHelper(A: Integer);
begin
end;

procedure FreeDelta;
begin
  LocalHelper(1);
end;

function FreeMiddle(A: Integer): Integer;
begin
  Result := A;
end;

{@impl}
procedure FreeTango(const S: string);

  procedure NestedInTango;
  begin
    {@nested}
  end;

begin
  NestedInTango;
end;

{@tail}
end.
