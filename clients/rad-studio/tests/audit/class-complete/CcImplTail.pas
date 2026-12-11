unit CcImplTail;

// Class completion into an implementation section that holds no body yet:
// comments stand between the last body and the final end, and text follows it; the file has no line end at its end.

interface

type
  TShapeless = class
  public
    Value: Integer;
    {@m}
  end;

procedure Touch(A: TShapeless);

{@cutimpl}implementation

procedure Touch(A: TShapeless);
begin
  A.Value := 0;
end;

// a closing remark before the end of the unit

{ and a second one }
end.
this text after the final end is not Pascal, and dcc never reads it