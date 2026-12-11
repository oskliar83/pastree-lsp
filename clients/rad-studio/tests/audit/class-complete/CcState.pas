unit CcState;

// Class completion against what the implementation section already holds:
// bodies spelled differently from their declarations, bodies out of order,
// part of an overload set, bodies between conditionals and in regions, nested
// routines, and bodies with no declaration (the reverse direction).

interface

type
  TInt = Integer;

  // Every body below spells its header differently from the declaration;
  // dcc takes each for the body of that declaration.
  TSpell = class
  public
    procedure Alpha(const A: string; B: Integer = 5);
    procedure Epsilon(A: Integer);
    procedure Eta(A: Integer; B: Integer);
    PROCEDURE Theta;
    procedure Iota(const A: array of Integer);
    function Kappa: string;
    procedure Lambda(var A: Integer; out B: string);
    {@spell}procedure Tail;
  end;

  // The body names the parameter's type with its unit: System.Integer.
  TSpellQualified = class
  public
    {@spellq}procedure Beta(A: Integer);
  end;

  // The body leaves the parameter list out, which dcc allows.
  TSpellOmitted = class
  public
    {@spello}procedure Gamma(const A: string);
  end;

  // The body names the same types through an alias (TInt = Integer).
  TSpellAlias = class
  public
    {@spella}function Delta(A: TInt): Integer;
  end;

  // Blanks inside a generic type, a default repeated in the body, a comment
  // inside the body's list.
  TSpellSpaced = class
  public
    procedure Mu(const A: TArray<Integer>);
    procedure Nu(A: Integer = 5);
    procedure Xi(A: Integer; B: string);
    {@spells}procedure Tail;
  end;

  // Declared Zulu, Mike, Bravo; implemented in that order.
  TOrder = class
  public
    {@o0}procedure Zulu;
    {@o1}procedure Mike;
    {@o2}procedure Bravo;
    {@o3}
  end;

  // Declared One, Two, Three; implemented Three, One, Two.
  TShuffled = class
  public
    procedure One;
    procedure Two;
    procedure Three;
    {@shuffled}
  end;

  TOver = class
  public
    procedure Put(A: Integer); overload;
    {@over}procedure Tail;
  end;

  TCond = class
  public
    procedure Able;
    procedure Trace;
    {$IFDEF ALT}
    procedure OnlyAlt;
    {$ENDIF}
    {@cond}procedure Zed;
  end;

  TNest = class
  public
    procedure Host;
    {@nest}procedure Tail;
  end;

  TOrph = class
  private
    FValue: Integer;
  public
    procedure Known;
  end;

  TOrphNoPrivate = class
  public
    procedure Known;
  end;

  TOrphBare = class
    procedure Known;
  end;

  TOrphRec = record
    Value: Integer;
    procedure Known;
  end;

  TOrphBox<T> = class
  private
    FItem: T;
  public
    procedure Known;
  end;

  TOrphOuter = class
  public
    type
      TOrphInner = class
      private
        FDeep: Integer;
      public
        procedure Known;
      end;
  end;

implementation

{ TSpell }

procedure TSpell.Alpha(const a: String; b: integer);
begin
end;

procedure TSpell . Epsilon ( A : Integer ) ;
begin
end;

procedure TSpell.Eta(A, B: Integer);
begin
end;

procedure tspell.theta;
begin
end;

procedure TSpell.Iota(const A: array   of   Integer);
begin
end;

function TSpell.Kappa;
begin
  Result := '';
end;

procedure TSpell.Lambda(var A: Integer;
  out B: string);
begin
end;

procedure TSpell.Tail;
begin
end;

{ TSpellQualified }

procedure TSpellQualified.Beta(A: System.Integer);
begin
end;

{ TSpellOmitted }

procedure TSpellOmitted.Gamma;
begin
end;

{ TSpellAlias }

function TSpellAlias.Delta(A: Integer): TInt;
begin
  Result := A;
end;

{ TSpellSpaced }

procedure TSpellSpaced.Mu(const A: TArray< Integer >);
begin
end;

procedure TSpellSpaced.Nu(A: Integer = 5);
begin
end;

procedure TSpellSpaced.Xi(A: Integer { the count }; B: string);
begin
end;

procedure TSpellSpaced.Tail;
begin
end;

{ TOrder }

procedure TOrder.Zulu;
begin
end;

procedure TOrder.Mike;
begin
end;

procedure TOrder.Bravo;
begin
end;

{ TShuffled }

procedure TShuffled.Three;
begin
end;

procedure TShuffled.One;
begin
end;

procedure TShuffled.Two;
begin
end;

{ TOver }

procedure TOver.Put(A: Integer);
begin
end;

procedure TOver.Tail;
begin
end;

{ TCond }

procedure TCond.Able;
begin
end;

{$IFDEF ALT}
procedure TCond.OnlyAlt;
begin
end;

procedure TCond.Trace;
begin
end;
{$ELSE}
procedure TCond.Trace;
begin
end;
{$ENDIF}

{$REGION 'the tail of TCond'}
procedure TCond.Zed;
begin
end;
{$ENDREGION}

{ TNest }

procedure TNest.Host;

  procedure Helper;
  begin
    {@innested}
  end;

  function Tail: Integer;
  begin
    Result := 0;
  end;

begin
  Helper;
  if Tail = 0 then
    Exit;
end;

procedure TNest.Tail;
begin
end;

{ TOrph }

procedure TOrph.Known;
begin
  FValue := 0;
end;

{ TOrphNoPrivate }

procedure TOrphNoPrivate.Known;
begin
end;

{ TOrphBare }

procedure TOrphBare.Known;
begin
end;

{ TOrphRec }

procedure TOrphRec.Known;
begin
end;

{ TOrphBox<T> }

procedure TOrphBox<T>.Known;
begin
  FItem := Default(T);
end;

{ TOrphOuter.TOrphInner }

procedure TOrphOuter.TOrphInner.Known;
begin
  FDeep := 0;
end;

{@orph}
end.
