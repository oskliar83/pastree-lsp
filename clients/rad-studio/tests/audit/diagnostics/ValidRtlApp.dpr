program ValidRtlApp;
{$APPTYPE CONSOLE}
// Valid code over the RTL. dcc32 37.0 reports five hints and warnings (valid-rtl.audit.json names them), no error.
uses
  System.SysUtils,
  ValidRtl in 'ValidRtl.pas',
  ValidSyntax in 'ValidSyntax.pas',
  ValidMisc in 'ValidMisc.pas';
begin
  try
    Writeln(RunRtl + RunSyntax + RunMisc);
  except
    on E: Exception do
      Writeln(E.ClassName, ': ', E.Message);
  end;
end.
