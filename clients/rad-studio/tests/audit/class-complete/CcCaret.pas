unit CcCaret;
{@filestart}
// Class completion and the caret: a case types one declaration into a class
// and asks from another position - which type, if any, gets completed.

interface

uses
  {@uses}CcFree;

type
  {@beforetype}
  {@name}TFirst = class{@head}(TObject)
  private
    FOne: Integer;
    // a comment inside the class {@comment}
  public
    {@typed}procedure One;
    {@prop}property OneValue: Integer read FOne;
  {@onend}end;{@pastend}
  {@between}
  TSecond = class
  public
    procedure Two;
  end;

  TWrap = class
  public
    type
      TCore = class
      public
        {@core}procedure Spin;
      end;
  public
    {@wrap}procedure Turn;
  end;

{@ifaceout}
procedure FreeOne;

implementation

{ TFirst }

procedure TFirst.One;
begin
  {@inbody}FOne := 1;
end;
{@afterbody}

{ TSecond }

procedure TSecond.Two;
begin
  {@inother}
end;

{ TWrap.TCore }

procedure TWrap.TCore.Spin;
begin
  {@incore}
end;

{ TWrap }

procedure TWrap.Turn;
begin
  {@inwrap}
end;

procedure FreeOne;
begin
  {@infree}FreeDelta;
end;

end.
{@fileend}
