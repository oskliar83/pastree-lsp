unit ValidClasses;

interface

{$M+}
type
  TAnimal = class;

  TKeeper = class
  private
    FAnimal: TAnimal;
  public
    property Animal: TAnimal read FAnimal write FAnimal;
  end;

  TNoteAttribute = class(TCustomAttribute)
  private
    FText: string;
  public
    constructor Create(const AText: string);
    property Text: string read FText;
  end;

  [TNote('an animal')]
  TAnimal = class abstract
  strict private
    FName: string;
    class var FCount: Integer;
    class constructor Create;
    class destructor Destroy;
  strict protected
    function GetSound: string; virtual; abstract;
  protected
    procedure Renamed; virtual;
  public
    constructor Create(const AName: string); virtual;
    destructor Destroy; override;
    function Speak: string; overload;
    function Speak(Times: Integer): string; overload;
    function Describe(const Prefix: string = 'I am '; Loud: Boolean = False): string; virtual;
    class function Count: Integer; static;
    class property Total: Integer read FCount;
    property Name: string read FName;
  published
    [TNote('sound')]
    property Sound: string read GetSound;
  end;

  TAnimalClass = class of TAnimal;

  TDog = class(TAnimal)
  strict protected
    function GetSound: string; override;
  public
    function Describe(const Prefix: string = 'I am '; Loud: Boolean = False): string; override;
    procedure Fetch; dynamic;
  end;

  TPuppy = class sealed(TDog)
  public
    constructor Create(const AName: string); override;
    procedure Fetch; override;
    function Describe(const Prefix: string = 'I am '; Loud: Boolean = False): string; override; final;
  end;

  IReader = interface
    ['{0B9C6F60-6C0B-4E0F-8E88-000000000001}']
    function Read: Integer;
    function GetPos: Integer;
    property Pos: Integer read GetPos;
  end;

  IWriter = interface
    ['{0B9C6F60-6C0B-4E0F-8E88-000000000002}']
    procedure Write(Value: Integer);
    function Read: Integer;
  end;

  TStream2 = class(TInterfacedObject, IReader, IWriter)
  private
    FValue, FPos: Integer;
    function IReader.Read = ReaderRead;
    function IWriter.Read = WriterRead;
    function ReaderRead: Integer;
    function WriterRead: Integer;
    function GetPos: Integer;
  public
    procedure Write(Value: Integer);
  end;

  TReaderImpl = class
  public
    function Read: Integer;
    function GetPos: Integer;
  end;

  TDelegating = class(TInterfacedObject, IReader)
  private
    FImpl: TReaderImpl;
    function GetImpl: TReaderImpl;
  public
    constructor Create;
    destructor Destroy; override;
    property Impl: TReaderImpl read GetImpl implements IReader;
  end;

  TMsg = record
    Msg: Cardinal;
    WParam, LParam, Result: NativeInt;
  end;

  TWindowish = class
  private
    FHits: Integer;
    procedure WMUser(var Message: TMsg); message $0400;
  public
    procedure DefaultHandler(var Message); override;
    function Hits: Integer;
  end;

  TCounter = class
  private
    FValues: array[0..3] of Integer;
    function GetValue(Index: Integer): Integer;
    procedure SetValue(Index: Integer; Value: Integer);
    function GetFirst(Index: Integer): Integer;
  public
    property Values[Index: Integer]: Integer read GetValue write SetValue; default;
    property First: Integer index 0 read GetFirst;
    property Second: Integer index 1 read GetFirst;
  end;

function RunClasses: Integer;

implementation

constructor TNoteAttribute.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
end;

class constructor TAnimal.Create;
begin
  FCount := 0;
end;

class destructor TAnimal.Destroy;
begin
  FCount := 0;
end;

constructor TAnimal.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
  Inc(FCount);
  Renamed;
end;

destructor TAnimal.Destroy;
begin
  Dec(FCount);
  inherited;
end;

procedure TAnimal.Renamed;
begin
end;

function TAnimal.Speak: string;
begin
  Result := GetSound;
end;

