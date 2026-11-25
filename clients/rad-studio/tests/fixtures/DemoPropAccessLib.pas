unit DemoPropAccessLib;

{ Fixture for LspClientSmoke 5b-quater: a property's access mark in the
  completion row's data.head - 'property (r)' read-only, 'property (w)'
  write-only, nothing for read-write - completed in DemoPropAccessUse.

  TPaDerived's typeless redeclarations take their accessors up the chain:
  RoHidden republishes a read-only one, RwAdded adds a `write` to it. }

interface

type
  TPaBase = class
  private
    FValue: Integer;
  protected
    procedure SetValue(AValue: Integer);
    property RoHidden: Integer read FValue;
    property RwAdded: Integer read FValue;
  public
    property RwBoth: Integer read FValue write FValue;
    property RoGetter: Integer read FValue;
    property WoSink: Integer write SetValue;
  end;

  TPaDerived = class(TPaBase)
  public
    property RoHidden;
    property RwAdded write SetValue;
  end;

implementation

procedure TPaBase.SetValue(AValue: Integer);
begin
  FValue := AValue;
end;

end.
