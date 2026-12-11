unit NavHier;
// A class tree for the hierarchy finds: an interface implemented at two
// levels, an abstract method, a `reintroduce`, a generic base, and (in
// NavHier2) classes of another unit.
interface

type
  {@h_ishape}IShape = interface
    ['{0B4C7A52-0D53-4B8B-9A51-1E3A5B0E7C01}']
    function {@h_ishape_area}Area: Integer;
    function {@h_ishape_title}Title: Integer;
  end;

  {@h_iround}IRound = interface(IShape)
    ['{0B4C7A52-0D53-4B8B-9A51-1E3A5B0E7C02}']
    function {@h_iround_radius}Radius: Integer;
  end;

  {@h_tshapebase}TShapeBase = class abstract(TInterfacedObject, IShape)
  public
    {@h_base_width}Width: Integer;
    function {@h_base_area}Area: Integer; virtual; abstract;
    function {@h_base_title}Title: Integer; virtual;
    procedure {@h_base_reset}Reset; virtual;
    procedure {@h_base_plain}Plain;
  end;

  {@h_trect}TRect = class(TShapeBase)
  public
    function {@h_rect_area}Area: Integer; override;
    procedure {@h_rect_reset}Reset; override;
  end;

  // Lists IShape again; Area comes from TRect, Title is its own.
  {@h_tsquare}TSquare = class(TRect, IShape)
  public
    function {@h_square_title}Title: Integer; override;
    // A new virtual slot: not an override of TShapeBase.Reset.
    procedure {@h_square_reset}Reset; reintroduce; virtual;
    // A static method of the same name: hides, overrides nothing.
    procedure {@h_square_plain}Plain;
  end;

  TRectClass = class of TRect;

  {@h_tgenbase}TGenBase<T> = class
    function {@h_gen_value}Value: T; virtual; abstract;
  end;

  {@h_tintgen}TIntGen = class(TGenBase<Integer>)
    function {@h_intgen_value}Value: Integer; override;
  end;

procedure Bump(var {@h_bump_param}AValue: Integer);
function RunHier: Int64;

implementation

uses
  NavHier2;

function TShapeBase.Title: Integer;
begin
  Result := 1;
end;

procedure TShapeBase.Reset;
begin
  {@h_asg_width_method}Width := 0;
end;

procedure TShapeBase.Plain;
begin
end;

function TRect.Area: Integer;
begin
  Result := Width * Width;
end;

procedure TRect.Reset;
begin
  inherited;
  Width := 1;
end;

function TSquare.Title: Integer;
begin
  Result := 2;
end;

procedure TSquare.Reset;
begin
  Width := 2;
end;

procedure TSquare.Plain;
begin
end;

function TIntGen.Value: Integer;
begin
  Result := 5;
end;

procedure Bump(var AValue: Integer);
begin
  {@h_asg_param}AValue := AValue + 1;
end;

function RunHier: Int64;
var
  LShape: TShapeBase;
  {@h_lrect}LRect: {@h_trect_var}TRect;
  LSquare: TSquare;
  LTiny: TTiny;
  LClass: TRectClass;
  LIntf: IShape;
  {@h_ltotal}LTotal: Integer;
begin
  {@h_asg_total_direct}LTotal := 0;
  {@h_asg_lrect}LRect := {@h_create_rect}TRect.Create;
  // A descendant's creation and one through a class reference construct
  // another class or an unknown one: not TRect's rows.
  LSquare := {@h_create_square}TSquare.Create;
  LClass := TSquare;
  LShape := {@h_create_classref}LClass.Create;
  LTiny := TTiny.Create;
  LRect.{@h_asg_width_dotted}Width := 3;
  with LRect do
    {@h_asg_width_with}Width := Width + 1;
  {@h_asg_total_expr}LTotal := LTotal + LRect.Area;
  Inc({@h_inc_total}LTotal);
  Bump({@h_var_total}LTotal);
  Result := LTotal;
  for {@h_asg_total_for}LTotal := 1 to 2 do
    Result := Result + LTotal;
  // TTiny.Reset overrides TSquare's reintroduced slot: through a TRect
  // variable TRect.Reset still runs (Width = 1), through TSquare TTiny's.
  LRect.Free;
  LRect := LTiny;
  LRect.Reset;
  Result := Result * 10 + LTiny.Width;
  LSquare.Reset;
  Result := Result * 10 + LSquare.Width;
  TSquare(LTiny).Reset;
  Result := Result * 10 + LTiny.Width;
  LIntf := TCircle.Create;
  Result := Result * 100 + LIntf.Area + LIntf.Title;
  LIntf := nil;
  LShape.Free;
  LSquare.Free;
  LTiny.Free;
end;

end.
