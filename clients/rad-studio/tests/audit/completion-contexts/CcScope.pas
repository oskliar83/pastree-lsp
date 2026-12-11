unit CcScope;

// What is in scope at a statement's start: locals, parameters, members by
// visibility, unit globals, nested routines, inline variables, names declared
// later. The markers are empty statements; a case types its text there.

interface

uses
  CcBase, CcOther{@intfuses};

type
  TScopeEnum = (seAlpha, seBeta, seGamma);
  TScopeFunc = reference to function(AAnon: Integer): Integer;

  TScopeRec = record
    RecX: Integer;
    RecName: string;
  end;

  TScope = class(TBase)
  private
    FScopeField: Integer;
    Shadow: Integer;
  strict private
    FScopeStrict: Integer;
  public
    procedure Run(AParam: Integer); override;
    function Compute(AParam: Integer): Integer;
    class procedure ClassRun;
    class procedure StaticRun; static;
    property ScopeProp: Integer read FScopeField;
  end;

  TScopeChild = class(TScope)
  public
    procedure ChildRun;
  end;

var
  GScopeVar: Integer;
  Shadow: string;

procedure FreeRoutine(AFree: Integer);
function FreeFunc: Integer;
procedure UnitNameShadow;
{@intfdecl}

implementation

uses
  CcImplUsed{@impluses};

var
  GScopeImplVar: Integer;
  GRec: TScopeRec;

function ForwardFunc: Integer; forward;

procedure FreeRoutine(AFree: Integer);
label
  LblOne;
var
  LFree: Integer;

  procedure NestedProc(ANested: Integer);
  var
    LNested: Integer;
  begin
    {@nested};
    LNested := ANested + LFree;
    LFree := LNested;
  end;

begin
  {@free};
  LFree := AFree;
  NestedProc(LFree);
  goto LblOne;
LblOne:
  GScopeImplVar := LFree;
end;

function FreeFunc: Integer;
var
  LCaptured: Integer;
  LAnon: TScopeFunc;
begin
  LCaptured := 1;
  LAnon :=
    function(AAnon: Integer): Integer
    var
      LAnonLocal: Integer;
    begin
      {@anon};
      LAnonLocal := AAnon;
      Result := LAnonLocal + LCaptured;
    end;
  {@freefunc};
  Result := LAnon(1) + ForwardFunc;
end;

procedure UnitNameShadow;
var
  CcImplUsed: Integer;
begin
  {@unitshadow};
  CcImplUsed := 1;
  GScopeVar := CcImplUsed;
end;

{@unitlevel}

procedure TScope.Run(AParam: Integer);
var
  LLocal: Integer;
  Shadow: Byte;
begin
  {@run};
  LLocal := AParam;
  Shadow := 1;
  begin
    var LInBlock: Integer := LLocal;
    {@inblock};
    FScopeField := LInBlock;
  end;
  {@afterblock};
  for var LLoopVar := 0 to Shadow do
  begin
    {@inloop};
    FScopeStrict := LLoopVar;
  end;
  {@afterloop};
  var LInlineLate: Integer := 2;
  {@afterinline};
  FScopeField := LInlineLate;
  with GRec do
  begin
    {@with};
    RecX := 1;
  end;
  try
    FScopeField := 3;
  except
    on E: EBaseError do
    begin
      {@on};
      FScopeField := 4;
    end;
  end;
end;

function TScope.Compute(AParam: Integer): Integer;
begin
  {@compute};
  Result := AParam + Shadow;
end;

class procedure TScope.ClassRun;
begin
  {@classrun};
end;

class procedure TScope.StaticRun;
begin
  {@staticrun};
end;

procedure TScopeChild.ChildRun;
begin
  {@child};
end;

var
  GLaterVar: Integer;

procedure LaterNoForward;
begin
  GLaterVar := 1;
end;

function ForwardFunc: Integer;
begin
  LaterNoForward;
  Result := GLaterVar;
end;

end{@afterend}.
