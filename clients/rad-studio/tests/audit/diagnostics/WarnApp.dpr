program WarnApp;
{$APPTYPE CONSOLE}
// Hints and warnings. Each marked line of the units carries, in its trailing
// comment, the message dcc32 37.0 reports for it - or says that it reports none.
uses
  WarnFlow in 'WarnFlow.pas',
  WarnDecl in 'WarnDecl.pas',
  WarnConv in 'WarnConv.pas',
  WarnSwitch in 'WarnSwitch.pas';
begin
  RunFlow;
  RunDecl;
  RunConv;
  RunSwitch;
end.
