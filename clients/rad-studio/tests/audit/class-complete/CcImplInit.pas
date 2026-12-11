unit CcImplInit;

// Class completion into an implementation section that holds no body yet:
// the new block goes before initialization, not at the end of the file.

interface

type
  TShapeless = class
  public
    Value: Integer;
    {@m}
  end;

procedure Touch(A: TShapeless);

{@cutimpl}implementation

uses
  CcFree;

procedure Touch(A: TShapeless);
begin
  A.Value := 0;
end;

initialization
  FreeDelta;

finalization
  FreeDelta;

end.
