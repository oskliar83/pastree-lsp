unit StructUnit;

// Audit fixture (structure): one declaration of every kind, for
// pastree/outline, textDocument/documentSymbol and pastree/outlineTarget.
// Markers are trailing brace comments; they pin lines for the scenario.

interface{@Intf}

uses{@Uses}
  StructBase, StructCond;{@UsesItems}

const
  CPlain = 1;{@CPlain}
  CTyped: Integer = 2;{@CTyped}

resourcestring
  SHello = 'hello';{@SHello}

var
  GCount: Integer;{@GCount}
  GA, GB: Byte;{@GAB}

threadvar
  TlsSlot: Integer;{@TlsSlot}

type
  TColor = (clRed, clGreen, clBlue);{@TColor}
  TColors = set of TColor;{@TColors}
  TIntArray = array of Integer;{@TIntArray}
  TFixed = array[0..3] of Byte;{@TFixed}
  PInt = ^Integer;{@PInt}
  TProc = procedure(A: Integer);{@TProc}
  TMethodEvt = procedure(Sender: TObject) of object;{@TMethodEvt}
  TRefFn = reference to function(X: Integer): Integer;{@TRefFn}
  TAlias = Integer;{@TAlias}
  TStrong = type Integer;{@TStrong}
  TSub = 1..10;{@TSub}

  TNode = class;{@TNodeFwd}
  TNodeClass = class of TNode;{@TNodeClass}

  TMsgRec = record{@TMsgRec}
    Msg: Cardinal;
    case Boolean of
      False: (AsInt: Integer);{@AsInt}
      True: (AsByte: Byte);
  end;{@TMsgRecEnd}

  IShape = interface{@IShape}
    ['{6F1C2B8E-0A4D-4C52-9A0B-5B1E2D3C4F50}']
    function Area: Double;{@IShapeArea}
    property Val: Double read Area;{@IShapeVal}
  end;{@IShapeEnd}

  TVec = record{@TVec}
    X, Y: Integer;{@TVecXY}
    class operator Add(const A, B: TVec): TVec;{@TVecAdd}
    class operator Implicit(A: Integer): TVec;{@TVecImplicit}
    procedure Reset;{@TVecReset}
  end;{@TVecEnd}

  TNode = class(TBase){@TNode}
  strict private
    FValue: Integer;{@FValue}
    class var FCount: Integer;{@FCount}
  private
    FName: string;
    function GetItem(Index: Integer): Integer;
    procedure SetItem(Index: Integer; Value: Integer);
  strict protected
    procedure Hidden; virtual; abstract;{@Hidden}
  protected
    procedure WMUser(var Msg: TMsgRec); message 1024;{@WMUser}
  public
    const MaxItems = 8;{@MaxItems}
    type
      TInner = class{@TInner}
      public
        type
          TDeep = record{@TDeep}
            Z: Integer;{@TDeepZ}
            procedure Poke;{@TDeepPoke}
          end;{@TDeepEnd}
        procedure Run;{@TInnerRun}
      end;{@TInnerEnd}
    constructor Create; overload;{@Create0}
    constructor Create(AValue: Integer); overload;{@Create1}
    destructor Destroy; override;{@Destroy}
    class constructor ClassCreate;{@ClassCreate}
    class destructor ClassDestroy;{@ClassDestroy}
    class function Make: TNode; static;{@Make}
    class procedure Reg; virtual;{@Reg}
    procedure Over(A: Integer); overload;{@OverInt}
    procedure Over(const S: string); overload;{@OverStr}
    property Value: Integer read FValue write FValue;{@PropValue}
    property Items[Index: Integer]: Integer read GetItem write SetItem; default;{@PropItems}
    class property Count: Integer read FCount;{@PropCount}
  published
    property Name: string read FName write FName;{@PropName}
  end;{@TNodeEnd}

  TDefaultVis = class{@TDefaultVis}
    FFirst: Integer;{@FFirst}
    procedure First;{@First}
  end;{@TDefaultVisEnd}

  TBox<T> = class{@TBox}
  private
    FItem: T;{@FItem}
  public
    type
      TEnum = class{@TEnum}
        function Current: T;{@Current}
      end;
    function Get: T;{@BoxGet}
    procedure Put(const A: T);{@BoxPut}
    function Map<U>(const A: U): U;{@BoxMap}
  end;{@TBoxEnd}

  TPair<K; V: class> = record{@TPair}
    Key: K;
    Val: V;
  end;

  TNodeHelper = class helper for TNode{@TNodeHelper}
    procedure Extra;{@Extra}
  end;

  TIntHelper = record helper for Integer{@TIntHelper}
    function Twice: Integer;{@Twice}
  end;

procedure Free1;{@Free1}
function Sum(A, B: Integer): Integer; overload;{@SumInt}
function Sum(A, B: Double): Double; overload;{@SumDbl}

