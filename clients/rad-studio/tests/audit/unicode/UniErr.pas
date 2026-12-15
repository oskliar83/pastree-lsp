unit UniErr;

interface

procedure Ошибки;

implementation

procedure Ошибки;
var
  值1: Integer;
  S: string;
begin
  S := '😀'; 值1 := {@e_undecl}值3;
  值1 := {@e_str}'строка';
  值1 := 值1 {@e_op}+ S;
  if 值1 > 0 then
    Writeln(S);
end;

end.
