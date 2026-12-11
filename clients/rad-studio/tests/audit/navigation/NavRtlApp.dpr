program NavRtlApp;
// The part of the navigation audit that needs the RTL sources.
// Built with dcc32 it prints 2645.
{$APPTYPE CONSOLE}
uses
  NavRtl in 'NavRtl.pas';

begin
  Writeln(RunRtl);
end.
