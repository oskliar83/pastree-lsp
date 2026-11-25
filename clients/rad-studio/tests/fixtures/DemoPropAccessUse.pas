unit DemoPropAccessUse;

{ Fixture for LspClientSmoke 5b-quater: DemoPropAccessLib's properties,
  completed after `AObj.`; TPaLocal's are this unit's own, answered from the
  buffer being edited rather than the project's model. }

interface

uses
  DemoPropAccessLib;

type
  TPaLocal = class
  private
    FLocal: Integer;
  public
    property LocalRo: Integer read FLocal;
    property LocalRw: Integer read FLocal write FLocal;
  end;

procedure UsePaDerived(AObj: TPaDerived; ALocal: TPaLocal);

implementation

procedure UsePaDerived(AObj: TPaDerived; ALocal: TPaLocal);
begin
  AObj.RwBoth := ALocal.LocalRo;
  ALocal.LocalRw := AObj.RoGetter;
end;

end.
