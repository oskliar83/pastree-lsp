unit CcTypes;

// Type positions and declaration positions. Every kind of name is in scope -
// types, constants, variables, routines - so a case can tell what a position
// lists and what it keeps out.

interface

uses
  CcBase;

type
  TTypEnum = (teOne, teTwo);
  TTypSmall = 0..10;
  TTypWide = 0..1000;
  TTypArr = array[0..3] of Integer;
  TTypProcType = procedure;

  TTypRec = record
    X: Integer;
  end;

  ITypIntf = interface
    procedure IntfP;
  end;

  ETypError = class
  end;

  TTypClass = class
  public
    type
      TNested = record
        N: Integer;
      end;
  private
    FTyp: Integer;
    {@field}
  public
    procedure Meth(ATyp: Integer);
  end;

  TTypHelper = class helper for TTypClass
  end;

  TTypGen<T> = class
  private
    FItem: T;
  public
    procedure Put(AItem: T);
  end;
  {@typesec}

const
  CTypConst = 3;
  {@constsec}

var
  GTypVar: Integer;
  {@varsec}

procedure TypRoutine(ATyp: Integer);
function TypFunc: Integer;
{@intfdecl}

implementation

type
  TTypImpl = class
  end;

procedure TypRoutine(ATyp: Integer);
label
  LblTyp;
var
  LTyp: Integer;
  {@localvar}
begin
  {@body};
  LTyp := ATyp;
  goto LblTyp;
LblTyp:
  GTypVar := LTyp;
end;

function TypFunc: Integer;
begin
  Result := CTypConst;
end;

procedure TTypClass.Meth(ATyp: Integer);
var
  LMeth: Integer;
  {@methvar}
begin
  {@meth};
  LMeth := ATyp;
  FTyp := LMeth;
end;

procedure TTypGen<T>.Put(AItem: T);
var
  LPut: Integer;
  {@genvar}
begin
  LPut := 0;
  FItem := AItem;
  if LPut = 0 then
    FItem := AItem;
end;

{@unitlevel}

type
  TTypLater = record
    L: Integer;
  end;

procedure UseLater(const ALater: TTypLater);
begin
end;

end.
