unit CmVisFar;

// Visibility of CmVis members from another unit.

interface

uses
  CmVis;

type
  // A descendant in another unit: protected yes, private no.
  TFar = class(TBase)
  public
    FarField: Integer;
    procedure Use(B: TBase; F: TFar; D: TDesc);
    class procedure ClassUse(F: TFar);
  end;

  // The "protected hack": a local descendant used as a cast.
  TBaseAccess = class(TBase);

  TFarHelper = class helper for TFar
  public
    procedure FarHelp(B: TBase; F: TFar);
  end;

procedure FarCode(B: TBase; R: TRec; F: TFar);

implementation

procedure TFar.Use(B: TBase; F: TFar; D: TDesc);
begin
  {@fardesc}
end;

class procedure TFar.ClassUse(F: TFar);
begin
  {@farclass}
end;

procedure TFarHelper.FarHelp(B: TBase; F: TFar);
begin
  {@farhelper}
end;

procedure FarCode(B: TBase; R: TRec; F: TFar);
begin
  {@far}
end;

end.
