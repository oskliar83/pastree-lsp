unit CcImplBegin;

// Class completion into an implementation section that holds no body yet:
// the unit ends in begin ... end. and the new block goes before that begin.

interface

type
  TShapeless = class
  public
    Value: Integer;
    {@m}
  end;

procedure Touch(A: TShapeless);

{@cutimpl}implementation

var
  Counter: Integer;

procedure Touch(A: TShapeless);
begin
  A.Value := Counter;
end;

begin
  Counter := 1;
end.
