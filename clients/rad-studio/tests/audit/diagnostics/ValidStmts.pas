unit ValidStmts;

interface

type
  TLevel = (lvLow, lvMid, lvHigh);
  TFn<TArg, TRes> = reference to function(V: TArg): TRes;

function RunStmts: Integer;
function Classify(N: Integer): TLevel;
procedure OldRoutine; deprecated 'use NewRoutine';
procedure NewRoutine;
procedure WinOnly; platform;
procedure Trial; experimental;

implementation

type
  TNode = class
  public
    Next: TNode;
    Value: Integer;
  end;

  TPoint2 = record
    X, Y: Integer;
  end;

procedure OldRoutine;
begin
end;

procedure NewRoutine;
begin
end;

procedure WinOnly;
begin
end;

procedure Trial;
begin
end;

function Classify(N: Integer): TLevel;
begin
  case N of
    Low(Integer)..0: Result := lvLow;
    1, 2, 3..9: Result := lvMid;
  else
    Result := lvHigh;
  end;
end;

function Sum(const Values: array of Integer): Integer;
var
  V: Integer;
begin
  Result := 0;
  for V in Values do
    Inc(Result, V);
end;

function CountArgs(const Args: array of const): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := Low(Args) to High(Args) do
    case Args[I].VType of
      vtInteger: Inc(Result, Args[I].VInteger);
      vtBoolean: Inc(Result);
      vtUnicodeString: Inc(Result, Length(string(Args[I].VUnicodeString)));
    else
      Inc(Result, 100);
    end;
end;

function Fact(N: Integer): Int64;
begin
  if N <= 1 then
    Exit(1);
  Result := N * Fact(N - 1);
end;

function Outer(N: Integer): Integer;
var
  Acc: Integer;

  procedure Step(K: Integer);

    function Twice(Z: Integer): Integer;
    begin
      Result := Z * 2;
    end;

  begin
    Inc(Acc, Twice(K));
  end;

var
  I: Integer;
begin
  Acc := 0;
  for I := 1 to N do
    Step(I);
  Result := Acc;
end;

function MakeAdder(N: Integer): TFn<Integer, Integer>;
begin
  Result := function(X: Integer): Integer
    begin
      Result := X + N;
    end;
end;

function Labels(N: Integer): Integer;
label
  Again, Done;
begin
  Result := 0;
Again:
  Inc(Result);
  if Result < N then
    goto Again;
  goto Done;
Done:
  Inc(Result);
end;

function RunStmts: Integer;
var
  I, J: Integer;
  P: TPoint2;
  Head, Node: TNode;
  S: string;
  Ch: Char;
  Lv: TLevel;
  Adder: TFn<Integer, Integer>;
  Flag: Boolean;
begin
  Result := 0;
  // inline variables, with and without a type
  var A: Integer := 3;
  var B := A * 2;
  var Txt := 'abc';
  const Factor = 4;
  const Typed: Integer = 5;
  Inc(Result, A + B + Length(Txt) + Factor + Typed);
  for var K := 1 to 3 do
    Inc(Result, K);
  for var K: Integer := 3 downto 1 do
    Inc(Result, K);
  for var Elem in [10, 20, 30] do
    Inc(Result, Elem);
  for Ch in Txt do
    if Ch = 'b' then
      Inc(Result);
  // conditional operator and the new operators
  var Bigger := if A > B then A else B;
  Inc(Result, Bigger);
  S := if Result > 10 then 'many' else 'few';
  Inc(Result, Length(S));
  if A not in [1, 2] then
    Inc(Result);
  Lv := Classify(A);
  if Lv not in [lvLow] then
    Inc(Result);
  // loops
  I := 0;
  while I < 10 do
  begin
    Inc(I);
    if I = 3 then
      Continue;
    if I > 6 then
      Break;
    Inc(Result, I);
  end;
  J := 0;
  repeat
    Inc(J);
  until J >= 3;
  Inc(Result, J);
  // with, and records
  with P do
  begin
    X := 1;
    Y := 2;
  end;
  Inc(Result, P.X + P.Y);
  // a linked list through a class
  Head := nil;
  for I := 1 to 3 do
  begin
    Node := TNode.Create;
    Node.Value := I;
    Node.Next := Head;
    Head := Node;
  end;
  while Head <> nil do
  begin
    Node := Head;
    Head := Head.Next;
    Inc(Result, Node.Value);
    Node.Free;
  end;
  // case over characters and enumerations
  case Txt[1] of
    'a'..'c': Inc(Result);
    'x', 'y': Inc(Result, 2);
  end;
  case Lv of
    lvLow: Inc(Result);
    lvMid, lvHigh:
      begin
        Inc(Result, 2);
      end;
  end;
  // exceptions without SysUtils
  Flag := False;
  try
    try
      if A > 0 then
        raise TObject.Create;
    except
      Flag := True;
    end;
  finally
    Inc(Result);
  end;
  if Flag then
    Inc(Result);
  try
    Inc(Result);
  except
    on E: TObject do
      Inc(Result, E.InstanceSize);
    else
      raise;
  end;
  // open arrays and array of const
  Inc(Result, Sum([1, 2, 3]) + Sum([]) + CountArgs([1, True, 'str']));
  Inc(Result, Integer(Fact(5)) + Outer(3) + Labels(3));
  Adder := MakeAdder(10);
  Inc(Result, Adder(1));
  // string and character conversions that are exact
  var W: WideChar := 'w';
  var U: UnicodeString := W;
  var R: RawByteString := 'raw';
  Inc(Result, Length(U) + Length(R));
  NewRoutine;
end;

end.
