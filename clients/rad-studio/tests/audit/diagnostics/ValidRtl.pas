unit ValidRtl;

interface

uses
  System.SysUtils, System.Classes, System.Types, System.Math, System.StrUtils,
  System.Generics.Collections, System.Generics.Defaults, System.Rtti,
  System.TypInfo, System.SyncObjs, System.DateUtils, System.IOUtils,
  System.Character, System.Variants;

type
  EAppError = class(Exception)
  private
    FCode: Integer;
  public
    constructor Create(const Msg: string; ACode: Integer);
    property Code: Integer read FCode;
  end;

  TPerson = class(TPersistent)
  private
    FName: string;
    FAge: Integer;
    FOnChange: TNotifyEvent;
    procedure SetName(const Value: string);
  protected
    procedure AssignTo(Dest: TPersistent); override;
  public
    constructor Create(const AName: string; AAge: Integer);
    function ToString: string; override;
    function Equals(Obj: TObject): Boolean; override;
    function GetHashCode: Integer; override;
  published
    property Name: string read FName write SetName;
    property Age: Integer read FAge write FAge default 0;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TPersonComparer = class(TComparer<TPerson>)
  public
    function Compare(const Left, Right: TPerson): Integer; override;
  end;

  TWorker = class(TThread)
  private
    FResult: Integer;
    FLock: TCriticalSection;
  protected
    procedure Execute; override;
  public
    constructor Create(ALock: TCriticalSection);
    property Total: Integer read FResult;
  end;

  TRepository<T: class, constructor> = class
  private
    FItems: TObjectList<T>;
    FIndex: TDictionary<string, T>;
  public
    constructor Create;
    destructor Destroy; override;
    function Add(const Key: string): T;
    function TryFind(const Key: string; out Item: T): Boolean;
    function Where(const Pred: TPredicate<T>): TArray<T>;
    property Items: TObjectList<T> read FItems;
  end;

function RunRtl: Integer;

implementation

resourcestring
  SBadCode = 'Bad code %d in %s';

constructor EAppError.Create(const Msg: string; ACode: Integer);
begin
  inherited CreateFmt(SBadCode, [ACode, Msg]);
  FCode := ACode;
end;

constructor TPerson.Create(const AName: string; AAge: Integer);
begin
  inherited Create;
  FName := AName;
  FAge := AAge;
end;

procedure TPerson.SetName(const Value: string);
begin
  if FName <> Value then
  begin
    FName := Value;
    if Assigned(FOnChange) then
      FOnChange(Self);
  end;
end;

procedure TPerson.AssignTo(Dest: TPersistent);
begin
  if Dest is TPerson then
  begin
    TPerson(Dest).FName := FName;
    TPerson(Dest).FAge := FAge;
  end
  else
    inherited AssignTo(Dest);
end;

function TPerson.ToString: string;
begin
  Result := Format('%s (%d)', [FName, FAge]);
end;

function TPerson.Equals(Obj: TObject): Boolean;
begin
  Result := (Obj is TPerson) and SameText(TPerson(Obj).FName, FName);
end;

function TPerson.GetHashCode: Integer;
begin
  Result := FName.GetHashCode xor FAge;
end;

function TPersonComparer.Compare(const Left, Right: TPerson): Integer;
begin
  Result := CompareText(Left.Name, Right.Name);
  if Result = 0 then
    Result := CompareValue(Left.Age, Right.Age);
end;

constructor TWorker.Create(ALock: TCriticalSection);
begin
  inherited Create(True);
  FLock := ALock;
  FreeOnTerminate := False;
end;

procedure TWorker.Execute;
var
  I: Integer;
begin
  for I := 1 to 10 do
  begin
    if Terminated then
      Break;
    FLock.Acquire;
    try
      Inc(FResult, I);
    finally
      FLock.Release;
    end;
  end;
end;

constructor TRepository<T>.Create;
begin
  inherited Create;
  FItems := TObjectList<T>.Create(True);
  FIndex := TDictionary<string, T>.Create;
end;

destructor TRepository<T>.Destroy;
begin
  FIndex.Free;
  FItems.Free;
  inherited;
end;

function TRepository<T>.Add(const Key: string): T;
begin
  Result := T.Create;
  FItems.Add(Result);
  FIndex.AddOrSetValue(Key, Result);
end;

function TRepository<T>.TryFind(const Key: string; out Item: T): Boolean;
begin
  Result := FIndex.TryGetValue(Key, Item);
end;

function TRepository<T>.Where(const Pred: TPredicate<T>): TArray<T>;
var
  Item: T;
begin
  Result := nil;
  for Item in FItems do
    if Pred(Item) then
      Result := Result + [Item];
end;

