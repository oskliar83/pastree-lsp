unit CmHelp;

// Class and record helpers: members merged into the helped type's list,
// helper inheritance, helpers for simple types.

interface

type
  TAnimal = class
  strict private
    FSecret: Integer;
  private
    FLegs: Integer;
  public
    procedure Walk;
  end;

  TDog = class(TAnimal)
  public
    procedure Bark;
  end;

  TAnimalHelperBase = class helper for TAnimal
  public
    procedure BaseHelp;
  end;

  // Inherits TAnimalHelperBase: both helpers' members apply.
  TAnimalHelper = class helper(TAnimalHelperBase) for TAnimal
  public
    procedure Feed;
    class procedure Census;
  end;

  TDogHelper = class helper for TDog
  public
    procedure Fetch;
  end;

  TVec = record
    X, Y: Integer;
  end;

  TVecHelper = record helper for TVec
  public
    const
      Dim = 2;
    function Sum: Integer;
  end;

  TIntHelper = record helper for Integer
  public
    function Twice: Integer;
    class function Parse(const S: string): Integer; static;
  end;

  TStrHelper = record helper for string
  public
    function Shout: string;
  end;

  TTint = (tiRed, tiGreen);

  TTintHelper = record helper for TTint
  public
    function Title: string;
  end;

  TIntArr = array of Integer;

  TIntArrHelper = record helper for TIntArr
  public
    function Count: Integer;
  end;

  TDblHelper = record helper for Double
  public
    function Half: Double;
  end;

procedure HelpHere;

implementation

procedure TAnimal.Walk;
begin
  FSecret := 0;
  FLegs := FSecret;
end;

procedure TDog.Bark;
begin
end;

procedure TAnimalHelperBase.BaseHelp;
begin
end;

procedure TAnimalHelper.Feed;
begin
  {@inhelper}
end;

class procedure TAnimalHelper.Census;
begin
end;

procedure TDogHelper.Fetch;
begin
end;

function TVecHelper.Sum: Integer;
begin
  Result := X + Y;
  {@invechelper}
end;

function TIntHelper.Twice: Integer;
begin
  Result := Self * 2;
end;

class function TIntHelper.Parse(const S: string): Integer;
begin
  Result := 0;
end;

function TStrHelper.Shout: string;
begin
  Result := Self;
end;

function TTintHelper.Title: string;
begin
  Result := '';
end;

function TIntArrHelper.Count: Integer;
begin
  Result := Length(Self);
end;

function TDblHelper.Half: Double;
begin
  Result := Self / 2;
end;

procedure HelpHere;
var
  Animal: TAnimal;
  Dog: TDog;
  Vec: TVec;
  Num: Integer;
  Small: Byte;
  Big: Int64;
  Txt: string;
  Tint: TTint;
  Arr: TIntArr;
  Dbl: Double;
  Sng: Single;
begin
  Animal := nil;
  Dog := nil;
  Num := 0;
  Small := 0;
  Big := 0;
  Txt := '';
  Tint := tiRed;
  Arr := nil;
  Dbl := 0;
  Sng := 0;
  Vec.X := 0;
  {@here}
end;

end.
