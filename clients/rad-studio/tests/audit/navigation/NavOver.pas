unit {@d_unit_navover}NavOver;
// Overloads: by arity, by type, with a default, and a parameterless one
// used as a bare name.
interface

function {@d_pick_int}Pick(A: Integer): Integer; overload;
function {@d_pick_str}Pick(const A: string): Integer; overload;
function {@d_pick_two}Pick(A, B: Integer): Integer; overload;
function {@d_pick_def}Pick(A: Double; B: Integer = 7): Integer; overload;

function {@d_bare0}Bare: Integer; overload;
function {@d_bare1}Bare(A: Integer): Integer; overload;

procedure {@d_fwdonly}ForwardOnly;

type
  {@stale_top}TOverBase = class
    function {@d_ob_int}Take(A: Integer): Integer; overload; virtual;
    function {@d_ob_str}Take(const A: string): Integer; overload;
  end;

  TOverChild = class(TOverBase)
    function {@d_oc_dbl}Take(A: Double): Integer; overload;
    function {@d_oc_int}Take(A: Integer): Integer; overload; override;
  end;

function RunOver: Int64;

implementation

function {@i_pick_int}Pick(A: Integer): Integer;
begin
  {@b_pick_int}Result := 1;
end;

function {@i_pick_str}Pick(const A: string): Integer;
begin
  {@b_pick_str}Result := 2;
end;

function {@i_pick_two}Pick(A, B: Integer): Integer;
begin
  {@b_pick_two}Result := 3;
end;

function {@i_pick_def}Pick(A: Double; B: Integer = 7): Integer;
begin
  {@b_pick_def}Result := 4;
end;

function {@i_bare0}Bare: Integer;
begin
  {@b_bare0}Result := 5;
end;

function {@i_bare1}Bare(A: Integer): Integer;
begin
  {@b_bare1}Result := 6;
end;

procedure {@i_fwdonly}ForwardOnly;
begin
  {@b_fwdonly}Pick(0);
end;

procedure {@d_implfwd}ImplForward(A: Integer); forward;

procedure {@d_noforward}NoForward;
begin
  {@b_noforward}if Bare = 0 then
    {@u_implfwd.call}ImplForward(1);
end;

procedure {@i_implfwd}ImplForward(A: Integer);
begin
  {@b_implfwd}Pick(0);
  if Bare = 0 then
    {@u_noforward.call}NoForward;
end;

function TOverBase.{@i_ob_int}Take(A: Integer): Integer;
begin
  {@b_ob_int}Result := 10;
end;

function TOverBase.{@i_ob_str}Take(const A: string): Integer;
begin
  {@b_ob_str}Result := 11;
end;

function TOverChild.{@i_oc_dbl}Take(A: Double): Integer;
begin
  {@b_oc_dbl}Result := 12;
end;

function TOverChild.{@i_oc_int}Take(A: Integer): Integer;
begin
  {@b_oc_int}Result := 13;
end;

// RunOver's result spells which overloads ran: dcc's binding, checked by
// running NavApp (see the expected line in NavApp.dpr).
function RunOver: Int64;
var
  LArr: array[0..9] of Integer;
  LChild: TOverChild;
  LBase: TOverBase;
begin
  LArr[5] := 0;
  Result := {@u_pick_int.call}Pick(1);
  Result := Result * 10 + {@u_pick_str.call}Pick('s');
  Result := Result * 10 + {@u_pick_two.call}Pick(1, 2);
  Result := Result * 10 + {@u_pick_def.onearg}Pick(1.5);
  Result := Result * 10 + {@u_pick_def.twoargs}Pick(1.5, 2);
  if {@u_bare0.if}Bare = 5 then
    Result := Result * 10 + 5;
  case {@u_bare0.case}Bare of
    5: Result := Result * 10 + 5;
  end;
  Result := Result + LArr[{@u_bare0.index}Bare];
  Result := Result * 10 + {@u_bare1.call}Bare(1);
  LChild := TOverChild.Create;
  LBase := LChild;
  // 13: the child's own Integer overload; 12: its Double one; 11: the
  // ancestor's string overload, seen through the child's `overload`.
  Result := Result * 100 + LChild.{@u_oc_int.call}Take(1);
  Result := Result * 100 + LChild.{@u_oc_dbl.call}Take(1.5);
  Result := Result * 100 + LChild.{@u_ob_str.viachild}Take('s');
  // Statically the ancestor's virtual; the override runs.
  Result := Result + LBase.{@u_ob_int.viabase}Take(1) - 13;
  LChild.Free;
end;

end.
