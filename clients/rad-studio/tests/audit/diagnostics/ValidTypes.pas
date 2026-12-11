unit ValidTypes;

interface

{$SCOPEDENUMS ON}
type
  TColor = (Red, Green, Blue);
{$SCOPEDENUMS OFF}
  TDay = (dMon, dTue, dWed, dThu, dFri, dSat, dSun);
  TDays = set of TDay;
  TSmall = 1..10;
  TLetters = 'a'..'z';
  TCharSet = set of AnsiChar;

  TShapeKind = (skCircle, skRect);

  TVariantRec = record
    Name: string[15];
    case Kind: TShapeKind of
      skCircle: (Radius: Integer);
      skRect: (Width, Height: Integer);
  end;

  TPackedRec = packed record
    A: Byte;
    B: Integer;
  end;

  {$ALIGN 4}
  TAlignedRec = record
    A: Byte;
    B: Int64;
  end;
  {$ALIGN 8}

  TOverlay = record
    case Integer of
      0: (I: Integer);
      1: (B: array[0..3] of Byte);
  end;

  TVec = record
    X, Y: Integer;
    class operator Add(const A, B: TVec): TVec;
    class operator Subtract(const A, B: TVec): TVec;
    class operator Equal(const A, B: TVec): Boolean;
    class operator NotEqual(const A, B: TVec): Boolean;
    class operator Implicit(A: Integer): TVec;
    class operator Explicit(const A: TVec): Integer;
    class operator Negative(const A: TVec): TVec;
    class operator In(const A: Integer; const B: TVec): Boolean;
    function Len2: Integer;
    class function Make(AX, AY: Integer): TVec; static;
    const Zero = 0;
  end;

  TManaged = record
  private
    FValue: Integer;
  public
    class operator Initialize(out Dest: TManaged);
    class operator Finalize(var Dest: TManaged);
    class operator Assign(var Dest: TManaged; const [ref] Src: TManaged);
    property Value: Integer read FValue write FValue;
  end;

  TVecHelper = record helper for TVec
    function Sum: Integer;
  end;

  TIntHelper = record helper for Integer
    function Doubled: Integer;
    function IsEven: Boolean;
  end;

  TOuter = class
  public
    type
      TInner = record
        N: Integer;
      end;
      TInnerClass = class
      public
        function Ping: Integer;
      end;
    const
      Limit = 10;
    class var
      Shared: Integer;
  private
    FInner: TInner;
  public
    function Inner: TInner;
  end;

  TOuterHelper = class helper for TOuter
    function LimitPlus(N: Integer): Integer;
  end;

  TMatrix = array[0..2, 0..2] of Integer;
  TDynMatrix = array of array of Integer;
  TIntArray = array of Integer;
  TProc0 = procedure;
  TFuncInt = function(A: Integer): Integer;
  TMethodInt = function(A: Integer): Integer of object;
  TRefInt = reference to function(A: Integer): Integer;

const
  WorkDays = [dMon..dFri];
  Primes: array[0..3] of Integer = (2, 3, 5, 7);
  Origin: TVec = (X: 0; Y: 0);
  Big: Int64 = $7FFFFFFFFFFFFFFF;
  UBig: UInt64 = $FFFFFFFFFFFFFFFF;
  Pi2 = 3.14159 * 2;
  Mask = (1 shl 4) or $0F;
  Greeting = 'Hello' + ', ' + 'world';
  SetConst: TCharSet = ['a'..'z', '_'];
  Table: array[TShapeKind] of string = ('circle', 'rect');

resourcestring
  SMessage = 'A resource string';

threadvar
  PerThread: Integer;

function RunTypes: Integer;

implementation

class operator TVec.Add(const A, B: TVec): TVec;
begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
end;

class operator TVec.Subtract(const A, B: TVec): TVec;
begin
  Result.X := A.X - B.X;
  Result.Y := A.Y - B.Y;
end;

class operator TVec.Equal(const A, B: TVec): Boolean;
begin
  Result := (A.X = B.X) and (A.Y = B.Y);
end;

class operator TVec.NotEqual(const A, B: TVec): Boolean;
begin
  Result := not (A = B);
end;

class operator TVec.Implicit(A: Integer): TVec;
begin
  Result.X := A;
  Result.Y := A;
end;

class operator TVec.Explicit(const A: TVec): Integer;
begin
  Result := A.X + A.Y;
end;

class operator TVec.Negative(const A: TVec): TVec;
begin
  Result.X := -A.X;
  Result.Y := -A.Y;
end;

class operator TVec.In(const A: Integer; const B: TVec): Boolean;
begin
  Result := (A = B.X) or (A = B.Y);
