unit NavHier2;
// Descendants declared in another unit than their ancestors.
interface

uses
  NavHier;

type
  {@h_tcircle}TCircle = class(TShapeBase, IRound)
  public
    function {@h_circle_area}Area: Integer; override;
    function {@h_circle_radius}Radius: Integer;
  end;

  {@h_ttiny}TTiny = class(TSquare)
  public
    procedure {@h_tiny_reset}Reset; override;
  end;

implementation

function TCircle.Area: Integer;
begin
  Result := 30;
end;

function TCircle.Radius: Integer;
begin
  Result := 3;
end;

procedure TTiny.Reset;
begin
  Width := 7;
end;

end.
