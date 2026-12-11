unit {@d_unit_dotted}Nav.Dotted;
// A dotted unit name, a unit-qualified reference into it.
interface

const
  {@d_dotted_answer}Answer = 42;

function {@d_dotted_get}GetAnswer: Integer;

implementation

function GetAnswer: Integer;
begin
  Result := Answer;
end;

end.
