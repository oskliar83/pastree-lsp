program ErrApp;
{$APPTYPE CONSOLE}
// The host of the single-mistake cases: dcc32 37.0 compiles it as it is on
// disk with no message at all. Each case types one mistake at a marker.
uses
  ErrOther in 'ErrOther.pas',
  ErrUnit in 'ErrUnit.pas';
var
  Total: Integer;
begin
  Total := Twice(2) + RunBody(3);
{@m}
  Writeln(Total);
end.
