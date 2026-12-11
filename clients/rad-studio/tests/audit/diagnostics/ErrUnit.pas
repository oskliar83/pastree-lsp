unit ErrUnit;

interface

uses
  ErrOther;

type
  IDoer = interface
    procedure DoIt;
    procedure DoMore(A: Integer);
  end;

  TShape = class
  private
    FSide: Integer;
  strict private
    FSecret: Integer;
  strict protected
    procedure Hidden;
  protected
    procedure Changed; virtual;
  public
    constructor Create(ASide: Integer);
    function Area: Integer; virtual;
    procedure Resize(ADelta: Integer);
    class function Kind: string;
    property Side: Integer read FSide;
{@c}
  end;

  TAbstract = class
  public
    procedure Must; virtual; abstract;
  end;

  TPoint2 = record
    X, Y: Integer;
  end;

  TBox<T: class> = class
  public
    Item: T;
  end;

{@t}

const
  Limit = 10;

function Twice(A: Integer): Integer;
procedure Show(const S: string; Count: Integer);
procedure TakeVar(var A: Integer);
procedure Ovl(A: Integer); overload;
procedure Ovl(const A: string); overload;
function RunBody(Seed: Integer): Integer;
{@n}

implementation

{$I ErrInc.inc}

constructor TShape.Create(ASide: Integer);
begin
  inherited Create;
  FSide := ASide;
  FSecret := ASide;
end;

procedure TShape.Hidden;
begin
  Inc(FSecret);
end;

procedure TShape.Changed;
begin
  Hidden;
end;

function TShape.Area: Integer;
begin
  Result := FSide * FSide + FSecret;
end;

procedure TShape.Resize(ADelta: Integer);
begin
  Inc(FSide, ADelta);
  Changed;
end;

class function TShape.Kind: string;
begin
{@k}
  Result := 'shape';
end;

function Twice(A: Integer): Integer;
begin
  Result := A * 2;
end;

procedure Show(const S: string; Count: Integer);
begin
  if Count > Length(S) then
    Writeln(S);
end;

procedure TakeVar(var A: Integer);
begin
  Inc(A);
end;

procedure Ovl(A: Integer);
begin
  Show('int', A);
end;

procedure Ovl(const A: string);
begin
  Show(A, 0);
end;

{@d}

function RunBody(Seed: Integer): Integer;
var
  N: Integer;
  S: string;
  Sh: TShape;
  Ot: TOther;
  B: Boolean;
  Bt: Byte;
  Pt: TPoint2;
  Dbl: Double;
  Ch: Char;
  Arr: array[0..3] of Integer;
{@v}
begin
  N := Seed;
  S := 'text';
  B := N > 0;
  Bt := 1;
  Dbl := 1.5;
  Ch := 'c';
  Pt.X := 1;
  Pt.Y := 2;
  Arr[0] := 4;
  Sh := TShape.Create(N);
  Ot := TOther.Create;
  try
{@s}
    Sh.Resize(Bt);
    Ovl(N);
    Ovl(S);
    TakeVar(N);
    Show(S + Ch, Pt.X + Pt.Y + Arr[0] + Trunc(Dbl));
    if B then
      N := N + Sh.Area + Sh.Side + Length(TShape.Kind) + Ot.Sum + OtherTwice(Limit);
  finally
    Ot.Free;
    Sh.Free;
  end;
  Result := N + FromInclude(1);
end;

end.
