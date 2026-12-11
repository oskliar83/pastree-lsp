unit NavTricky;
// Bindings that take a second look: overloads picked by argument type,
// overloads spread over two units, two helpers for one class, a method of
// the with-object against one of Self, a function's own name, procedural
// values, class and record members.
interface

uses
  NavOver;

type
  TKind = (kdOne, kdTwo);

  TTrickBase = class
    function {@d_tb_hide}Hide(A: Integer): Integer;
    function {@d_tb_shared}Shared: Integer;
    function {@d_tb_virt}Virt: Integer; virtual;
  end;

  // Hide has no `overload`: it hides the ancestor's, same signature or not.
  TTrickChild = class(TTrickBase)
    function {@d_tc_hide}Hide(A: Integer): Integer;
    function {@d_tc_virt}Virt: Integer; override;
    function ViaWith(AOther: TTrickBase): Integer;
    function ViaInherited: Integer;
    class function {@d_tc_make}Make: TTrickChild; static;
    class var {@d_tc_total}Total: Integer;
    class property {@d_tc_count}Count: Integer read {@u_tc_total.classprop}Total;
  end;

  TFirstHelper = class helper for TTrickBase
    function {@d_h1_extra}Extra: Integer;
    function {@d_h1_only}OnlyFirst: Integer;
  end;

  // The later helper in scope is the one in force - alone: OnlyFirst is
  // no longer reachable through a TTrickBase once this one is declared.
  TSecondHelper = class helper for TTrickBase
    function {@d_h2_extra}Extra: Integer;
  end;

  TRec = record
    {@d_rec_value}Value: Integer;
    constructor {@d_rec_create}Create(AValue: Integer);
    function {@d_rec_twice}Twice: Integer;
    class function {@d_rec_zero}Zero: TRec; static;
    class operator {@d_rec_implicit}Implicit(const A: TRec): Integer;
  end;

  IBaseIntf = interface
    ['{5E0C3F5C-2B8E-4B0B-9C4E-7A5B3C2D1E01}']
    function {@d_ibase_ping}Ping: Integer;
    function {@d_ibase_getlevel}GetLevel: Integer;
    property {@d_ibase_level}Level: Integer read {@u_ibase_getlevel.propread}GetLevel;
  end;

  IChildIntf = interface(IBaseIntf)
    ['{5E0C3F5C-2B8E-4B0B-9C4E-7A5B3C2D1E02}']
    function {@d_ichild_pong}Pong: Integer;
  end;

  TIntfImpl = class(TInterfacedObject, IBaseIntf, IChildIntf)
    function {@d_impl_ping}Ping: Integer;
    function {@d_impl_getlevel}GetLevel: Integer;
    function {@d_impl_pong}Pong: Integer;
  end;

  TIntFunc = function(A: Integer): Integer;
  TStrFunc = function(const A: string): Integer;

// More overloads of NavOver.Pick, in this unit: the two sets are one.
function {@d_pick_kind}Pick(A: TKind): Integer; overload;
function {@d_pick_char}Pick(A: Char): Integer; overload;

function {@d_sel_int}Sel(A: Integer): Integer; overload;
function {@d_sel_int64}Sel(A: Int64): Integer; overload;
function {@d_sel_dbl}Sel(A: Double): Integer; overload;
function {@d_sel_ptr}Sel(A: Pointer): Integer; overload;
function {@d_sel_obj}Sel(A: TTrickBase): Integer; overload;
function {@d_sel_var}Sel(var A: Byte): Integer; overload;

function RunTricky: Int64;
function RunSel: Int64;

implementation

function TTrickBase.Hide(A: Integer): Integer;
begin
  Result := 1;
end;

function TTrickBase.Shared: Integer;
begin
  Result := 2;
end;

function TTrickBase.Virt: Integer;
begin
  Result := 3;
end;

function TTrickChild.Hide(A: Integer): Integer;
begin
  Result := 4;
end;

function TTrickChild.Virt: Integer;
begin
  Result := 5;
end;

function TTrickChild.ViaWith(AOther: TTrickBase): Integer;
begin
  with AOther do
    // AOther is a TTrickBase: its Hide, not Self's.
    Result := {@u_tb_hide.inwith}Hide(0) * 10 + {@u_tb_virt.inwith}Virt;
  Result := Result * 10 + {@u_tc_hide.afterwith}Hide(0);
end;

function TTrickChild.ViaInherited: Integer;
begin
  Result := inherited {@u_tb_hide.inherited}Hide(0) * 10 + {@u_tc_hide.self}Hide(0);
end;

class function TTrickChild.Make: TTrickChild;
begin
  Result := TTrickChild.Create;
  Inc({@u_tc_total.bare}Total);
end;

function TFirstHelper.Extra: Integer;
begin
  Result := 6;
end;

function TFirstHelper.OnlyFirst: Integer;
begin
  Result := 7;
end;

function TSecondHelper.Extra: Integer;
begin
  Result := 8;
end;

constructor TRec.Create(AValue: Integer);
begin
  {@u_rec_value.inctor}Value := AValue;
end;

