unit CcRtl;

// What needs the RTL: TObject and IInterface targets, the real Exception,
// a class implementing an interface.

interface

uses
  System.SysUtils{@uses};

type
  IRtlIntf = interface
    ['{6E0B1C0A-5A0B-4C56-9B1E-0C1D2E3F4A61}']
    procedure IntfProc;
  end;

  IRtlChildIntf = interface(IRtlIntf)
    ['{6E0B1C0A-5A0B-4C56-9B1E-0C1D2E3F4A62}']
  end;

  IRtlOther = interface
    ['{6E0B1C0A-5A0B-4C56-9B1E-0C1D2E3F4A63}']
  end;

  ERtlError = class(Exception);
  ERtlDeep = class(ERtlError);

  TRtlAnimal = class
  public
    procedure Sound;
  end;

  TRtlDog = class(TRtlAnimal);

  TRtlImpl = class(TInterfacedObject, IRtlIntf)
  private
    FIntf: IRtlIntf;
    FInt: Integer;
  public
    procedure IntfProc;
    procedure Work;
    property IntValue: Integer read FInt;
    {@prop}
  end;
  {@typesec}

implementation

procedure ProcNoValue;
begin
end;

procedure TRtlAnimal.Sound;
begin
end;

procedure TRtlImpl.IntfProc;
begin
  FIntf := nil;
  FInt := 0;
end;

procedure TRtlImpl.Work;
var
  LObj: TObject;
  LAnimal: TRtlAnimal;
  LDog: TRtlDog;
  LIntf: IRtlIntf;
  LUnknown: IInterface;
  LErr: ERtlError;
  LInt: Integer;
  LStr: string;
  {@localvar}
begin
  {@work};
  LObj := nil; LAnimal := nil; LDog := nil; LIntf := nil; LUnknown := nil;
  LErr := nil; LInt := 0; LStr := '';
  if (LObj = nil) and (LAnimal = nil) and (LDog = nil) and (LIntf = nil) and
    (LUnknown = nil) and (LErr = nil) and (LInt = 0) and (LStr = '') then
    ProcNoValue;
end;

end.
