unit CmHelp2;

// A second helper for the same types, in another unit. Where both units
// are used, the helper of the unit named LAST in the uses clause applies.

interface

uses
  CmHelp;

type
  TAnimalGroomer = class helper for TAnimal
  public
    procedure Groom;
  end;

  TIntHelper2 = record helper for Integer
  public
    function Thrice: Integer;
  end;

implementation

procedure TAnimalGroomer.Groom;
begin
end;

function TIntHelper2.Thrice: Integer;
begin
  Result := Self * 3;
end;

end.
