unit StructBlock;

// Audit fixture (structure): block completion (textDocument/onTypeFormatting
// with the newline as the trigger). The cases type an opener and Enter at a
// marker; the file itself is balanced.

interface

type
  {@typeSlot}TBlockRec = record
    A: Integer;
  end;

  TBlockClass = class
  public
    procedure Run;{@member}
  end;

procedure BlockHost(A: Integer);

implementation

procedure TBlockClass.Run;
begin{@emptyBody}
end;

procedure BlockHost(A: Integer);
var
  L: Integer;
begin{@bodyBegin}
  L := A;{@stmt}
  if L > 0 then
  begin
    L := 1;{@inner}
  end;
  repeat
    Dec(L);
  until L < 0;{@afterRepeat}
end;{@afterBody}

end.
