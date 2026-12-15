unit NavShadow;
// Shadowing: local vs field vs global vs unit-qualified, two units with
// the same name (the later in `uses` wins), `with`, nested routines.
interface

uses
  {@u_unit_nava.uses}NavA, NavB;

var
  {@d_gvalue}Value: Integer = 1;

type
  TWithRec = record
    {@d_wvalue}Value: Integer;
    {@d_wother}Other: Integer;
  end;

  TShadow = class
    {@d_fvalue}Value: Integer;
    {@d_fcount}Count: Integer;
    function UseField: Integer;
    function UseParam({@d_pcount_intf}Count: Integer): Integer;
    function UseLocal: Integer;
    function UseWith: Integer;
    function UseUnits: Integer;
  end;

function RunShadow: Integer;

implementation

function TShadow.UseField: Integer;
begin
  // The field hides the unit's variable; the qualified name reaches it.
  {@u_fvalue.bare}Value := 2;
  Result := {@x_self}Self.{@u_fvalue.afterself}Value * 10 + NavShadow.{@u_gvalue.qualified}Value;
end;

function TShadow.UseParam({@d_pcount}Count: Integer): Integer;
begin
  // The parameter hides the field of the same name.
  Result := {@u_pcount.bare}Count * 10 + Self.{@u_fcount.self}Count;
end;

function TShadow.UseLocal: Integer;
var
  {@d_lvalue}Value: Integer;

  function Nested: Integer;
  var
    {@d_ncount}Count: Integer;
  begin
    {@u_ncount.nested}Count := 3;
    // The outer routine's local, captured.
    Result := {@u_lvalue.nested}Value * 10 + Count;
  end;

begin
  {@u_lvalue.bare}Value := 4;
  Result := {@x_nested_call}Nested * 10 + {@u_fcount.inlocal}Count;
end;

function TShadow.UseWith: Integer;
var
  {@d_lother}Other: Integer;
  {@d_lthird}Third: Integer;
  LRec: TWithRec;
begin
  Other := 5;
  with LRec do
  begin
    // A member of the with-expression beats the field of Self and the local.
    {@u_wvalue.with}Value := 6;
    {@u_wother.with}Other := 7;
    {@u_lthird.with}Third := 8;
    {@u_fcount.with}Count := 9;
  end;
  Result := {@u_lother.afterwith}Other * 1000 + LRec.{@u_wother.dotted}Other * 100 + Third * 10 + Count;
end;

function TShadow.UseUnits: Integer;
begin
  // NavB is later in `uses`: the bare names are NavB's.
  Result := {@u_b_shared.bare}Shared + {@u_b_same.bare}Same;
  Result := Result * 1000 + {@u_unit_nava.qual}NavA.{@u_a_shared.qual}Shared + NavA.{@u_a_same.qual}Same;
  Result := Result + {@u_a_onlya.bare}OnlyA;
end;

function RunShadow: Integer;
var
  LObj: TShadow;
  {@d_loopi}I: Integer;
begin
  LObj := TShadow.Create;
  LObj.Count := 1;
  Result := LObj.UseField;
  Result := Result * 100 + LObj.UseParam(3);
  Result := Result * 1000 + LObj.UseLocal;
  for {@u_loopi.for}I := 1 to 2 do
    Result := Result + {@u_loopi.body}I - I;
  Result := Result + LObj.UseWith - 5789;
  Result := Result + LObj.UseUnits - 220211;
  LObj.Free;
end;

end.
