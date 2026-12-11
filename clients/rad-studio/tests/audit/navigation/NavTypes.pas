unit {@d_unit_navtypes}NavTypes;
// Types: forward classes, aliases, nested types, enums, sets, class
// references, pointers, variant and anonymous records.
interface

type
  TNode = class;   // forward: a jump goes to the full declaration below

  TNodeClass = class of {@u_tnode.classof}TNode;

  {@d_tlink}TLink = class
    {@d_link_target}Target: {@u_tnode.field}TNode;
  end;

  {@d_tnode}TNode = class
  public
    type
      {@d_tinner}TInner = class
        {@d_inner_depth}Depth: Integer;
        function {@d_inner_get}Get: Integer;
      end;
      {@d_tinnerkind}TInnerKind = (ikOne, {@d_iktwo}ikTwo);
    const
      {@d_node_limit}Limit = 3;
  public
    {@d_node_next}Next: TNode;
    {@d_node_inner}Inner: {@u_tinner.unqualified}TInner;
    constructor {@d_node_create}Create; virtual;
  end;

  {@d_tsubnode}TSubNode = class(TNode)
    constructor {@d_subnode_create}Create; override;
  end;

  {@d_tcolor}TColor = (clRed, {@d_clgreen}clGreen, clBlue);
  {@d_tcolors}TColors = set of {@u_tcolor.setof}TColor;

  {$SCOPEDENUMS ON}
  {@d_tfruit}TFruit = (Apple, {@d_fruit_pear}Pear);
  {$SCOPEDENUMS OFF}

  // A plain alias is the same type; `type TB` is a new one.
  {@d_tcoloralias}TColorAlias = {@u_tcolor.alias}TColor;
  {@d_tmeters}TMeters = type Integer;

  {@d_tpoint}TPoint = record
    {@d_point_x}X, {@d_point_y}Y: Integer;
  end;
  {@d_ppoint}PPoint = ^{@u_tpoint.pointer}TPoint;

  TShape = record
    {@d_shape_kind}Kind: Integer;
    case Integer of
      0: ({@d_shape_radius}Radius: Integer);
      1: ({@d_shape_width}Width, {@d_shape_height}Height: Integer);
  end;

  TPair = record
    {@d_pair_anon}Anon: record
      {@d_anon_left}Left: Integer;
    end;
  end;

function RunTypes: Int64;

implementation

function TNode.TInner.{@i_inner_get}Get: Integer;
begin
  {@b_inner_get}Result := {@u_inner_depth.bare}Depth + {@u_node_limit.fromnested}Limit;
end;

constructor TNode.Create;
begin
  Inner := {@u_tinner.inmethod}TInner.Create;
end;

constructor TSubNode.Create;
begin
  inherited {@u_node_create.inherited}Create;
  Next := nil;
end;

function RunTypes: Int64;
var
  LNode: {@u_tnode.var}TNode;
  LClass: TNodeClass;
  LInner: {@u_tnode.qualifier}TNode.{@u_tinner.qualified}TInner;
  LColor: {@u_tcoloralias.var}TColorAlias;
  LColors: {@u_tcolors.var}TColors;
  LFruit: TFruit;
  LMeters: {@u_tmeters.var}TMeters;
  LPoint: TPoint;
  LPtr: {@u_ppoint.var}PPoint;
  LShape: TShape;
  LPair: TPair;
  LKind: TNode.{@u_tinnerkind.qualified}TInnerKind;
begin
  LClass := {@u_tsubnode.value}TSubNode;
  // Through a class reference the constructor is the reference's class's:
  // TNode.Create (virtual - TSubNode's runs).
  LNode := LClass.{@u_node_create.viaclassref}Create;
  LInner := LNode.{@u_node_inner.read}Inner;
  LInner.{@u_inner_depth.dotted}Depth := 1;
  Result := LInner.{@u_inner_get.call}Get;
  LColor := {@u_clgreen.bare}clGreen;
  LColors := [clRed, {@u_clgreen.inset}clGreen];
  if LColor in LColors then
    Result := Result * 10 + Ord({@u_tcolor.qualifier}TColor.{@u_clgreen.qualified}clGreen);
  LFruit := {@u_tfruit.scope}TFruit.{@u_fruit_pear.scoped}Pear;
  Result := Result * 10 + Ord(LFruit);
  LMeters := 2;
  Result := Result * 10 + LMeters;
  LPoint.X := 3;
  LPoint.{@u_point_y.write}Y := 4;
  LPtr := @LPoint;
  Result := Result * 10 + LPtr^.{@u_point_x.deref}X + LPtr.{@u_point_y.autoderef}Y;
  LShape.{@u_shape_kind.write}Kind := 1;
  LShape.{@u_shape_width.write}Width := 5;
  LShape.Height := 6;
  // Radius overlays Width.
  Result := Result * 10 + LShape.{@u_shape_radius.read}Radius;
  LPair.{@u_pair_anon.read}Anon.{@u_anon_left.write}Left := 7;
  Result := Result * 10 + LPair.Anon.Left;
  // A nested enumeration's values are plain names outside the class too.
  LKind := {@u_iktwo.bare}ikTwo;
  Result := Result * 10 + Ord(LKind) + TNode.{@u_node_limit.qualified}Limit;
  LNode.Inner.Free;
  LNode.Free;
end;

end.