function Strings: Integer;
var
  S, T: string;
  Parts: TArray<string>;
  SB: TStringBuilder;
  SL: TStringList;
  Line: string;
  Ch: Char;
  Bytes: TBytes;
  I: Integer;
begin
  S := '  Hello, World  ';
  T := S.Trim.ToUpper.Replace('WORLD', 'there', [rfIgnoreCase]);
  Result := T.Length + S.IndexOf('W') + Pos('lo', S) + Ord(T.StartsWith('HELLO'));
  Parts := 'a,b;c'.Split([',', ';']);
  Inc(Result, Length(Parts));
  for I := Low(Parts) to High(Parts) do
    Inc(Result, Parts[I].Length);
  T := string.Join('-', Parts) + IntToStr(42) + FloatToStr(1.5) + BoolToStr(True, True) +
    Format('%d %s %.2f %x', [1, 'two', 3.0, 255]) + IfThen(Result > 0, 'yes', 'no') +
    QuotedStr(S) + StringOfChar('*', 3) + Copy(S, 2, 3) + UpperCase(S) + DupeString('ab', 2);
  Inc(Result, T.Length + StrToIntDef('x', 7) + StrToInt('12') + Trunc(StrToFloatDef('z', 2.5)));
  SB := TStringBuilder.Create;
  try
    SB.Append('x').Append(1).AppendLine.AppendFormat('%d', [2]);
    Inc(Result, SB.Length + SB.ToString.Length);
  finally
    SB.Free;
  end;
  SL := TStringList.Create;
  try
    SL.Sorted := True;
    SL.Duplicates := dupIgnore;
    SL.AddStrings(['one', 'two', 'two']);
    SL.Values['key'] := 'value';
    SL.Delimiter := ';';
    for Line in SL do
      Inc(Result, Line.Length);
    Inc(Result, SL.Count + SL.IndexOf('one') + SL.DelimitedText.Length + SL.Text.Length + Ord(SL.Objects[0] = nil));
  finally
    FreeAndNil(SL);
  end;
  for Ch in S do
    if Ch.IsLetter or CharInSet(Ch, ['0'..'9']) then
      Inc(Result);
  Bytes := TEncoding.UTF8.GetBytes(S);
  Inc(Result, Length(Bytes) + TEncoding.UTF8.GetString(Bytes).Length + Length(BytesOf('ab')));
  Inc(Result, CompareStr(S, T) + AnsiCompareText(S, T) + Ord(SameStr(S, T)) + Ord(S.IsEmpty) + Ord(string.IsNullOrEmpty(T)));
end;

function Collections: Integer;
var
  List: TList<Integer>;
  Dict: TDictionary<string, Integer>;
  Pair: TPair<string, Integer>;
  Stack: TStack<string>;
  Queue: TQueue<Double>;
  People: TObjectList<TPerson>;
  Repo: TRepository<TStringList>;
  Found: TStringList;
  Arr: TArray<Integer>;
  V, Key: Integer;
  P: TPerson;
  Cmp: IComparer<Integer>;
begin
  Result := 0;
  List := TList<Integer>.Create;
  try
    List.AddRange([5, 3, 9, 1]);
    List.Sort;
    Cmp := TComparer<Integer>.Construct(
      function(const L, R: Integer): Integer
      begin
        Result := R - L;
      end);
    List.Sort(Cmp);
    for V in List do
      Inc(Result, V);
    if List.BinarySearch(3, Key, Cmp) then
      Inc(Result, Key);
    Arr := List.ToArray;
    TArray.Sort<Integer>(Arr);
    Inc(Result, Arr[0] + List.Count + List[0] + List.First + List.Last + List.IndexOf(9) + Ord(List.Contains(1)));
  finally
    List.Free;
  end;
  Dict := TDictionary<string, Integer>.Create;
  try
    Dict.Add('a', 1);
    Dict.AddOrSetValue('b', 2);
    Dict['c'] := 3;
    for Pair in Dict do
      Inc(Result, Pair.Value + Pair.Key.Length);
    for var K in Dict.Keys do
      Inc(Result, K.Length);
    for var Val in Dict.Values do
      Inc(Result, Val);
    if Dict.TryGetValue('a', V) and Dict.ContainsKey('b') then
      Inc(Result, V + Dict.Count + Dict['c']);
  finally
    Dict.Free;
  end;
  Stack := TStack<string>.Create;
  Queue := TQueue<Double>.Create;
  try
    Stack.Push('x');
    Queue.Enqueue(1.5);
    Inc(Result, Stack.Pop.Length + Trunc(Queue.Dequeue) + Stack.Count + Queue.Count);
  finally
    Stack.Free;
    Queue.Free;
  end;
  People := TObjectList<TPerson>.Create(TPersonComparer.Create, True);
  try
    People.Add(TPerson.Create('Zed', 30));
    People.Add(TPerson.Create('Amy', 25));
    People.Sort;
    for P in People do
      Inc(Result, P.Age + P.ToString.Length + P.GetHashCode and 1);
    Inc(Result, Ord(People[0].Equals(People[1])) + People.Count);
  finally
    People.Free;
  end;
  Repo := TRepository<TStringList>.Create;
  try
    Repo.Add('first').Add('line');
    if Repo.TryFind('first', Found) then
      Inc(Result, Found.Count);
    Inc(Result, Length(Repo.Where(
      function(Item: TStringList): Boolean
      begin
        Result := Item.Count > 0;
      end)) + Repo.Items.Count);
  finally
    Repo.Free;
  end;
