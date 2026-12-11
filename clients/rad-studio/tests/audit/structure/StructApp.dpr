program StructApp;

// Audit fixture (structure): the project of this directory. A bare program
// with a uses clause, declarations of its own and a main block.

uses
  StructBase in 'StructBase.pas',{@usesBase}
  StructUnit in 'StructUnit.pas',{@usesUnit}
  StructCond in 'StructCond.pas',
  StructCond2 in 'StructCond2.pas',
  StructOpts in 'StructOpts.pas',
  StructOpts2 in 'StructOpts2.pas',
  StructTok in 'StructTok.pas',
  StructTok2 in 'StructTok2.pas',
  StructBom in 'StructBom.pas',
  StructRtl in 'StructRtl.pas',
  StructBlock in 'StructBlock.pas',
  StructEmpty in 'StructEmpty.pas',
  Struct.Odd in 'Struct.Odd.pas';

const
  CAppConst = 5;{@CAppConst}

type
  TAppRec = record{@TAppRec}
    A: Integer;
  end;{@TAppRecEnd}

var
  GApp: TAppRec;{@GApp}

procedure AppProc;{@AppProc}
begin
  GApp.A := CAppConst;
end;{@AppProcEnd}

begin{@MainBegin}
  AppProc;
  Free1;
  GApp.A := CondSum + O25 + Sum(1, 2);
{@MainEnd}end.
