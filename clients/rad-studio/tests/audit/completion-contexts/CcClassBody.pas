unit CcClassBody;

// Inside a class declaration: property accessors, method names, directives.

interface

type
  ICbIntf = interface
    procedure IntfM;
  end;

  ICbOther = interface
    procedure OtherM;
  end;

  TCbBase = class
  private
    FBaseInt: Integer;
    procedure PrivVirt; virtual;
  protected
    FProtInt: Integer;
    function GetProt: Integer;
    procedure VirtA; virtual;
    procedure VirtB(X: Integer); virtual; abstract;
    function VirtF: string; virtual;
    procedure DynD; dynamic;
    procedure NonVirt;
  public
    constructor Create; virtual;
  end;

  TCb = class(TCbBase)
  private
    FInt: Integer;
    FStr: string;
    FBool: Boolean;
    FIntf: ICbIntf;
    class var FClassInt: Integer;
    function GetInt: Integer;
    procedure SetInt(Value: Integer);
    function GetStr: string;
    function GetItem(Index: Integer): Integer;
    procedure SetItem(Index: Integer; Value: Integer);
    function GetStrItem(const Key: string): Integer;
    function IsStored: Boolean;
    class function GetClassInt: Integer; static;
    class procedure SetClassInt(Value: Integer); static;
    procedure IntfM;
    procedure Plain;
  protected
    procedure VirtB(X: Integer); override;
  public
    property IntProp: Integer read FInt write FInt;
    {@prop}
  end;
  {@typesec}

const
  CCbInt = 7;
  CCbStr = 'seven';

var
  GCbVar: Integer;

implementation

{@unitlevel}

constructor TCbBase.Create;
begin
  FBaseInt := 0;
  FProtInt := 0;
end;

procedure TCbBase.PrivVirt;
begin
end;

function TCbBase.GetProt: Integer;
begin
  Result := FProtInt + FBaseInt;
end;

procedure TCbBase.VirtA;
begin
  PrivVirt;
end;

function TCbBase.VirtF: string;
begin
  Result := '';
end;

procedure TCbBase.DynD;
begin
end;

procedure TCbBase.NonVirt;
begin
end;

function TCb.GetInt: Integer;
begin
  Result := FInt;
end;

procedure TCb.SetInt(Value: Integer);
begin
  FInt := Value;
end;

function TCb.GetStr: string;
begin
  Result := FStr;
end;

function TCb.GetItem(Index: Integer): Integer;
begin
  Result := Index;
end;

procedure TCb.SetItem(Index: Integer; Value: Integer);
begin
end;

function TCb.GetStrItem(const Key: string): Integer;
begin
  Result := 0;
end;

function TCb.IsStored: Boolean;
begin
  Result := FBool;
end;

class function TCb.GetClassInt: Integer;
begin
  Result := FClassInt;
end;

class procedure TCb.SetClassInt(Value: Integer);
begin
  FClassInt := Value;
end;

procedure TCb.IntfM;
begin
  FIntf := nil;
end;

procedure TCb.Plain;
begin
  {@plain};
end;

procedure TCb.VirtB(X: Integer);
begin
end;

end.