end;

function Errors: Integer;
var
  P: TPerson;
begin
  Result := 0;
  try
    raise EAppError.Create('here', 7);
  except
    on E: EAppError do
      Inc(Result, E.Code + E.Message.Length);
    on E: EConvertError do
      Inc(Result, 100);
    on E: Exception do
      raise;
  end;
  try
    try
      StrToInt('not a number');
    except
      on E: EConvertError do
        raise EAppError.Create(E.Message, 1) at ReturnAddress;
    end;
  except
    on E: Exception do
      Inc(Result, Ord(E is EAppError) + Ord(E.ClassType = EAppError) + E.ClassName.Length);
  end;
  P := nil;
  try
    P := TPerson.Create('x', 1);
    Inc(Result, P.Age);
  finally
    P.Free;
  end;
  try
    Abort;
  except
    on EAbort do
      Inc(Result);
  end;
end;

function RttiAndMisc: Integer;
var
  Ctx: TRttiContext;
  Typ: TRttiType;
  Prop: TRttiProperty;
  P: TPerson;
  V: TValue;
  Lock: TCriticalSection;
  W: TWorker;
  D: TDateTime;
  Pt: TPoint;
  R: TRect;
  Va: Variant;
  Stream: TMemoryStream;
  Guid: TGUID;
  Proc: TProc<Integer>;
  Fn: TFunc<Integer, Integer>;
  Total: Integer;
begin
  Result := 0;
  P := TPerson.Create('Rtti', 5);
  try
    Ctx := TRttiContext.Create;
    Typ := Ctx.GetType(TPerson);
    for Prop in Typ.GetProperties do
      if Prop.PropertyType.TypeKind = tkInteger then
        Inc(Result, Prop.GetValue(P).AsInteger);
    V := TValue.From<Integer>(3);
    Inc(Result, V.AsInteger + Length(GetPropValue(P, 'Name')) + Typ.Name.Length);
    Inc(Result, Length(GetEnumName(TypeInfo(TTypeKind), Ord(tkClass))));
  finally
    P.Free;
  end;
  Lock := TCriticalSection.Create;
  W := TWorker.Create(Lock);
  try
    W.Start;
    W.WaitFor;
    Inc(Result, W.Total);
  finally
    W.Free;
    Lock.Free;
  end;
  D := EncodeDate(2024, 2, 29) + EncodeTime(1, 2, 3, 0);
  Inc(Result, YearOf(D) + DaysBetween(D, IncDay(D, 2)) + FormatDateTime('yyyy-mm-dd', D).Length + Ord(Now > D));
  Pt := Point(1, 2);
  R := Rect(0, 0, 10, 20);
  Inc(Result, Pt.X + R.Width + R.Height + Ord(R.Contains(Pt)) + Max(1, 2) + Min(3, 4) + Ceil(1.2) + Floor(1.8) + Sign(-2));
  Va := 5;
  Va := Va + 1;
  Inc(Result, Integer(Va) + Ord(VarIsNull(Null)) + Length(VarToStr(Va)));
  Stream := TMemoryStream.Create;
  try
    Stream.WriteBuffer(Result, SizeOf(Result));
    Stream.Position := 0;
    Stream.ReadBuffer(Total, SizeOf(Total));
    Inc(Result, Integer(Stream.Size) + Total - Total);
  finally
    Stream.Free;
  end;
  Guid := TGUID.NewGuid;
  Inc(Result, GUIDToString(Guid).Length + TPath.GetFileName('c:\a\b.txt').Length + ExtractFileExt('x.pas').Length);
  Total := 0;
  Proc := procedure(N: Integer)
    begin
      Inc(Total, N);
    end;
  Fn := function(N: Integer): Integer
    begin
      Result := N * 2;
    end;
  Proc(Fn(2));
  TThread.Synchronize(nil,
    procedure
    begin
      Inc(Total);
    end);
  Inc(Result, Total + TInterlocked.Increment(Total) + Integer(TThread.GetTickCount and 0));
end;

function RunRtl: Integer;
begin
  Result := Strings + Collections + Errors + RttiAndMisc;
end;

end.
