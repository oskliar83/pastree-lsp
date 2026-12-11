unit Cm.Dotted.Lib;

// A dotted unit name: `Cm.Dotted.Lib.` lists its interface declarations
// alone - nothing of its implementation section, nothing of CmVis.

interface

uses
  CmVis;

type
  TLibThing = class
  public
    Value: Integer;
  end;

  TLibBase = TBase;

const
  LibConst = 1;

var
  LibVar: TLibThing;

function LibFunc: TLibThing;

implementation

var
  LibHiddenVar: Integer;

procedure LibHiddenProc;
begin
  LibHiddenVar := 0;
end;

function LibFunc: TLibThing;
begin
  LibHiddenProc;
  Result := LibVar;
end;

end.
