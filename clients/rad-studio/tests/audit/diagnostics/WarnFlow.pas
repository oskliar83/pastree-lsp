unit WarnFlow;

interface

type
  THolder = class
  private
    {@pf1}FUsed: Integer; // none
    {@pf2}FNever: Integer; // H2219
    {@pf3}FWriteOnly: Integer; // none
    procedure {@pm1}PrivUnused; // H2219
    procedure {@pm2}PrivUsed; // none
    function {@pm3}GetP: Integer; // none
  strict private
    {@pf4}FStrictNever: Integer; // H2219
  protected
    {@pf5}FProt: Integer; // none
  public
    procedure Run;
    property P: Integer read GetP;
  end;

procedure RunFlow;

implementation

function Src: Integer;
begin
  Result := 1;
end;

procedure Use(A: Integer);
begin
end;

procedure UseVar(var A: Integer);
begin
  Inc(A);
end;

procedure UseOut(out A: Integer);
begin
  A := 0;
end;

procedure THolder.PrivUnused;
begin
end;

procedure THolder.PrivUsed;
begin
end;

function THolder.GetP: Integer;
begin
  Result := FUsed;
end;

procedure THolder.Run;
begin
  FWriteOnly := 1;
  PrivUsed;
end;

// ---- H2164: declared but never used

procedure Unused1;
var
  {@u1}NeverA: Integer; // H2164
  {@u2}AssignedB: Integer; // none
  {@u3}ReadC: Integer; // none
  {@u4}NeverD: string; // H2164
  {@u5}AddrE: Integer; // none
  P: ^Integer;
begin
  {@u2a}AssignedB := 1; // H2077
  ReadC := 2;
  Use(ReadC);
  AddrE := 5;
  P := @AddrE;
  Use(P^);
end;

procedure Unused2({@u6}ParamX: Integer); // none
var
  {@u7}ForOnly: Integer; // none
begin
  for ForOnly := 1 to 2 do
    Use(0);
end;

procedure Unused3;

  procedure {@u8}InnerUnused; // none
  begin
  end;

  procedure {@u9}InnerUsed; // none
  begin
  end;

begin
  InnerUsed;
end;

var
  {@u10}UnitVarUnused: Integer; // H2164

const
  {@u11}UnitConstUnused = 5; // none

procedure {@u12}NeverCalled; // none
begin
end;

// ---- H2077: value assigned never used

procedure Dead1;
var
  A: Integer;
begin
  {@d1}A := 1; // H2077
end;

procedure Dead2;
var
  A: Integer;
begin
  {@d2}A := 1; // H2077
  {@d3}A := 2; // none
  Use(A);
end;

procedure Dead3;
var
  A: Integer;
begin
  {@d4}A := Src; // H2077
end;

procedure Dead4(var X: Integer; out Y: Integer; Z: Integer);
begin
  {@d5}X := 1; // none
  {@d6}Y := 1; // none
  {@d7}Z := 1; // H2077
end;

function Dead5: Integer;
begin
  {@d8}Result := 1; // H2077
  {@d9}Result := 2; // none
end;

procedure Dead6;
var
  A: Integer;
begin
  {@d10}A := 1; // none
  try
    {@d11}A := 2; // none
    Use(0);
  except
    Use(A);
  end;
end;

procedure Dead7;
var
  A: Integer;
  S: string;
  O: TObject;
  I: IInterface;
begin
  A := 0;
  while A < 3 do
    {@d12}A := A + 1; // none
  {@d13}S := 'x'; // none
  {@d14}O := nil; // H2077
  {@d15}I := nil; // none
end;

procedure Dead8;
var
  A: Integer;
begin
  {@d16}A := 1; // H2077
  if Src > 0 then
    {@d17}A := 2 // H2077
  else
    {@d18}A := 3; // H2077
end;

procedure Dead9;
var
  R: record
    X, Y: Integer;
  end;
  Arr: array[0..1] of Integer;
begin
  {@d19}R.X := 1; // none
  {@d20}Arr[0] := 1; // none
end;

procedure Dead10;
var
  A: Integer;

  procedure Inner;
  begin
    Use(A);
  end;

begin
  {@d21}A := 1; // none
  Inner;
  {@d22}A := 2; // none
end;

procedure Dead11;
var
  I: Integer;
begin
  for I := 0 to 3 do
    Use(I);
  {@d23}I := 5; // H2077
end;

// ---- W1035: return value might be undefined (dcc names the routine's last
// line; the marker is on the name, where the analysis puts the row)

function {@r1}Ret1: Integer; // W1035
begin
end;

function {@r2}Ret2(A: Integer): Integer; // W1035
begin
  if A > 0 then
    Result := 1;
end;

function {@r3}Ret3(A: Integer): Integer; // none
begin
  if A > 0 then
    Result := 1
  else
    Result := 2;
end;

function {@r4}Ret4(A: Integer): Integer; // W1035
begin
  case A of
    1: Result := 1;
    2: Result := 2;
  end;
end;

function {@r5}Ret5(A: Integer): Integer; // none
begin
  case A of
    1: Result := 1;
  else
    Result := 2;
  end;
