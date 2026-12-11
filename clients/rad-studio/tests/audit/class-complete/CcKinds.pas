unit CcKinds;

// Class completion over one declaration at a time: a case types a member
// declaration at a marker, and the answer must be the one body dcc accepts
// for it. The unit compiles as it is on disk.

interface

type
  TColor = (clRed, clGreen, clBlue);
  TColors = set of TColor;
  TNotify = procedure(Sender: TObject) of object;
  TFunc<T> = reference to function: T;
  TProc<T> = reference to procedure(A: T);
  TPair<K, V> = record
    Key: K;
    Value: V;
  end;

  MarkAttribute = class(TCustomAttribute)
  end;

  TMsg = record
    Msg: Cardinal;
    WParam: NativeInt;
    LParam: NativeInt;
    Result: NativeInt;
  end;

  TBase = class
  public
    procedure Draw; virtual;
    function Area: Integer; virtual;
    procedure Paint; dynamic;
    procedure Hide(A: Integer);
  end;

  TKinds = class(TBase)
  private
    FCount: Integer;
  public
    {@m}procedure Middle;
  end;

  TRec = record
    Value: Integer;
    {@r}procedure Middle;
  end;

  TManaged = record
    Value: Integer;
    {@mr}procedure Middle;
  end;

  TOldObject = object
    Value: Integer;
    {@o}procedure Middle;
  end;

  TKindsHelper = class helper for TKinds
    {@ch}procedure HelpMiddle;
  end;

  TRecHelper = record helper for TRec
    {@rh}procedure HelpMiddle;
  end;

  TIntHelper = record helper for Integer
    {@ih}procedure HelpMiddle;
  end;

  TVariantRec = record
    {@vr}procedure Middle;
    case Kind: Integer of
      0: (I: Integer);
      1: (D: Double);
  end;

implementation

{ TBase }

function TBase.Area: Integer;
begin
  Result := 0;
end;

procedure TBase.Draw;
begin
end;

procedure TBase.Hide(A: Integer);
begin
end;

procedure TBase.Paint;
begin
end;

{ TKinds }

procedure TKinds.Middle;
begin
  FCount := 1;
end;

{ TRec }

procedure TRec.Middle;
begin
end;

{ TManaged }

procedure TManaged.Middle;
begin
end;

{ TOldObject }

procedure TOldObject.Middle;
begin
end;

{ TKindsHelper }

procedure TKindsHelper.HelpMiddle;
begin
end;

{ TRecHelper }

procedure TRecHelper.HelpMiddle;
begin
end;

{ TIntHelper }

procedure TIntHelper.HelpMiddle;
begin
end;

{ TVariantRec }

procedure TVariantRec.Middle;
begin
end;

end.
