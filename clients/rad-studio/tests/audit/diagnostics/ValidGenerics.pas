unit ValidGenerics;

interface

type
  IShape = interface
    ['{6F1E3B0A-52F6-4E5B-9A39-0C6B3A0A6F01}']
    function Area: Integer;
  end;

  TFn<TArg, TRes> = reference to function(V: TArg): TRes;

  TComparison<T> = reference to function(const A, B: T): Integer;

  TPair<TKey, TValue> = record
    Key: TKey;
    Value: TValue;
    constructor Create(const AKey: TKey; const AValue: TValue);
  end;

  TBox<T> = class
  private
    FItems: array of T;
    FCount: Integer;
    function GetItem(Index: Integer): T;
    procedure SetItem(Index: Integer; const Value: T);
  public
    type
      TEnumerator = class
      private
        FBox: TBox<T>;
        FIndex: Integer;
        function GetCurrent: T;
      public
        constructor Create(ABox: TBox<T>);
        function MoveNext: Boolean;
        property Current: T read GetCurrent;
      end;
    procedure Add(const Value: T);
    function GetEnumerator: TEnumerator;
    function IndexOf(const Value: T; const Compare: TComparison<T>): Integer;
    property Count: Integer read FCount;
    property Items[Index: Integer]: T read GetItem write SetItem; default;
  end;

  TFactory<T: class, constructor> = class
  public
    class function Make: T; static;
  end;

  TShapeList<T: IShape> = class(TBox<T>)
  public
    function TotalArea: Integer;
  end;

  TRecOnly<T: record> = record
    Value: T;
    class function SizeOfT: Integer; static;
  end;

  TUtil = class
  public
    class function Max<T>(const A, B: T; const Compare: TComparison<T>): T; static;
    class procedure Swap<T>(var A, B: T); static;
    class function Map<TIn, TOut>(const Value: TIn; const Fn: TFn<TIn, TOut>): TOut; static;
  end;

  TSquare = class(TInterfacedObject, IShape)
  private
    FSide: Integer;
  public
    constructor Create(ASide: Integer);
    function Area: Integer;
  end;

  TPlain = class
  public
    Tag: Integer;
    constructor Create;
  end;

function RunGenerics: Integer;

implementation

constructor TPair<TKey, TValue>.Create(const AKey: TKey; const AValue: TValue);
begin
  Key := AKey;
  Value := AValue;
end;

function TBox<T>.GetItem(Index: Integer): T;
begin
  Result := FItems[Index];
end;

procedure TBox<T>.SetItem(Index: Integer; const Value: T);
begin
  FItems[Index] := Value;
end;

procedure TBox<T>.Add(const Value: T);
begin
  if FCount = Length(FItems) then
    SetLength(FItems, FCount * 2 + 4);
  FItems[FCount] := Value;
  Inc(FCount);
end;

function TBox<T>.GetEnumerator: TEnumerator;
begin
  Result := TEnumerator.Create(Self);
end;

function TBox<T>.IndexOf(const Value: T; const Compare: TComparison<T>): Integer;
var
  I: Integer;
begin
  for I := 0 to FCount - 1 do
    if Compare(FItems[I], Value) = 0 then
      Exit(I);
  Result := -1;
end;

constructor TBox<T>.TEnumerator.Create(ABox: TBox<T>);
begin
  inherited Create;
  FBox := ABox;
  FIndex := -1;
end;

function TBox<T>.TEnumerator.GetCurrent: T;
begin
  Result := FBox.FItems[FIndex];
end;

function TBox<T>.TEnumerator.MoveNext: Boolean;
begin
  Inc(FIndex);
  Result := FIndex < FBox.FCount;
end;

class function TFactory<T>.Make: T;
begin
  Result := T.Create;
end;

function TShapeList<T>.TotalArea: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Inc(Result, Items[I].Area);
end;

class function TRecOnly<T>.SizeOfT: Integer;
begin
  Result := SizeOf(T);
end;

class function TUtil.Max<T>(const A, B: T; const Compare: TComparison<T>): T;
begin
  if Compare(A, B) >= 0 then
    Result := A
  else
    Result := B;
end;

class procedure TUtil.Swap<T>(var A, B: T);
var
  Tmp: T;
begin
  Tmp := A;
  A := B;
  B := Tmp;
end;

class function TUtil.Map<TIn, TOut>(const Value: TIn; const Fn: TFn<TIn, TOut>): TOut;
begin
  Result := Fn(Value);
end;

constructor TSquare.Create(ASide: Integer);
begin
  inherited Create;
  FSide := ASide;
end;

function TSquare.Area: Integer;
begin
  Result := FSide * FSide;
end;

constructor TPlain.Create;
begin
  inherited Create;
  Tag := 7;
end;

function CompareInt(const A, B: Integer): Integer;
begin
  Result := A - B;
end;

function RunGenerics: Integer;
var
  Ints: TBox<Integer>;
  Shapes: TShapeList<IShape>;
  Pair: TPair<string, Integer>;
  Plain: TPlain;
  V, X, Y: Integer;
  S: string;
begin
  Result := 0;
  Ints := TBox<Integer>.Create;
  try
    Ints.Add(3);
    Ints.Add(5);
    Ints[0] := 4;
    for V in Ints do
      Inc(Result, V);
    Inc(Result, Ints.IndexOf(5,
      function(const A, B: Integer): Integer
      begin
        Result := A - B;
      end));
  finally
    Ints.Free;
  end;
  Shapes := TShapeList<IShape>.Create;
  try
    Shapes.Add(TSquare.Create(2));
    Shapes.Add(TSquare.Create(3));
    Inc(Result, Shapes.TotalArea);
  finally
    Shapes.Free;
  end;
  Pair := TPair<string, Integer>.Create('a', 1);
  Inc(Result, Pair.Value + Length(Pair.Key));
  Plain := TFactory<TPlain>.Make;
  try
    Inc(Result, Plain.Tag);
  finally
    Plain.Free;
  end;
  X := 1;
  Y := 2;
  TUtil.Swap<Integer>(X, Y);
  Inc(Result, TUtil.Max<Integer>(X, Y, CompareInt));
  S := TUtil.Map<Integer, string>(X,
    function(V: Integer): string
    begin
      if V > 1 then Result := 'big' else Result := 'small';
    end);
  Inc(Result, Length(S));
  Inc(Result, TRecOnly<Double>.SizeOfT);
end;

end.
