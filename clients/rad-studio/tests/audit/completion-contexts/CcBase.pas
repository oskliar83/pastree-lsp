unit CcBase;

// The ancestor unit: what a descendant in ANOTHER unit may and may not name.

interface

type
  TBaseKind = (bkOne, bkTwo);

  TBase = class
  private
    FBasePriv: Integer;
    procedure BasePrivProc;
  strict private
    FBaseStrict: Integer;
  protected
    FBaseProt: Integer;
    procedure BaseProtProc; virtual;
  strict protected
    FBaseStrictProt: Integer;
  public
    BasePubField: Integer;
    constructor Create(AValue: Integer);
    constructor CreateOther;
    procedure BasePubProc; virtual;
    function BaseFunc(A: Integer): Integer; virtual;
    procedure Run(AParam: Integer); virtual;
    class procedure BaseClassProc;
    property BaseProp: Integer read FBasePriv write FBasePriv;
  end;

  EBaseError = class
  end;

const
  CBaseConst = 10;
  Shared = 1;

var
  GBaseVar: Integer;

procedure BaseRoutine;
function BaseFunction(A: Integer): string;

implementation

const
  CBaseImplConst = 5;

var
  GBaseImplVar: Integer;

procedure BaseImplRoutine;
begin
  GBaseImplVar := CBaseImplConst;
end;

procedure BaseRoutine;
begin
  BaseImplRoutine;
end;

function BaseFunction(A: Integer): string;
begin
  Result := '';
end;

constructor TBase.Create(AValue: Integer);
begin
  FBasePriv := AValue;
  FBaseStrict := AValue;
  FBaseProt := AValue;
  FBaseStrictProt := AValue;
end;

constructor TBase.CreateOther;
begin
end;

procedure TBase.BasePrivProc;
begin
end;

procedure TBase.BaseProtProc;
begin
  BasePrivProc;
end;

procedure TBase.BasePubProc;
begin
end;

function TBase.BaseFunc(A: Integer): Integer;
begin
  Result := A;
end;

procedure TBase.Run(AParam: Integer);
begin
end;

class procedure TBase.BaseClassProc;
begin
end;

end.
