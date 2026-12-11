unit CmRtl;

// Member lists that need the RTL: TObject and IInterface members, the
// helpers of the simple types, generic collections.

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

type
  ERtlError = class(Exception)
  public
    Code: Integer;
  end;

  TPerson = class
  public
    Name: string;
    Age: Integer;
  end;

  INamedRtl = interface
    ['{6E2C1B1C-5A0B-4D3A-9A51-0C1D3E6A7B04}']
    function GetName: string;
  end;

  TWorker = class(TInterfacedObject, INamedRtl)
  public
    function GetName: string;
    class procedure ClassSide;
  end;

  TMaker<T: class, constructor> = class
  public
    F: T;
    function Make: T;
  end;

procedure UseRtl;

implementation

function TMaker<T>.Make: T;
begin
  Result := F;
  {@maker}
end;

function TWorker.GetName: string;
begin
  Result := '';
  {@inmethod}
end;

class procedure TWorker.ClassSide;
begin
  {@inclass}
end;

procedure UseRtl;
var
  S: string;
  I: Integer;
  B: Byte;
  D: Double;
  Flag: Boolean;
  C: Char;
  List: TStringList;
  Strs: TStrings;
  People: TObjectList<TPerson>;
  Dict: TDictionary<string, TPerson>;
  Arr: TArray<string>;
  Bytes: TBytes;
  Obj: TObject;
  Intf: IInterface;
  Named: INamedRtl;
  G: TGUID;
  Pair: TPair<string, TPerson>;
  Person: TPerson;
  Worker: TWorker;
begin
  S := '';
  I := 0;
  B := 0;
  D := 0;
  Flag := False;
  C := 'a';
  List := nil;
  Strs := nil;
  People := nil;
  Dict := nil;
  Arr := nil;
  Bytes := nil;
  Obj := nil;
  Intf := nil;
  Named := nil;
  Person := nil;
  Worker := nil;
  G := TGUID.Empty;
  Pair.Key := '';
  {@use}
  try
    I := 1;
  except
    on E: ERtlError do
    begin
      {@exc}
    end;
  end;
  for var P in People do
  begin
    {@forin}
  end;
  for var KV in Dict do
  begin
    {@forkv}
  end;
  for var Line in List do
  begin
    {@forline}
  end;
end;

end.
