unit ValidMisc;
interface
uses System.SysUtils, System.Classes, System.Types;
type
  TState = (stIdle, stBusy, stDone);
  TStates = set of TState;
  TFlagsHelper = record helper for TStates
    function Has(S: TState): Boolean;
  end;
  TStrHelper = class helper for TStrings
    function FirstOr(const Def: string): string;
  end;
  TEnumerable = class
  public type
    TEnum = record
    private
      FI: Integer;
    public
      function MoveNext: Boolean;
      function GetCurrent: Integer;
      property Current: Integer read GetCurrent;
    end;
  public
    function GetEnumerator: TEnum;
  end;
  TMsgRec = packed record
    Msg: Cardinal;
    case Integer of
      0: (WParam: NativeUInt; LParam: NativeInt; Result: NativeInt);
      1: (WParamLo, WParamHi: Word);
  end;
  TDisp = class
  public
    procedure ByName(var M); message 1024;
    class var Count: Integer;
    class property Total: Integer read Count write Count;
    class procedure Bump; static;
  end;
  TIntfProp = interface
    ['{11111111-2222-3333-4444-555555555555}']
    function GetItem(I: Integer): string;
    procedure SetItem(I: Integer; const V: string);
    property Items[I: Integer]: string read GetItem write SetItem; default;
  end;
  TFwd = class;
  TFwdRef = class of TFwd;
  TFwd = class
    class function New: TFwd; virtual;
  end;
  PNode = ^TNode;
  TNode = record
    Next: PNode;
    Data: array[0..0] of Byte;
  end;
const
  AllStates = [Low(TState)..High(TState)];
  Names: array[TState] of string = ('idle', 'busy', 'done');
  Matrix: array[0..1, 0..1] of Integer = ((1, 2), (3, 4));
  Recs: array[0..1] of TPoint = ((X: 1; Y: 2), (X: 3; Y: 4));
  PtrConst: Pointer = nil;
  SetOfChar = ['a'..'z', 'A'..'Z'];
var
  GState: TState = stIdle;
  GProc: TProc = nil;
function RunMisc: Integer;
procedure VarArgsOpen(const A: array of const; var B: array of Integer; out C: Integer);
function Dflt(A: Integer = 1; const S: string = ''; B: Boolean = False; P: Pointer = nil; E: TState = stBusy; D: Double = 1.5): Integer;
implementation
uses System.Math;
function TFlagsHelper.Has(S: TState): Boolean; begin Result := S in Self; end;
function TStrHelper.FirstOr(const Def: string): string; begin if Count > 0 then Result := Self[0] else Result := Def; end;
function TEnumerable.TEnum.MoveNext: Boolean; begin Inc(FI); Result := FI <= 3; end;
function TEnumerable.TEnum.GetCurrent: Integer; begin Result := FI; end;
function TEnumerable.GetEnumerator: TEnum; begin Result.FI := 0; end;
procedure TDisp.ByName(var M); begin end;
class procedure TDisp.Bump; begin Inc(Count); end;
class function TFwd.New: TFwd; begin Result := Create; end;
procedure VarArgsOpen(const A: array of const; var B: array of Integer; out C: Integer);
begin
  C := Length(A) + High(B) - Low(B);
  if Length(B) > 0 then B[0] := C;
end;
function Dflt(A: Integer; const S: string; B: Boolean; P: Pointer; E: TState; D: Double): Integer;
begin
  Result := A + Length(S) + Ord(B) + Ord(P = nil) + Ord(E) + Trunc(D);
end;
function RunMisc: Integer;
label Skip;
var
  St: TStates;
  SL: TStringList;
  En: TEnumerable;
  V: Integer;
  Ints: array[0..2] of Integer;
  Dyn: TArray<Integer>;
  Cls: TFwdRef;
  Obj: TFwd;
  Node: PNode;
  W: WideString;
  A: AnsiString;
  C: AnsiChar;
  PB: PByte;
  I64: Int64;
  E: Extended;
  Cur: Currency;
  Cmp: Comp;
  Proc: TThreadProcedure;
begin
  Result := 0;
  St := [stIdle, stDone];
  Include(St, stBusy);
  Exclude(St, stIdle);
  if St.Has(stBusy) and (St <= AllStates) and (St <> []) and not (stIdle in St) then
    Inc(Result, Length(Names[stBusy]) + Matrix[1, 0] + Recs[1].X);
  St := St * [stDone] + [stIdle] - [stBusy];
  SL := TStringList.Create;
  En := TEnumerable.Create;
  try
    Inc(Result, Length(SL.FirstOr('none')));
    for V in En do
      Inc(Result, V);
  finally
    SL.Free;
    En.Free;
  end;
  Ints[0] := 1; Ints[1] := 2; Ints[2] := 3;
  VarArgsOpen([1, 'a', 2.5, True, nil, St = []], Ints, V);
  Dyn := [1, 2, 3];
  Insert(4, Dyn, 0);
  Delete(Dyn, 1, 1);
  Dyn := Concat(Dyn, [9]);
  VarArgsOpen([], Dyn, V);
  Inc(Result, V + Dflt + Dflt(2) + Dflt(2, 's', True, nil, stDone, 2.5) + Length(Copy(Dyn, 1)));
  Cls := TFwd;
  Obj := Cls.New;
  Obj.Free;
  GetMem(Node, SizeOf(TNode) + 15);
  Node^.Next := nil;
  {$R-}
  Node.Data[0] := 7;
  {$R+}
  PB := @Node.Data[0];
  Inc(PB, 0);
  Inc(Result, PB^);
  FreeMem(Node);
  W := 'wide';
  A := 'ansi';
  C := A[1];
  I64 := 1 shl 40;
  E := Power(2, 0.5);
  Cur := 1.25;
  Cmp := 5;
  Inc(Result, Length(W) + Ord(C) + Integer(I64 shr 40) + Trunc(E) + Trunc(Cur) + Trunc(Cmp) + TDisp.Total);
  TDisp.Bump;
  TDisp.Total := TDisp.Total + 1;
  if Result > MaxInt - 1 then goto Skip;
  Proc := procedure begin GState := stDone; end;
  Proc();
  GProc := procedure begin end;
  if Assigned(GProc) then GProc;
  Inc(Result, Ord(GState) + Ord(PtrConst = nil) + Ord('q' {@w1050}in SetOfChar)); // dcc: W1050
Skip:
  Inc(Result);
end;
initialization
  GState := stBusy;
finalization
  GProc := nil;
end.
