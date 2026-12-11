unit NavMisc;
// The rest: labels, resourcestrings, constants, attributes, anonymous
// methods, inline variables, conditional symbols, an include file.
interface

uses
  {@u_unit_dotted.uses}Nav.Dotted;

{@d_def_navon}{$DEFINE NAV_ON}

type
  {@d_tnoteattr}TNoteAttribute = class(TCustomAttribute)
    constructor {@d_note_create}Create(AValue: Integer);
  end;

  [{@u_tnoteattr.short}TNote(1)]
  TMarked = class
    [{@u_tnoteattr.full}TNoteAttribute(2)]
    {@d_marked_field}Field: Integer;
  end;

  TIntFunc = reference to function(A: Integer): Integer;

const
  {@d_misc_base}MiscBase = 1;
  {@d_misc_typed}MiscTyped: Integer = 2;
  {@d_misc_derived}MiscDerived = {@u_misc_base.inconst}MiscBase + 1;

resourcestring
  {@d_res_hello}SHello = 'hello';

function RunMisc: Int64;

implementation

{@x_incname}{$I NavInc.inc}

constructor TNoteAttribute.Create(AValue: Integer);
begin
end;

function ViaLabel: Integer;
label
  {@d_label_done}Done;
begin
  Result := 1;
  goto {@u_label_done.goto}Done;
  Result := 2;
{@u_label_done.site}Done:
  Result := Result + 1;
end;

function ViaAnon: Integer;
var
  LFunc: TIntFunc;
  {@d_anon_outer}LOuter: Integer;
begin
  LOuter := 3;
  LFunc := function({@d_anon_param}A: Integer): Integer
    begin
      Result := {@u_anon_param.inbody}A + {@u_anon_outer.captured}LOuter;
    end;
  Result := LFunc(1);
end;

function ViaInline: Integer;
begin
  Result := 0;
  if Result = 0 then
  begin
    var {@d_inline_first}LTemp := 5;
    Result := Result + {@u_inline_first.use}LTemp;
  end;
  if Result = 5 then
  begin
    // A second inline variable of the same name in a sibling block.
    var {@d_inline_second}LTemp: Integer := 6;
    Result := Result + {@u_inline_second.use}LTemp;
  end;
  for var {@d_forvar}LIdx := 1 to 2 do
    Result := Result + {@u_forvar.use}LIdx;
end;

function ViaDefine: Integer;
begin
  {$IFDEF NAV_ON}{@x_afterifdef}
  Result := {@u_misc_typed.active}MiscTyped;
  {$ELSE}
  Result := {@x_inactive}MiscBase;
  {$ENDIF}
end;

function {@x_runmisc_impl}RunMisc: Int64;
var
  LText: string;
{@x_keyword}begin
  Result := ViaLabel;
  Result := Result * 10 + ViaAnon;
  Result := Result * 100 + ViaInline;
  Result := Result * 10 + ViaDefine;
  Result := Result * 100 + {@u_inc_func.call}IncFunc + {@u_inc_const.fromhost}IncConst;
  LText := {@u_res_hello.use}SHello{@x_aftertoken};
  Result := Result * 10 + {@x_length}Length(LText);
  Result := Result * 100 + {@u_unit_dotted.qual}Nav.Dotted.{@u_dotted_get.qual}GetAnswer;
  Result := Result * 100 + Nav.Dotted.{@u_dotted_answer.qual}Answer + {@u_misc_derived.use}MiscDerived;
  {@x_result}Result := Result + {@x_comment}0; // a comment naming {@x_incomment}MiscBase
end;

end.
