program NavApp;
// The navigation audit's project. Each Run* spells in its result which
// candidates the compiler bound. Built with dcc32 the program prints, one
// number a line:
//   12344556131211 2131431 339982637815 41127574 123344 241421954244
//   32111 2112731 41215414880782144 1234561245312 4
{$APPTYPE CONSOLE}
uses
  NavA in 'NavA.pas',
  NavB in 'NavB.pas',
  NavOver in {@x_inpath}'NavOver.pas',
  NavShadow in 'NavShadow.pas',
  NavMeth in 'NavMeth.pas',
  {@u_unit_navtypes.dpr}NavTypes in 'NavTypes.pas',
  NavGen in 'NavGen.pas',
  {@u_unit_dotted.dpr}Nav.Dotted in 'Nav.Dotted.pas',
  NavMisc in 'NavMisc.pas',
  {@u_unit_navrefs.dpr}NavRefs in 'NavRefs.pas',
  NavHier in 'NavHier.pas',
  NavHier2 in 'NavHier2.pas',
  NavTricky in 'NavTricky.pas';

var
  GCounter: {@u_tcounter.dpr}TCounter;


begin
  Writeln({@u_unit_navover.dpr}NavOver.RunOver);
  Writeln(RunShadow);
  Writeln(RunMeth);
  Writeln(RunTypes);
  Writeln(RunGen);
  Writeln(RunMisc);
  GCounter := nil;
  Writeln({@u_runrefs.dpr}RunRefs);
  Writeln(RunHier);
  Writeln(RunTricky);
  Writeln(RunSel);
  Writeln({@u_pick_def.fromdpr}Pick(2.5));
end.