end;

function {@r6}Ret6(A: Integer): string; // none
begin
  if A > 0 then
    Result := 'x';
end;

function {@r7}Ret7(A: Integer): Integer; // none
begin
  if A > 0 then
    Exit(1);
  raise TObject.Create;
end;

function {@r8}Ret8(A: Integer): Integer; // W1035
begin
  while A > 0 do
  begin
    Result := A;
    Dec(A);
  end;
end;

function {@r9}Ret9(A: Integer): Integer; // none
begin
  repeat
    Result := A;
    Dec(A);
  until A < 0;
end;

function {@r10}Ret10(A: Integer): Integer; // W1035
begin
  try
    Result := A;
  except
  end;
end;

function {@r11}Ret11(A: Integer): Integer; // none
begin
  try
    Result := A;
  finally
    Dec(A);
  end;
end;

function {@r12}Ret12(A: Integer): Integer; // W1035
var
  I: Integer;
begin
  for I := 1 to A do
    Result := I;
end;

function {@r13}Ret13: Integer; // none

  procedure SetIt;
  begin
    Result := 5;
  end;

begin
  SetIt;
end;

function {@r14}Ret14: Integer; // none
begin
  Ret14 := 3;
end;

function {@r15}Ret15: Integer; // none
begin
  UseOut(Result);
end;

type
  TPair = record
    A, B: Integer;
  end;

function {@r16}Ret16: TPair; // none
begin
  Result.A := 1;
end;

function {@r17}Ret17: IInterface; // none
begin
end;

function {@r18}Ret18(A: Integer): Boolean; // W1035
begin
  if A > 0 then
    Exit(True)
  else if A < 0 then
    Exit(False);
end;

// ---- W1036: variable might not have been initialized

procedure Init1;
var
  A: Integer;
begin
  Use({@i1}A); // W1036
end;

procedure Init2(C: Boolean);
var
  A: Integer;
begin
  if C then
    A := 1;
  Use({@i2}A); // W1036
end;

procedure Init3(C: Boolean);
var
  A: Integer;
begin
  if C then
    A := 1
  else
    A := 2;
  Use({@i3}A); // none
end;

procedure Init4;
var
  A, B: Integer;
begin
  UseVar({@i4}A); // none
  UseOut(B);
  Use({@i5}B); // none
end;

procedure Init5;
var
  S: string;
  O: TObject;
  D: Double;
  R: TPair;
  Arr: array[0..2] of Integer;
begin
  Use(Length({@i6}S)); // none
  if {@i7}O = nil then // W1036
    Use(0);
  if {@i8}D > 0 then // W1036
    Use(0);
  Use({@i9}R.A); // none
  Use({@i10}Arr[0]); // none
end;

procedure Init6(N: Integer);
var
  A, I: Integer;
begin
  for I := 1 to N do
    A := I;
  Use({@i11}A); // W1036
end;

procedure Init7(N: Integer);
var
  A: Integer;
begin
  repeat
    A := N;
    Dec(N);
  until N < 0;
  Use({@i12}A); // none
end;

procedure Init8;
var
  A: Integer;
begin
  try
    A := 1;
  except
    A := 2;
  end;
  Use({@i13}A); // none
end;

procedure Init9;
var
  A: Integer;
begin
  Inc({@i14}A); // H2077
end;

procedure Init10;
var
  A: Integer;
  P: ^Integer;
begin
  P := @A;
  P^ := 1;
  Use({@i15}A); // none
end;

procedure Init11;
var
  I: Integer;
begin
  for I := 1 to 3 do
    Use(0);
  Use({@i16}I); // W1037
end;

procedure Init12;
var
  A: Integer;
begin
  Use(SizeOf({@i17}A)); // none
end;

// ---- H2135 and the rest of the statements

procedure Loops;
var
  I: Integer;
begin
  for I := 5 to {@l1}1 do // H2135
    Use(0);
  for I := 1 to {@l2}5 do // none
    Use(0);
  for I := 1 downto {@l3}5 do // H2135
    Use(0);
end;

procedure RunFlow;
var
  H: THolder;
  N: Integer;
begin
  H := THolder.Create;
  try
    H.Run;
    Use(H.P + H.FProt);
  finally
    H.Free;
  end;
  Unused1; Unused2(1); Unused3;
  Dead1; Dead2; Dead3; Dead4(N, N, 1); Use(Dead5); Dead6; Dead7; Dead8; Dead9; Dead10; Dead11;
  Use(Ret1 + Ret2(1) + Ret3(1) + Ret4(1) + Ret5(1) + Length(Ret6(1)) + Ret7(1) + Ret8(1) + Ret9(1));
  Use(Ret10(1) + Ret11(1) + Ret12(1) + Ret13 + Ret14 + Ret15 + Ret16.A + Ord(Ret17 = nil) + Ord(Ret18(1)));
  Init1; Init2(True); Init3(True); Init4; Init5; Init6(1); Init7(1); Init8; Init9; Init10; Init11; Init12;
  Loops;
end;

end.
