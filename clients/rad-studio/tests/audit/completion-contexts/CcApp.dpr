program CcApp;

{$APPTYPE CONSOLE}

uses
  CcBase in 'CcBase.pas',
  CcOther in 'CcOther.pas',
  CcImplUsed in 'CcImplUsed.pas',
  CcScope in 'CcScope.pas',
  CcExpr in 'CcExpr.pas',
  CcTypes in 'CcTypes.pas',
  CcClassBody in 'CcClassBody.pas',
  CcUnused in 'CcUnused.pas'{@dpruses};

var
  GAppVar: Integer;

begin
  {@main};
  GAppVar := 1;
end.
