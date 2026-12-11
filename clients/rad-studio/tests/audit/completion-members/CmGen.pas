unit CmGen;

// Members of generic types: the detail carries the type arguments.

interface

type
  TArr<T> = array of T;

  TBox<T> = class
  private
    FValue: T;
  public
    type
      TNode = class
      public
        Item: T;
        Next: TNode;
      end;
  public
    function Get: T;
    procedure Put(const AValue: T);
    function First: TNode;
    function All: TArr<T>;
    class function Wrap(const AValue: T): TBox<T>;
    property Value: T read FValue write FValue;
  end;

  TPair<K, V> = record
    Key: K;
    Val: V;
    function Swap: TPair<V, K>;
  end;

  TIntBox = TBox<Integer>;

  TNamedBox = class(TBox<string>)
  public
    Caption: string;
  end;

  TBaseItem = class
  public
    Id: Integer;
    constructor Create;
    procedure Touch;
  end;

  TSubItem = class(TBaseItem)
  public
    Extra: Integer;
  end;

  IRun = interface
    ['{6E2C1B1C-5A0B-4D3A-9A51-0C1D3E6A7B03}']
    procedure Run;
  end;

  TStamp = record
    Tick: Integer;
  end;

  TTools = class
  public
    class function Pick<T>(const A, B: T): T;
    class function MakeBox<T>(const A: T): TBox<T>;
  end;

  TItemCons<T: TBaseItem> = class
  public
    F: T;
    procedure Work;
  end;

  TClassCons<T: class> = class
  public
    F: T;
    procedure Work;
  end;

  TIntfCons<T: IRun> = class
  public
    F: T;
    procedure Work;
  end;

  TRecCons<T: record> = class
  public
    F: T;
    procedure Work;
  end;

  TCtorCons<T: class, constructor> = class
  public
    F: T;
    procedure Work;
  end;

  TItemCtorCons<T: TBaseItem, constructor> = class
  public
    F: T;
    procedure Work;
  end;

  TFree<T> = class
  public
    F: T;
    Arr: array of T;
    Box: TBox<T>;
    procedure Work;
  end;

procedure UseGen;

implementation

function TBox<T>.Get: T;
begin
  Result := FValue;
  {@inbox}
end;

procedure TBox<T>.Put(const AValue: T);
begin
  FValue := AValue;
end;

function TBox<T>.First: TNode;
begin
  Result := nil;
end;

function TBox<T>.All: TArr<T>;
begin
  Result := nil;
end;

class function TBox<T>.Wrap(const AValue: T): TBox<T>;
begin
  Result := nil;
end;

function TPair<K, V>.Swap: TPair<V, K>;
begin
  Result.Key := Val;
  Result.Val := Key;
end;

constructor TBaseItem.Create;
begin
end;

procedure TBaseItem.Touch;
begin
end;

class function TTools.Pick<T>(const A, B: T): T;
begin
  Result := A;
  {@inpick}
end;

class function TTools.MakeBox<T>(const A: T): TBox<T>;
begin
  Result := nil;
end;

procedure TItemCons<T>.Work;
begin
  {@item}
end;

procedure TClassCons<T>.Work;
begin
  {@class}
end;

procedure TIntfCons<T>.Work;
begin
  {@intf}
end;

procedure TRecCons<T>.Work;
begin
  {@rec}
end;

procedure TCtorCons<T>.Work;
begin
  {@ctor}
end;

procedure TItemCtorCons<T>.Work;
begin
  {@itemctor}
end;

procedure TFree<T>.Work;
begin
  {@free}
end;

procedure UseGen;
var
  IntBox: TBox<Integer>;
  Alias: TIntBox;
  Named: TNamedBox;
  Pair: TPair<string, TBox<Integer>>;
  Deep: TBox<TPair<Integer, TBaseItem>>;
  Item1, Item2: TBaseItem;
  Sub: TSubItem;
  Boxes: array of TBox<TBaseItem>;
  Grid: array[0..1, 0..1] of TBaseItem;
  Stamps: TArr<TStamp>;
  ItemCons: TItemCons<TSubItem>;
begin
  IntBox := nil;
  Alias := nil;
  Named := nil;
  Deep := nil;
  Item1 := nil;
  Item2 := nil;
  Sub := nil;
  Boxes := nil;
  Stamps := nil;
  ItemCons := nil;
  Grid[0, 0] := nil;
  Pair.Key := '';
  {@use}
end;

end.
