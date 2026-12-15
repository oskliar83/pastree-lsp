unit UniNames;

interface

type
  {@d_cls}МойКласс = class
  private
    {@d_fld}FСвойство: string;
    procedure {@d_set}SetСвойство(const Value: string);
  public
    {@cc}property {@d_prop}Свойство: string read {@u_fld_read}FСвойство
      write {@u_set_prop}SetСвойство;
  end;

  {@d_cjkrec}记录 = record
    {@d_cjkfld}值: Integer;
  end;

function {@d_add}加法(甲, 乙: Integer): Boolean;
function {@d_check}检查: Boolean;
procedure Применить(Объект: {@u_cls}МойКласс);
procedure Смайл;

implementation

procedure {@i_cls}МойКласс.{@i_set}SetСвойство(const Value: string);
begin
  {@u_fld_write}FСвойство := Value;
end;

function {@i_add}加法({@i_p1}甲, {@i_p2}乙: Integer): Boolean;
begin
  {@b_add}Result := {@u_p1}甲 > {@u_p2}乙;
end;

function {@i_check}检查: Boolean;
var
  {@d_v1}值1, {@d_v2}值2: Integer;
  {@d_rec}点: {@u_cjkrec}记录;
begin
  {@u_v1_w}值1 := 1;
  {@u_v2_w}值2 := 2;
  点.{@u_cjkfld}值 := 3;
  {@stmt}Result := {@u_add}加法({@u_v1_r}值1, {@u_v2_r}值2) and (点.值 > 0);
end;

procedure Применить(Объект: МойКласс);
begin
  Объект.{@u_prop}Свойство := 'я';
end;

procedure Смайл;
var
  S: string;
  {@d_after}После: Integer;
  {@h_unused}未用: Integer;
begin
  S := '😀 и 值'; {@u_after_w}После := Length(S);
  { 😀 комментарий } {@u_after_r2}После := {@u_after_r}После + 1;
  if После > 0 then
    Writeln(S);
end;

end.
