unit CmVis;

// Visibility of members after a dot, inside one unit. Markers sit at
// statement level; a case types `Expr.` there.

interface

type
  TBase = class
  strict private
    FStrictPriv: Integer;
    procedure StrictPrivProc;
  private
    FPriv: Integer;
    procedure PrivProc;
  strict protected
    FStrictProt: Integer;
    procedure StrictProtProc;
  protected
    FProt: Integer;
    procedure ProtProc;
  public
    FPub: Integer;
    procedure PubProc;
    procedure SelfTest(Other: TBase);
  public type
    TInner = class
    public
      InnerField: Integer;
      procedure Poke(B: TBase);
    end;
  published
    property PubProp: Integer read FPub write FPub;
  end;

  // Another class of the same unit: private is visible, strict private is not.
  TFriend = class
  public
    procedure Touch(B: TBase);
  end;

  // A descendant in the same unit.
  TDesc = class(TBase)
  public
    DescField: Integer;
    procedure Use(B: TBase; D: TDesc);
  end;

  TRec = record
  strict private
    FRecStrict: Integer;
  private
    FRecPriv: Integer;
  public
    RecPub: Integer;
    procedure Init;
  end;

  // A helper does not see the private members of the type it helps.
  TBaseHelper = class helper for TBase
  public
    procedure HelpMe(Other: TBase);
  end;

procedure SameUnitCode(B: TBase; R: TRec);

implementation

procedure TBase.StrictPrivProc;
begin
end;

procedure TBase.PrivProc;
begin
end;

procedure TBase.StrictProtProc;
begin
end;

procedure TBase.ProtProc;
begin
end;

procedure TBase.PubProc;
begin
end;

procedure TBase.SelfTest(Other: TBase);
begin
  FStrictPriv := 0;
  {@own}
end;

procedure TBase.TInner.Poke(B: TBase);
begin
  {@nested}
end;

procedure TFriend.Touch(B: TBase);
begin
  {@friend}
end;

procedure TDesc.Use(B: TBase; D: TDesc);
begin
  {@desc}
end;

procedure TRec.Init;
begin
  FRecStrict := 0;
  {@recown}
end;

procedure TBaseHelper.HelpMe(Other: TBase);
begin
  {@helper}
end;

procedure SameUnitCode(B: TBase; R: TRec);
begin
  {@plain}
end;

end.
