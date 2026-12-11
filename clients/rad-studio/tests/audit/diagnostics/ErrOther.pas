unit ErrOther;

interface

type
  TOther = class
  private
    FHidden: Integer;
  strict private
    FStrict: Integer;
  protected
    FProt: Integer;
    procedure ProtProc;
  strict protected
    procedure StrictProt;
  public
    Pub: Integer;
    function Sum: Integer;
  end;

function OtherTwice(A: Integer): Integer;
{@oi}

implementation

procedure TOther.ProtProc;
begin
  FHidden := 1;
  FStrict := 2;
end;

procedure TOther.StrictProt;
begin
  FProt := 3;
end;

function TOther.Sum: Integer;
begin
  ProtProc;
  StrictProt;
  Result := FHidden + FStrict + FProt + Pub;
end;

function OtherTwice(A: Integer): Integer;
begin
  Result := A * 2;
end;

end.
