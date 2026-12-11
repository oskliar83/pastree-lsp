program MissApp;
{$APPTYPE CONSOLE}
// This project does not compile, on purpose: MissUnit uses a unit that does
// not exist. dcc32 37.0 stops at that line with F2613 and reports nothing else.
uses
  MissUnit in 'MissUnit.pas';
begin
  Writeln(Compute(2));
{@m}
end.
