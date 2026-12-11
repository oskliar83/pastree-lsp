unit StructBase;

// Audit fixture (structure): what the other units of the project name.

interface

type
  TBase = class(TInterfacedObject){@TBase}
  public
    constructor Create;
    procedure Ping; virtual;
  end;

  // A METHOD spelled like a type of StructTok (TWidget): where StructTok
  // calls it, the name is a method, not a type.
  TNamesake = class
  public
    function TWidget: Integer;{@NamesakeMethod}
  end;

  EBaseError = class(TObject)
  end;

implementation

constructor TBase.Create;
begin
  inherited Create;
end;

procedure TBase.Ping;
begin
end;

function TNamesake.TWidget: Integer;
begin
  Result := 1;
end;

end.
