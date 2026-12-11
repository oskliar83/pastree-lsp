unit CcExpr;

// Expression positions: one value of every kind of type in scope, so that a
// case can ask what a position expects. The markers are empty statements.

interface

uses
  CcBase;

type
  TExprEnum = (eeRed, eeGreen, eeBlue);
  TExprOther = (eoCat, eoDog);
  TExprSet = set of TExprEnum;
  TExprProc = procedure(A: Integer);
  TExprEvent = procedure(A: Integer) of object;
  PExprInt = ^Integer;
  TExprArr = array[TExprEnum] of Integer;

  IExprIntf = interface
    ['{6E0B1C0A-5A0B-4C56-9B1E-0C1D2E3F4A51}']
    procedure IntfProc;
  end;

  IExprChildIntf = interface(IExprIntf)
    ['{6E0B1C0A-5A0B-4C56-9B1E-0C1D2E3F4A52}']
  end;

  // No SysUtils here: the exception root is this unit's own class.
  Exception = class
  public
    constructor Create(const AMsg: string);
  end;

  EExprError = class(Exception);
  EExprDeep = class(EExprError);

  TExprAnimal = class(TBase)
  public
    constructor Create(AValue: Integer);
    procedure Sound(AVolume: Integer); virtual;
    procedure Sleep; virtual;
    function Legs: Integer; virtual;
  end;

  TExprDog = class(TExprAnimal)
  end;

  TExprCat = class(TExprAnimal)
  end;

  TExprClassRef = class of TExprAnimal;

  TExprOwner = class(TExprAnimal)
  private
    FEnumField: TExprEnum;
    FIntField: Integer;
  public
    constructor Create(AValue: Integer);
    constructor CreateNamed(const AName: string);
    procedure Sound(AVolume: Integer); override;
    procedure Work(AEnum: TExprEnum; ACount: Integer);
    function Calc: TExprEnum;
    procedure OnEvent(A: Integer);
    procedure OtherEvent(const S: string);
  end;

const
  CExprInt = 5;
  CExprStr = 'text';
  CExprEnum = eeGreen;
  CExprTyped: Integer = 3;

var
  GExprEnum: TExprEnum;

function EnumFunc: TExprEnum;
function BoolFunc: Boolean;
function IntFunc: Integer;
function StrFunc: string;
procedure ProcNoValue;
procedure IntProc(A: Integer);
procedure StrProc(const S: string);
procedure TakeEnum(AEnum: TExprEnum);
procedure TakeTwo(ACount: Integer; AEnum: TExprEnum);
procedure Over(A: Integer; B: TExprEnum); overload;
procedure Over(const A: string; B: Boolean); overload;
procedure TakeVar(var AVar: Integer);
procedure WithDefault(A: Integer = CExprInt);
procedure OldProc; deprecated 'use IntProc';

implementation

function EnumFunc: TExprEnum;
begin
  Result := eeRed;
end;

function BoolFunc: Boolean;
begin
  Result := True;
end;

function IntFunc: Integer;
begin
  Result := 0;
end;

function StrFunc: string;
begin
  Result := '';
end;

procedure ProcNoValue;
begin
end;

procedure IntProc(A: Integer);
begin
end;

procedure StrProc(const S: string);
begin
end;

procedure TakeEnum(AEnum: TExprEnum);
begin
end;

procedure TakeTwo(ACount: Integer; AEnum: TExprEnum);
begin
end;

procedure Over(A: Integer; B: TExprEnum);
begin
end;

procedure Over(const A: string; B: Boolean);
begin
end;

procedure TakeVar(var AVar: Integer);
begin
end;

procedure WithDefault(A: Integer);
begin
end;

procedure OldProc;
begin
end;

constructor Exception.Create(const AMsg: string);
begin
end;

constructor TExprAnimal.Create(AValue: Integer);
begin
  inherited Create(AValue);
end;

procedure TExprAnimal.Sound(AVolume: Integer);
begin
end;

procedure TExprAnimal.Sleep;
begin
end;

function TExprAnimal.Legs: Integer;
begin
  Result := 4;
end;

constructor TExprOwner.Create(AValue: Integer);
begin
  {@ctor};
  inherited Create(AValue);
end;

constructor TExprOwner.CreateNamed(const AName: string);
begin
  inherited Create(0);
end;

procedure TExprOwner.Sound(AVolume: Integer);
begin
  {@sound};
  inherited;
end;

procedure TExprOwner.Work(AEnum: TExprEnum; ACount: Integer);
var
  LEnum: TExprEnum;
  LOther: TExprOther;
  LBool: Boolean;
  LInt: Integer;
  LStr: string;
  LSet: TExprSet;
  LProc: TExprProc;
  LEvent: TExprEvent;
  LRef: TExprClassRef;
  LPtr: PExprInt;
  LAnimal: TExprAnimal;
  LDog: TExprDog;
  LIntf: IExprIntf;
  LArr: TExprArr;
  LBase: TBase;
  LErr: EExprError;
begin
  {@work};
  LEnum := AEnum; LOther := eoCat; LBool := True; LInt := ACount; LStr := '';
  LSet := []; LProc := nil; LEvent := nil; LRef := nil; LPtr := nil;
  LAnimal := nil; LDog := nil; LIntf := nil; LBase := nil; LErr := nil;
  LArr[eeRed] := 0;
  if LBool and (LEnum = eeRed) and (LOther = eoCat) and (LInt = 0) and
    (LStr = '') and (LSet = []) and Assigned(LProc) and Assigned(LEvent) and
    (LRef = nil) and (LPtr = nil) and (LAnimal = nil) and (LDog = nil) and
    (LIntf = nil) and (LArr[eeRed] = 0) and (LBase = nil) and (LErr = nil) then
    FIntField := 1;
end;

function TExprOwner.Calc: TExprEnum;
begin
  {@calc};
  Result := FEnumField;
end;

procedure TExprOwner.OnEvent(A: Integer);
begin
end;

procedure TExprOwner.OtherEvent(const S: string);
begin
end;

end.
