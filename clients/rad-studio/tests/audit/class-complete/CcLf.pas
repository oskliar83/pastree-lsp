unit CcLf;

// An LF-only unit - on purpose, see .gitattributes beside it: the text class
// completion generates must end its lines the way the document does.

interface

type
  TLf = class
  private
    FOne: Integer;
  public
    {@lf}procedure Alpha;
  end;

implementation

{ TLf }

procedure TLf.Alpha;
begin
  FOne := 0;
end;

end.