function TAnimal.Speak(Times: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Times do
    Result := Result + Speak;
end;

function TAnimal.Describe(const Prefix: string; Loud: Boolean): string;
begin
  Result := Prefix + FName;
  if Loud then
    Result := Result + '!';
end;

class function TAnimal.Count: Integer;
begin
  Result := FCount;
end;

function TDog.GetSound: string;
begin
  Result := 'woof';
end;

function TDog.Describe(const Prefix: string; Loud: Boolean): string;
begin
  Result := inherited Describe(Prefix, Loud) + ' (dog)';
end;

procedure TDog.Fetch;
begin
end;

constructor TPuppy.Create(const AName: string);
begin
  inherited Create(AName + ' jr');
end;

procedure TPuppy.Fetch;
begin
  inherited;
  inherited Fetch;
end;

function TPuppy.Describe(const Prefix: string; Loud: Boolean): string;
begin
  Result := inherited;
end;

function TStream2.ReaderRead: Integer;
begin
  Inc(FPos);
  Result := FValue;
end;

function TStream2.WriterRead: Integer;
begin
  Result := -FValue;
end;

function TStream2.GetPos: Integer;
begin
  Result := FPos;
end;

procedure TStream2.Write(Value: Integer);
begin
  FValue := Value;
end;

function TReaderImpl.Read: Integer;
begin
  Result := 11;
end;

function TReaderImpl.GetPos: Integer;
begin
  Result := 1;
end;

constructor TDelegating.Create;
begin
  inherited Create;
  FImpl := TReaderImpl.Create;
end;

destructor TDelegating.Destroy;
begin
  FImpl.Free;
  inherited Destroy;
end;

function TDelegating.GetImpl: TReaderImpl;
begin
  Result := FImpl;
end;

procedure TWindowish.WMUser(var Message: TMsg);
begin
  Inc(FHits);
  Message.Result := 1;
  inherited;
end;

procedure TWindowish.DefaultHandler(var Message);
begin
  Inc(FHits, 10);
end;

function TWindowish.Hits: Integer;
begin
  Result := FHits;
end;

function TCounter.GetValue(Index: Integer): Integer;
begin
  Result := FValues[Index];
end;

procedure TCounter.SetValue(Index: Integer; Value: Integer);
begin
  FValues[Index] := Value;
end;

function TCounter.GetFirst(Index: Integer): Integer;
begin
  Result := FValues[Index];
end;

function RunClasses: Integer;
var
  A: TAnimal;
  Cls: TAnimalClass;
  K: TKeeper;
  S: TStream2;
  R: IReader;
  W: IWriter;
  D: IReader;
  Win: TWindowish;
  M: TMsg;
  C: TCounter;
  Unk: IInterface;
begin
  Result := 0;
  Cls := TPuppy;
  A := Cls.Create('Rex');
  K := TKeeper.Create;
  try
    K.Animal := A;
    Inc(Result, Length(K.Animal.Speak(2)) + Length(A.Describe) + Length(A.Describe('It is ', True)));
    Inc(Result, TAnimal.Count + TAnimal.Total + Length(A.Sound) + Length(A.Name));
    if A is TDog then
      TDog(A).Fetch;
    if A is not TPuppy then
      Inc(Result, 100);
    (A as TDog).Fetch;
  finally
    K.Free;
    A.Free;
  end;
  S := TStream2.Create;
  R := S;
  W := S;
  W.Write(5);
  Inc(Result, R.Read + W.Read + R.Pos);
  if R.QueryInterface(IWriter, W) = 0 then
    Inc(Result);
  Unk := R;
  if Unk <> nil then
    Inc(Result);
  D := TDelegating.Create;
  Inc(Result, D.Read + D.Pos);
  Win := TWindowish.Create;
  try
    M.Msg := $0400;
    M.Result := 0;
    Win.Dispatch(M);
    Inc(Result, Win.Hits + Integer(M.Result));
  finally
    Win.Free;
  end;
  C := TCounter.Create;
  try
    C[0] := 3;
    C.Values[1] := 4;
    Inc(Result, C.First + C.Second + C[1]);
  finally
    C.Free;
  end;
end;

end.
