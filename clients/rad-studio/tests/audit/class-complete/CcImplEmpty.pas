unit CcImplEmpty;

// Class completion into an implementation section that holds no body yet:
// the new block goes after the last body, before the final end.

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

end.
