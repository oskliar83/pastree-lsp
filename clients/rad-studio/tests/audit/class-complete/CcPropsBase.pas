unit CcPropsBase;

// The ancestor of CcProps.TForeignChild: what a descendant in another unit
// can and cannot point a property at.

interface

type
  TBasePerson = class
  private
    FSecret: Integer;
  protected
    FShared: Integer;
  public
    function GetBaseName: string;
    property Secret: Integer read FSecret;
  end;

implementation

{ TBasePerson }

function TBasePerson.GetBaseName: string;
begin
  Result := '';
end;

end.