end;

function TVec.Len2: Integer;
begin
  Result := X * X + Y * Y;
end;

class function TVec.Make(AX, AY: Integer): TVec;
begin
  Result.X := AX;
  Result.Y := AY;
end;

class operator TManaged.Initialize(out Dest: TManaged);
begin
  Dest.FValue := 1;
end;

class operator TManaged.Finalize(var Dest: TManaged);
begin
  Dest.FValue := 0;
end;

class operator TManaged.Assign(var Dest: TManaged; const [ref] Src: TManaged);
begin
  Dest.FValue := Src.FValue + 1;
end;

function TVecHelper.Sum: Integer;
begin
  Result := X + Y;
end;

function TIntHelper.Doubled: Integer;
begin
  Result := Self * 2;
end;

function TIntHelper.IsEven: Boolean;
begin
  Result := not Odd(Self);
end;

function TOuter.TInnerClass.Ping: Integer;
begin
  Result := Limit;
end;

function TOuter.Inner: TInner;
begin
  Result := FInner;
end;

function TOuterHelper.LimitPlus(N: Integer): Integer;
begin
  Result := Limit + N + Shared;
end;

function AddOne(A: Integer): Integer;
begin
  Result := A + 1;
end;

function RunTypes: Integer;
var
  C: TColor;
  D: TDay;
  Days: TDays;
  VR: TVariantRec;
  PR: TPackedRec;
  AR: TAlignedRec;
  Ov: TOverlay;
  V1, V2, V3: TVec;
  M1, M2: TManaged;
  O: TOuter;
  IC: TOuter.TInnerClass;
  Mx: TMatrix;
  Dm: TDynMatrix;
  Ia: TIntArray;
  F: TFuncInt;
  R: TRefInt;
  N: Integer;
  Sm: TSmall;
  L: TLetters;
begin
  Result := 0;
  C := TColor.Green;
  if C <> TColor.Red then
    Inc(Result, Ord(C));
  Days := WorkDays + [dSun] - [dMon];
  for D in Days do
    Inc(Result, Ord(D));
  if dSat in Days then
    Inc(Result);
  if not (dSat in Days) then
    Inc(Result, 2);
  VR.Name := 'shape';
  VR.Kind := skRect;
  VR.Width := 2;
  VR.Height := 3;
  Inc(Result, VR.Width * VR.Height + Length(VR.Name));
  PR.A := 1;
  PR.B := 2;
  Inc(Result, SizeOf(PR) + PR.A + PR.B);
  AR.A := 1;
  AR.B := Big;
  if AR.B > AR.A then
    Inc(Result, SizeOf(TAlignedRec));
  Ov.I := $01020304;
  Inc(Result, Ov.B[0]);
  V1 := TVec.Make(1, 2);
  V2 := 5;
  V3 := V1 + V2 - Origin;
  if V3 <> V1 then
    Inc(Result, Integer(V3) + V3.Sum + (-V3).Len2);
  if 6 in V3 then
    Inc(Result);
  M2.Value := 4;
  M1 := M2;
  Inc(Result, M1.Value);
  O := TOuter.Create;
  IC := TOuter.TInnerClass.Create;
  try
    TOuter.Shared := 3;
    Inc(Result, O.LimitPlus(1) + IC.Ping + O.Inner.N + TOuter.Limit);
  finally
    IC.Free;
    O.Free;
  end;
  Mx[1, 2] := 4;
  Mx[2][1] := 5;
  Inc(Result, Mx[1][2] + Mx[2, 1]);
  SetLength(Dm, 2, 3);
  Dm[1, 2] := 6;
  Inc(Result, Dm[1][2] + Length(Dm[0]));
  Ia := [1, 2, 3];
  Ia := Ia + [4];
  Inc(Result, Ia[High(Ia)] + Length(Ia));
  F := AddOne;
  R := AddOne;
  Inc(Result, F(1) + R(2));
  R := function(A: Integer): Integer begin Result := A * N; end;
  N := 3;
  Inc(Result, R(2));
  N := 21;
  Inc(Result, N.Doubled);
  if N.IsEven then
    Inc(Result);
  Sm := 3;
  L := 'c';
  Inc(Result, Sm + Ord(L) + Primes[2] + Mask + Length(Greeting) + Length(SMessage));
  if L {@w1050}in SetConst then // dcc: W1050
    Inc(Result);
  PerThread := 2;
  Inc(Result, PerThread + Length(Table[skRect]) + Trunc(Pi2));
  if UBig > UInt64(Big) then
    Inc(Result);
end;

end.
