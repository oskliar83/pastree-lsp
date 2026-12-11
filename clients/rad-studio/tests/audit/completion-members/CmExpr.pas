unit CmExpr;

// The shapes an expression before the dot takes, and the places a member
// list is asked in.

interface

uses
  CmKinds, Cm.Dotted.Lib{@uses};

type
{$SCOPEDENUMS ON}
  TMode = (Fast, Slow);
{$SCOPEDENUMS OFF}
  TPlainMode = (pmOne, pmTwo);
  TPlainModes = set of TPlainMode;

  EMyError = class
  public
    Code: Integer;
  end;

  TNotify = procedure(Sender: TObject) of object;
  TFactory = reference to function: TShape;

  THolder = class
  private
    FCount: Integer;
  public
    Child: THolder;
    Shape: TShape;
    Named: INamed;
    Shapes: array of TShape;
    Grid: array[0..1, 0..1] of TShape;
    Pt: TPoint3;
    OnDone: TNotify;
    function GetShape: TShape;
    function GetHolder(Index: Integer): THolder;
    function Amount(Extra: Integer): Integer;
    procedure Take(AShape: TShape);
    procedure Run;
    property Count: Integer read FCount write FCount;
    property Intf: INamed read Named;
  end;

const
  ExprConst = 3;

var
  GHolder: THolder;

function MakeHolder: THolder;

implementation

type
  TImplOnly = class
  public
    Mark: Integer;
  end;

var
  GImplVar: TImplOnly;

{@decl}
function MakeHolder: THolder;
begin
  Result := GHolder;
end;

function THolder.GetShape: TShape;
begin
  Result := Shape;
end;

function THolder.GetHolder(Index: Integer): THolder;
begin
  Result := Child;
end;

function THolder.Amount(Extra: Integer): Integer;
begin
  Result := FCount + Extra;
end;

procedure THolder.Take(AShape: TShape);
begin
end;

procedure THolder.Run;
var
  L: THolder;
  Fac: TFactory;
  I: Integer;
  Flag: Boolean;
  Mode: TMode;
  Plain: TPlainMode;
  Modes: TPlainModes;
  Proc: TNotify;
  S: string;
  D: Double;
begin
  L := Self;
  Fac := nil;
  I := 0;
  Flag := False;
  Mode := TMode.Fast;
  Plain := pmOne;
  Modes := [];
  Proc := nil;
  S := '';
  D := 0;
  {@run}
  with L do
  begin
    {@with}
  end;
  try
    I := 1;
  except
    on E: EMyError do
    begin
      {@exc}
    end;
  end;
  for var Item in Shapes do
  begin
    {@forin}
  end;
  var Inl := TCircle.Create;
  {@inline}
  var Anon := function: THolder
    begin
      Result := nil;
      {@inanon}
    end;
  {@afteranon}
{$IFDEF CM_NEVER_DEFINED}
  {@inactive}
{$ENDIF}
  // comment {@linecomment}
  S := 'text';
  I := 1;
end;

end.
// Text after the final end is not compiled. {@afterend}