{$IFDEF STRUCT_NEVER}
procedure DeadRoutine;{@DeadRoutine}
{$ENDIF}

implementation{@Impl}

const
  CImplOnly = 'impl';{@CImplOnly}

var
  GImplVar: Integer;{@GImplVar}

type
  TImplClass = class{@TImplClass}
    procedure Work;{@WorkDecl}
  end;{@TImplClassEnd}

procedure FwdRoutine(A: Integer); forward;{@FwdDecl}

{$I StructInc.inc}{@IncDirective}

// A comment above Free1.{@Free1Comment}
procedure Free1;{@Free1Impl}
label
  Done;{@LabelDone}
const
  CLocal = 3;{@CLocal}
type
  TLocalRec = record{@TLocalRec}
    L: Integer;
  end;
var
  LVar: Integer;{@LVar}
  LRec: TLocalRec;

  procedure Nested1;{@Nested1}
  var
    N1: Integer;

    procedure Nested2;{@Nested2}
    begin
      N1 := CLocal;
    end;{@Nested2End}

  begin
    Nested2;
  end;{@Nested1End}

begin
  LVar := 0;
  LRec.L := LVar;
  Nested1;
  if LRec.L > 0 then
    goto Done;
  FwdRoutine(IncRoutine(LVar));
Done:
end;{@Free1End}
{@Free1Gap}
function Sum(A, B: Integer): Integer;{@SumIntImpl}
begin
  Result := A + B;
end;{@SumIntEnd}

function Sum(A, B: Double): Double;{@SumDblImpl}
begin
  Result := A + B;
end;{@SumDblEnd}

procedure FwdRoutine(A: Integer);{@FwdImpl}
var
  LFn: TRefFn;
begin
  LFn := function(X: Integer): Integer{@Anon}
    begin
      Result := X + A;
    end;
  GImplVar := LFn(1);
end;{@FwdEnd}

{$IFDEF STRUCT_NEVER}
procedure DeadRoutine;{@DeadImpl}
begin
end;
{$ENDIF}

{ TVec }

class operator TVec.Add(const A, B: TVec): TVec;{@TVecAddImpl}
begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
end;{@TVecAddEnd}

class operator TVec.Implicit(A: Integer): TVec;{@TVecImplicitImpl}
begin
  Result.X := A;
  Result.Y := A;
end;

procedure TVec.Reset;{@TVecResetImpl}
begin
  X := 0;
  Y := 0;
end;

{ TNode }

class constructor TNode.ClassCreate;{@ClassCreateImpl}
begin
  FCount := 0;
end;

class destructor TNode.ClassDestroy;{@ClassDestroyImpl}
begin
end;

constructor TNode.Create;{@Create0Impl}
begin
  inherited Create;
end;

constructor TNode.Create(AValue: Integer);{@Create1Impl}
begin
  inherited Create;
  FValue := AValue;
end;{@Create1End}

destructor TNode.Destroy;{@DestroyImpl}
begin
  inherited;
end;

function TNode.GetItem(Index: Integer): Integer;
begin
  Result := Index;
end;

procedure TNode.SetItem(Index: Integer; Value: Integer);
begin
end;

class function TNode.Make: TNode;{@MakeImpl}
begin
  Result := nil;
end;

class procedure TNode.Reg;{@RegImpl}
begin
end;

procedure TNode.Over(A: Integer);{@OverIntImpl}
begin
end;

procedure TNode.Over(const S: string);{@OverStrImpl}
begin
end;

procedure TNode.WMUser(var Msg: TMsgRec);{@WMUserImpl}
begin
end;

{ TNode.TInner }

procedure TNode.TInner.Run;{@TInnerRunImpl}
begin
end;{@TInnerRunEnd}

procedure TNode.TInner.TDeep.Poke;{@TDeepPokeImpl}
begin
  Z := 1;
end;{@TDeepPokeEnd}

{ TDefaultVis }

procedure TDefaultVis.First;{@FirstImpl}
begin
end;

{ TBox<T> }

function TBox<T>.Get: T;{@BoxGetImpl}
begin
  Result := FItem;
end;{@BoxGetEnd}

procedure TBox<T>.Put(const A: T);{@BoxPutImpl}
begin
  FItem := A;
end;

function TBox<T>.Map<U>(const A: U): U;{@BoxMapImpl}
begin
  Result := A;
end;

function TBox<T>.TEnum.Current: T;{@CurrentImpl}
begin
  Result := Default(T);
end;{@CurrentEnd}

{ helpers }

procedure TNodeHelper.Extra;{@ExtraImpl}
begin
end;

function TIntHelper.Twice: Integer;{@TwiceImpl}
begin
  Result := Self * 2;
end;

{ TImplClass }

procedure TImplClass.Work;{@WorkImpl}
begin
end;{@WorkEnd}

initialization{@Init}
  GCount := CPlain;

finalization{@Final}
  GCount := 0;

{@UnitEnd}end.