function TRec.Twice: Integer;
begin
  Result := Value * 2;
end;

class function TRec.Zero: TRec;
begin
  Result.Value := 0;
end;

class operator TRec.Implicit(const A: TRec): Integer;
begin
  Result := A.Value;
end;

function TIntfImpl.Ping: Integer;
begin
  Result := 1;
end;

function TIntfImpl.GetLevel: Integer;
begin
  Result := 2;
end;

function TIntfImpl.Pong: Integer;
begin
  Result := 3;
end;

function Pick(A: TKind): Integer;
begin
  Result := 7;
end;

function Pick(A: Char): Integer;
begin
  Result := 8;
end;

function Sel(A: Integer): Integer;
begin
  Result := 1;
end;

function Sel(A: Int64): Integer;
begin
  Result := 2;
end;

function Sel(A: Double): Integer;
begin
  Result := 3;
end;

function Sel(A: Pointer): Integer;
begin
  Result := 4;
end;

function Sel(A: TTrickBase): Integer;
begin
  Result := 5;
end;

function Sel(var A: Byte): Integer;
begin
  Result := 6;
end;

// A function's own name: with parentheses a recursive call, on the left
// of := the result.
function {@d_selfname}Count(A: Integer): Integer;
begin
  if A > 0 then
    Result := {@u_selfname.recursive}Count(A - 1) + 1
  else
    {@u_selfname.asresult}Count := 0;
end;

function ViaProcValue: Integer;
var
  LInt: TIntFunc;
  LStr: TStrFunc;
begin
  // An overloaded name as a procedural value: the type of the target picks.
  LInt := {@u_pick_int.procvalue}Pick;
  LStr := {@u_pick_str.procvalue}Pick;
  Result := LInt(0) * 10 + LStr('');
end;

function RunTricky: Int64;
var
  LChild: TTrickChild;
  LBase: TTrickBase;
  LRec: TRec;
  LIntf: IChildIntf;
  LNum: Integer;
begin
  LChild := TTrickChild.{@u_tc_make.call}Make;
  LBase := LChild;
  // Statically bound by the variable's type.
  Result := LChild.{@u_tc_hide.viachild}Hide(0) * 10 + LBase.{@u_tb_hide.viabase}Hide(0);
  Result := Result * 10 + LChild.{@u_tb_shared.viachild}Shared;
  Result := Result * 1000 + LChild.ViaWith(LBase);
  Result := Result * 100 + LChild.ViaInherited;
  // The second helper, for the base and for its descendant alike.
  Result := Result * 10 + LBase.{@u_h2_extra.viabase}Extra;
  Result := Result * 10 + LChild.{@u_h2_extra.viachild}Extra;
  Result := Result * 10 + TTrickChild.{@u_tc_count.viaclass}Count + LChild.{@u_tc_total.viainstance}Total - 2;
  // Overloads of two units, picked by the argument's type.
  Result := Result * 10 + {@u_pick_kind.enum}Pick(kdTwo);
  Result := Result * 10 + {@u_pick_char.char}Pick('c');
  Result := Result * 10 + {@u_pick_str.twochars}Pick('cc');
  Result := Result * 10 + {@u_pick_int.fromtricky}Pick(1);
  // Record members.
  LRec := TRec.{@u_rec_create.call}Create(2);
  LNum := LRec;
  Result := Result * 10 + LRec.{@u_rec_twice.call}Twice + TRec.{@u_rec_zero.call}Zero.{@u_rec_value.chained}Value + LNum - 2;
  // A parent interface's members through the child interface.
  LIntf := TIntfImpl.Create;
  Result := Result * 10 + LIntf.{@u_ibase_ping.viachild}Ping + LIntf.{@u_ichild_pong.call}Pong + LIntf.{@u_ibase_level.viachild}Level - 2;
  LIntf := nil;
  LChild.Free;
end;

function RunSel: Int64;
var
  LChild: TTrickChild;
  LByte: Byte;
  LInt64: Int64;
  LObj: TTrickBase;
  LNum: Integer;
begin
  LChild := TTrickChild.Create;
  LByte := 1;
  LInt64 := 1;
  LObj := nil;
  LNum := 1;
  Result := {@u_sel_int.variable}Sel(LNum);
  Result := Result * 10 + {@u_sel_int64.variable}Sel(LInt64);
  Result := Result * 10 + {@u_sel_dbl.literal}Sel(1.5);
  Result := Result * 10 + {@u_sel_ptr.nil}Sel(nil);
  Result := Result * 10 + {@u_sel_obj.variable}Sel(LObj);
  Result := Result * 10 + {@u_sel_var.byte}Sel(LByte);
  Result := Result * 10 + {@u_sel_int.literal}Sel(1);
  Result := Result * 10 + {@u_sel_int64.bigliteral}Sel(5000000000);
  Result := Result * 10 + {@u_sel_ptr.address}Sel(@LNum);
  Result := Result * 10 + {@u_sel_obj.child}Sel(LChild);
  Result := Result * 10 + {@u_selfname.call}Count(3);
  Result := Result * 100 + ViaProcValue;
  LChild.Free;
end;

end.
