unit ValidSyntax;
interface
uses System.SysUtils, System.Generics.Collections;
type
  TMyInt = type Integer;
  TMyStr = type string;
  TShort = string[10];
  TByteSet = set of 0..255;
  TBoolArr = array[Boolean] of Integer;
  TCharArr = array[Char] of Byte;
  TPackedArr = packed array[1..4] of Byte;
  TIntFile = file of Integer;
  TObj = object
    X: Integer;
    procedure Init;
  end;
  TNestedVar = record
    case Boolean of
      True: (A: Integer; case Byte of 0: (B: Byte); 1: (C: Word));
      False: (D: Double);
  end;
  IGen<T> = interface
    function Get: T;
    property Value: T read Get;
  end;
  TGenImpl<T> = class(TInterfacedObject, IGen<T>)
  private
    FValue: T;
  public
    constructor Create(const AValue: T);
    function Get: T;
  end;
  TOuter<T> = class
  public type
    TInner<K> = class
      A: T;
      B: K;
    end;
  strict private const
    CLimit = 3;
  strict private type
    TLocal = Integer;
  strict private
    FLocal: TLocal;
  public
    function Limit: Integer;
  end;
  TGenRec<T> = record
    Value: T;
    class operator Implicit(const A: T): TGenRec<T>;
    class operator Implicit(const A: TGenRec<T>): T;
  end;
  TConstrained<T: IInterface; K: class, constructor; V: record> = class
    A: T; B: K; C: V;
  end;
  TDeep = TDictionary<string, TList<TPair<Integer, string>>>;
  TProps = class
  private
    FA: Integer;
    function GetItem(const Key: string; Index: Integer): Integer;
    function IsStored: Boolean;
  public
    property Items[const Key: string; Index: Integer]: Integer read GetItem; default;
  {@rtti}published // dcc: W1055
    property A: Integer read FA write FA stored IsStored nodefault;
    property B: Integer read FA write FA stored False default 5;
  end;
  TStatic = class
    [Weak] FWeak: IInterface;
    [Unsafe] FUnsafe: IInterface;
    class function Make: TStatic; static; inline;
    procedure Cdecl1; cdecl;
    procedure Std; stdcall;
    function Reg: Integer; register;
    procedure Safe; safecall;
    procedure Fin; virtual; final;
    procedure Take(const [Ref] A: Integer; [Ref] const B: Integer);
  end;
  TNotify = procedure(Sender: TObject) of object;
  TRefProc = reference to procedure;
procedure Fatal(const Msg: string); noreturn;
function Inl(A: Integer): Integer; inline;
function RunSyntax: Integer;
implementation
procedure TObj.Init; begin X := 1; end;
constructor TGenImpl<T>.Create(const AValue: T); begin inherited Create; FValue := AValue; end;
function TGenImpl<T>.Get: T; begin Result := FValue; end;
function TOuter<T>.Limit: Integer; begin Result := CLimit + FLocal; end;
class operator TGenRec<T>.Implicit(const A: T): TGenRec<T>; begin Result.Value := A; end;
class operator TGenRec<T>.Implicit(const A: TGenRec<T>): T; begin Result := A.Value; end;
function TProps.GetItem(const Key: string; Index: Integer): Integer; begin Result := Length(Key) + Index; end;
function TProps.IsStored: Boolean; begin Result := FA <> 0; end;
class function TStatic.Make: TStatic; begin Result := TStatic.Create; end;
procedure TStatic.Cdecl1; begin end;
procedure TStatic.Std; begin end;
function TStatic.Reg: Integer; begin Result := 1; end;
procedure TStatic.Safe; begin end;
procedure TStatic.Fin; begin end;
procedure TStatic.Take(const [Ref] A: Integer; [Ref] const B: Integer); begin end;
procedure Fatal(const Msg: string); begin raise Exception.Create(Msg); end;
function Inl(A: Integer): Integer; begin Result := A + 1; end;
function AsmFn(A: Integer): Integer; assembler;
asm
  ADD EAX, 1   // a comment with 'quote
  @@loop:
  MOV ECX, [EAX].Integer
  JMP @@done
@@done:
end;
function Mixed(A: Integer): Integer;
begin
  Result := A;
  asm
    NOP
  end;
end;
function RunSyntax: Integer;
const
  CRLF = #13#10;
  Ctrl = ^M;
  Hex = $FF;
  Bin = %1010;
  Sep = 1_000_000;
  Flt = 1.5e-3;
  Multi = '''
    line one
    line two
    ''';
var
  O: TObj;
  NV: TNestedVar;
  G: IGen<string>;
  Inner: TOuter<Integer>.TInner<string>;
  GR: TGenRec<Integer>;
  N: Integer;
  &begin: Integer;
  SI: System.Integer;
  Ev: TNotify;
  M: TMethod;
  P: TProps;
  St: TStatic;
  Deep: TDeep;
  F: TFunc<Integer, Integer>;
  MI: TMyInt;
  BS: TByteSet;
  S: string;
begin
  O.Init;
  NV.A := 1; NV.B := 2;
  G := TGenImpl<string>.Create('v');
  Inner := TOuter<Integer>.TInner<string>.Create;
  Inner.A := 1; Inner.B := 'b';
  GR := 5;
  N := GR;
  &begin := N + Hex + Bin + Sep + Length(CRLF) + Ord(Ctrl) + Trunc(Flt) + Length(Multi);
  SI := &begin;
  Ev := nil;
  M := TMethod(Ev);
  P := TProps.Create;
  St := TStatic.Make;
  Deep := TDeep.Create;
  F := nil;
  F := function(X: Integer): Integer begin if X <= 1 then Result := 1 else Result := X * F(X - 1); end;
  MI := 5;
  BS := [1, 3..5, 200];
  S := NameOf(RunSyntax);
  try
    with O, NV do
      Inc(X, A);
    if N > 0 then
      Inc(N)
    else if N < 0 then
      Dec(N)
    else
      N := 0;
    case N of
      1: {@n1}N := 2; // dcc: H2077
    else
      {@n2}N := 3; // dcc: H2077
      Inc({@n3}N); // dcc: H2077
    end;
    Result := SI + P['key', 1] + P.Items['k', 2];
    Inc(Result, St.Reg + Deep.Count);
    Inc(Result, F(3) + MI);
    Inc(Result, Ord(5 in BS) + Length(S));
    Inc(Result, Length(G.Value) + Length(Inner.B));
    Inc(Result, O.X + Ord(M.Code = nil));
    Inc(Result, Inl(1) + AsmFn(1) + Mixed(1) + SizeOf(TShort));
    if Result < -1000 then
      Fatal('never');
  finally
    Inner.Free; P.Free; St.Free; Deep.Free;
  end;
end;
end.
