unit CcImplUses;

// Class completion into an implementation section that holds only a uses
// clause and a constant: the first body goes after them.

interface

type
  TShapeless = class
  public
    Value: Integer;
    {@m}
  end;

implementation

uses
  CcFree;

const
  cLimit = 3;

end.
