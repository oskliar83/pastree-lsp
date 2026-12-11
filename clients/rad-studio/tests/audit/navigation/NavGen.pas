unit NavGen;
// Generics, declared here so the fixture needs System alone.
interface

type
  {@d_tbox}TBox<{@d_box_t}T> = class
  private
    {@d_box_fvalue}FValue: {@u_box_t.field}T;
  public
    type
      {@d_box_tcell}TCell = record
        {@d_cell_item}Item: {@u_box_t.nested}T;
      end;
    procedure {@d_box_put}Put(const AValue: {@u_box_t.param}T);
    function {@d_box_get}Get: {@u_box_t.result}T;
    function {@d_box_cell}Cell: TCell;
  end;

  {@d_tintbox}TIntBox = TBox<Integer>;

  {@d_tnamed}TNamed = class
    constructor {@d_named_create}Create;
    function {@d_named_id}Id: Integer; virtual;
  end;

  {@d_tkeeper}TKeeper<{@d_keeper_t}T: {@u_tnamed.constraint}TNamed, constructor> = class
    constructor {@d_keeper_create}Create;
    function {@d_keeper_make}Make: Integer;
  end;

  TTools = class
    class function {@d_tools_same}Same<{@d_same_t}T>(const A: {@u_same_t.param}T): {@u_same_t.result}T;
    class function {@d_tools_count}Count<T>(const A: array of T): Integer;
  end;

function RunGen: Int64;

implementation

procedure TBox<{@g_box_t.implheader}T>.{@i_box_put}Put(const AValue: T);
begin
  {@b_box_put}FValue := AValue;
  {@u_box_fvalue.inmethod}FValue := AValue;
end;

function TBox<T>.Get: {@g_box_t.implresult}T;
begin
  Result := FValue;
end;

function TBox<T>.Cell: TCell;
begin
  Result.{@u_cell_item.inmethod}Item := FValue;
end;

constructor TNamed.Create;
begin
end;

constructor TKeeper<T>.Create;
begin
end;

function TNamed.Id: Integer;
begin
  Result := 4;
end;

function TKeeper<{@d_keeper_timpl}T>.Make: Integer;
var
  LItem: {@u_keeper_timpl.local}T;
begin
  LItem := T.Create;
  // The constraint's member.
  Result := LItem.{@u_named_id.viaconstraint}Id;
  LItem.Free;
end;

class function TTools.Same<{@g_same_t.implheader}T>(const A: T): T;
begin
  Result := A;
end;

class function TTools.Count<T>(const A: array of T): Integer;
begin
  Result := Length(A);
end;

function RunGen: Int64;
var
  LBox: {@u_tbox.var}TBox<Integer>;
  LAlias: {@u_tintbox.var}TIntBox;
  LKeeper: TKeeper<TNamed>;
  {@d_lnamedbox}LNamedBox: TBox<TNamed>;
  LNamed: TNamed;
  LCell: TBox<Integer>.{@u_box_tcell.qualified}TCell;
begin
  LBox := {@u_tbox.ctor}TBox<Integer>.Create;
  LBox.{@u_box_put.call}Put(1);
  Result := LBox.{@u_box_get.call}Get;
  LAlias := TIntBox.Create;
  LAlias.{@u_box_put.viaalias}Put(2);
  LCell := LAlias.{@u_box_cell.call}Cell;
  Result := Result * 10 + LCell.{@u_cell_item.read}Item;
  // A generic method: explicit and inferred type arguments.
  Result := Result * 10 + TTools.{@u_tools_same.explicit}Same<Integer>(3);
  Result := Result * 10 + TTools.{@u_tools_same.inferred}Same(3);
  LKeeper := {@u_tkeeper.ctor}TKeeper<TNamed>.Create;
  Result := Result * 10 + LKeeper.{@u_keeper_make.call}Make;
  LKeeper.Free;
  // Through TBox<TNamed> the element type is TNamed: Get answers one.
  LNamedBox := TBox<TNamed>.Create;
  LNamed := {@c_tnamed.only}TNamed.{@u_named_create.call}Create;
  LNamedBox.Put(LNamed);
  Result := Result * 10 + LNamedBox.{@t_namedbox_get}Get.{@u_named_id.viabox}Id;
  LNamedBox.Free;
  LNamed.Free;
  LAlias.Free;
  LBox.Free;
end;

end.
