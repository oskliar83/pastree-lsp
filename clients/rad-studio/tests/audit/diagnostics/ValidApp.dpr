program ValidApp;
{$APPTYPE CONSOLE}
// A corpus of valid modern Delphi. dcc32 37.0 compiles it with no error;
// the hints and warnings it reports are named beside their lines.
uses
  ValidGenerics in 'ValidGenerics.pas',
  ValidTypes in 'ValidTypes.pas',
  ValidClasses in 'ValidClasses.pas',
  ValidStmts in 'ValidStmts.pas',
  ValidLow in 'ValidLow.pas';
begin
  Writeln(RunGenerics);
  Writeln(RunTypes);
  Writeln(RunClasses);
  Writeln(RunStmts);
  Writeln(RunLow);
end.
