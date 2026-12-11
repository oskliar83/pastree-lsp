program CcApp;

// The project of the class-completion audit scenarios. A program has no
// implementation section: the bodies of its own types sit before its begin.

{$APPTYPE CONSOLE}

uses
  CcKinds in 'CcKinds.pas',
  CcTypes in 'CcTypes.pas',
  CcFree in 'CcFree.pas',
  CcPropsBase in 'CcPropsBase.pas',
  CcProps in 'CcProps.pas',
  CcState in 'CcState.pas',
  CcCaret in 'CcCaret.pas',
  CcImplEmpty in 'CcImplEmpty.pas',
  CcImplInit in 'CcImplInit.pas',
  CcImplBegin in 'CcImplBegin.pas',
  CcImplTail in 'CcImplTail.pas',
  CcImplNone in 'CcImplNone.pas',
  CcImplUses in 'CcImplUses.pas',
  CcTabs in 'CcTabs.pas',
  CcSync in 'CcSync.pas',
  CcLf in 'CcLf.pas';

type
  TProgramType = class
  public
    {@dpr}procedure ProgramMiddle;
  end;

  TProgramBare = class
  public
    Value: Integer;
    {@dprbare}
  end;

procedure TProgramType.ProgramMiddle;
begin
end;

begin
end.
