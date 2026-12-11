unit CmKinds;

// Instance against type, class references, inheritance and hiding,
// interfaces, records and pointers to them.

interface

type
  TShape = class;
  TShapeClass = class of TShape;

  TShape = class
  private
    FName: string;
    class var FCount: Integer;
    function GetItem(Index: Integer): TShape;
  public
    const
      MaxSides = 8;
    type
      TKind = (skRound, skSquare);
    class var Registry: Integer;
    constructor Create; virtual;
    constructor CreateNamed(const AName: string);
    destructor Destroy; override;
    class function Make: TShape;
    class procedure Reset; static;
    class property Count: Integer read FCount;
    procedure Draw; virtual; abstract;
    procedure Move(DX, DY: Integer); overload; virtual;
    procedure Move(Delta: Integer); overload;
    function Area: Double; virtual;
    function Hidden: Integer;
    function Next: TShape;
    property Name: string read FName write FName;
    property Items[Index: Integer]: TShape read GetItem; default;
  end;

  TCircle = class(TShape)
  public
    Radius: Double;
    procedure Draw; override;
    function Area: Double; override;
    // Hides TShape.Hidden: one item, this one.
    function Hidden: string;
    // A third overload at this level.
    procedure Move(const Where: string); reintroduce; overload;
    class procedure Reset; static;
    procedure InstanceWork;
    class procedure ClassWork;
    class procedure StaticWork; static;
  end;

  TOldShape = class(TShape)
  public
    procedure Draw; override;
    procedure Legacy; deprecated 'use Draw';
  end;

  INamed = interface
    ['{6E2C1B1C-5A0B-4D3A-9A51-0C1D3E6A7B01}']
    function GetNamed: string;
    procedure SetNamed(const Value: string);
    property Named: string read GetNamed write SetNamed;
  end;

  ICounted = interface(INamed)
    ['{6E2C1B1C-5A0B-4D3A-9A51-0C1D3E6A7B02}']
    function CountUp: Integer;
  end;

  TCounted = class(TInterfacedObject, INamed, ICounted)
  private
    FNamed: string;
  public
    function GetNamed: string;
    procedure SetNamed(const Value: string);
    function CountUp: Integer;
    procedure OnlyOnClass;
  end;

  // The interface is delegated: its members are not the class's.
  TDelegating = class(TInterfacedObject, ICounted, INamed)
  private
    FInner: ICounted;
  public
    procedure OwnWork;
    property Inner: ICounted read FInner implements ICounted, INamed;
  end;

  PPoint3 = ^TPoint3;
  TPoint3 = record
  public
    const
      Origin = 0;
    class var Shared: Integer;
  public
    X, Y: Integer;
    Tag: record
      Code: Integer;
      Text: string;
    end;
    function Len: Integer;
    class function Zero: TPoint3; static;
    class operator Add(const A, B: TPoint3): TPoint3;
    class operator Implicit(A: Integer): TPoint3;
    property Depth: Integer read Y write Y;
  end;

  TVariantRec = record
    Common: Integer;
    case Kind: Byte of
      0: (AsInt: Integer);
      1: (AsChar: Char; Pad: Byte);
  end;
  PVariantRec = ^TVariantRec;

procedure UseKinds;

implementation

constructor TShape.Create;
begin
end;

constructor TShape.CreateNamed(const AName: string);
begin
  FName := AName;
end;

destructor TShape.Destroy;
begin
  inherited;
end;

function TShape.GetItem(Index: Integer): TShape;
begin
  Result := Self;
end;

class function TShape.Make: TShape;
begin
  Result := nil;
  {@classmethod}
end;

class procedure TShape.Reset;
begin
  {@staticmethod}
end;

procedure TShape.Move(DX, DY: Integer);
begin
end;

procedure TShape.Move(Delta: Integer);
begin
end;

function TShape.Area: Double;
begin
  Result := 0;
end;

function TShape.Hidden: Integer;
begin
  Result := 0;
end;

function TShape.Next: TShape;
begin
  Result := Self;
end;

procedure TCircle.Draw;
begin
end;

function TCircle.Area: Double;
begin
  Result := Radius;
end;

function TCircle.Hidden: string;
begin
  Result := '';
end;

procedure TCircle.Move(const Where: string);
begin
end;

class procedure TCircle.Reset;
begin
end;

procedure TCircle.InstanceWork;
begin
  {@instmethod}
end;

class procedure TCircle.ClassWork;
begin
  {@circleclass}
end;

class procedure TCircle.StaticWork;
begin
  {@circlestatic}
end;

procedure TOldShape.Draw;
begin
end;

procedure TOldShape.Legacy;
begin
end;

function TCounted.GetNamed: string;
begin
  Result := FNamed;
end;

procedure TCounted.SetNamed(const Value: string);
begin
  FNamed := Value;
end;

function TCounted.CountUp: Integer;
begin
  Result := 1;
end;

procedure TCounted.OnlyOnClass;
begin
end;

procedure TDelegating.OwnWork;
begin
end;

function TPoint3.Len: Integer;
begin
  Result := X + Y;
end;

class function TPoint3.Zero: TPoint3;
begin
  Result.X := 0;
  Result.Y := 0;
end;

class operator TPoint3.Add(const A, B: TPoint3): TPoint3;
begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
end;

class operator TPoint3.Implicit(A: Integer): TPoint3;
begin
  Result.X := A;
  Result.Y := A;
end;

procedure UseKinds;
var
  Shape: TShape;
  Circle: TCircle;
  Old: TOldShape;
  Cls: TShapeClass;
  Named: INamed;
  Counted: ICounted;
  Plain: IInterface;
  Obj: TCounted;
  Deleg: TDelegating;
  Pt: TPoint3;
  PPt: PPoint3;
  VarRec: TVariantRec;
  PVar: PVariantRec;
  Raw: Pointer;
begin
  Shape := nil;
  Circle := nil;
  Old := nil;
  Cls := TShape;
  Named := nil;
  Counted := nil;
  Plain := nil;
  Obj := nil;
  Deleg := nil;
  PPt := @Pt;
  PVar := @VarRec;
  Raw := nil;
  {@use}
end;

end.
