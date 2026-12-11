unit {@d_unit_navrefs}NavRefs;
// Reference sets: every occurrence that binds to a declaration carries a
// marker - d_ on the declaration, u_ on a use, q_ on an implementation
// header that only spells the name, z_ in code the compiler skips.
interface

uses
  {@u_unit_navtypes.uses}NavTypes;

type
  {@d_tcounter}TCounter = class
  private
    {@d_cfcount}FCount: Integer;
    {@d_cfstep}FStep: Integer;
    procedure {@d_csetcount}SetCount(AValue: Integer);
  public
    constructor {@d_cctor}Create(AStep: Integer);
    function {@d_ccalc_int}Calc(A: Integer): Integer; overload;
    function {@d_ccalc_str}Calc(const A: string): Integer; overload;
    function {@d_ctick}Tick: Integer; virtual;
    property {@d_cpcount}Count: Integer read {@u_cfcount.propread}FCount write {@u_csetcount.propwrite}SetCount;
  end;

  {@d_tfastcounter}TFastCounter = class({@u_tcounter.heritage}TCounter)
  public
    constructor {@d_fastctor}Create;
    function {@d_fasttick}Tick: Integer; override;
  end;

  {@d_tcounteralias}TCounterAlias = {@u_tcounter.alias}TCounter;

function {@d_runrefs}RunRefs: Int64;

implementation

procedure {@q_tcounter.setcount}TCounter.{@q_csetcount.impl}SetCount(AValue: Integer);
begin
  {@u_cfcount.write}FCount := AValue;
end;

constructor {@q_tcounter.create}TCounter.{@q_cctor.impl}Create(AStep: Integer);
begin
  {@u_cfstep.write}FStep := AStep;
  {$IFDEF NAV_NEVER}
  {@z_cfcount.inactive}FCount := 0;
  {$ENDIF}
end;

function {@q_tcounter.calcint}TCounter.{@q_ccalc_int.impl}Calc(A: Integer): Integer;
begin
  Result := A + {@u_cfcount.read}FCount;
end;

function {@q_tcounter.calcstr}TCounter.{@q_ccalc_str.impl}Calc(const A: string): Integer;
begin
  // The other overload, called from this one.
  Result := {@u_ccalc_int.fromsibling}Calc(Length(A));
end;

function {@q_tcounter.tick}TCounter.{@q_ctick.impl}Tick: Integer;
begin
  Inc({@u_cfcount.inc}FCount, {@u_cfstep.read}FStep);
  Result := {@u_cpcount.insideclass}Count;
end;

constructor {@q_tfastcounter.create}TFastCounter.{@q_fastctor.impl}Create;
begin
  inherited {@u_cctor.inherited}Create(10);
end;

function {@q_tfastcounter.tick}TFastCounter.{@q_fasttick.impl}Tick: Integer;
begin
  Result := inherited {@u_ctick.inherited}Tick + 1;
end;

function {@q_runrefs.impl}RunRefs: Int64;
var
  LCounter: {@u_tcounter.var}TCounter;
  LAlias: {@u_tcounteralias.var}TCounterAlias;
  LFast: {@u_tfastcounter.var}TFastCounter;
  LColor: {@u_unit_navtypes.qual}NavTypes.TColor;
  // A local with the field's name: not the field.
  {@d_reflocal}FCount: Integer;
begin
  {@u_reflocal.write}FCount := 1;
  LColor := clRed;
  LCounter := {@u_tcounter.ctor}TCounter.{@u_cctor.call}Create(2);
  // Through the alias the class and its constructor are the same ones.
  LAlias := {@u_tcounteralias.ctor}TCounterAlias.{@u_cctor.viaalias}Create(3);
  LFast := {@u_tfastcounter.ctor}TFastCounter.{@u_fastctor.call}Create;
  Result := LCounter.{@u_ccalc_int.call}Calc(1) + LCounter.{@u_ccalc_str.call}Calc('xy');
  Result := Result * 10 + LCounter.{@u_ctick.call}Tick;
  // Statically the override.
  Result := Result * 100 + LFast.{@u_fasttick.call}Tick;
  LAlias.{@u_cpcount.write}Count := LAlias.{@u_cpcount.read}Count + {@u_reflocal.read}FCount + Ord(LColor);
  Result := Result * 10 + LAlias.{@u_cpcount.result}Count;
  LFast.Free;
  LAlias.Free;
  LCounter.Free;
end;

end.
