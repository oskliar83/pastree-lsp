unit CcProps;

// Class completion for properties: a case types a property at a marker, and
// the answer must declare what the property reads and writes - before the
// property, where dcc accepts it - and write the accessor bodies.

interface

uses
  CcPropsBase;

type
  TColor = (clRed, clGreen);
  TColors = set of TColor;

  TPoint2 = record
    X: Integer;
    Y: Integer;
  end;

  TIntArray = array of Integer;

  IThing = interface
    ['{6F1E0B5C-3C0A-4B51-9C39-0E6B6B1D5A11}']
  end;

  // A private section with fields and then methods; the properties are public.
  TPerson = class
  private
    FAge: Integer;
    FCode: Integer;
    FPoint: TPoint2;
    function GetAge: Integer;
    procedure SetTitle(A, B: Integer);
  public
    {@p}property Age: Integer read GetAge;
  end;

  // An ancestor of this unit: its private members are visible here.
  TChild = class(TPerson)
  private
    FOwn: Integer;
  public
    {@child}property Own: Integer read FOwn;
  end;

  // A strict private member is not visible to a descendant, even in one unit.
  TStrictBase = class
  strict private
    FHidden: Integer;
  private
    FSeen: Integer;
  public
    function Sum: Integer;
  end;

  TStrictChild = class(TStrictBase)
  private
    FMine: Integer;
  public
    {@strict}property Mine: Integer read FMine;
  end;

  // An ancestor of another unit: FShared is protected there, FSecret private.
  TForeignChild = class(TBasePerson)
  private
    FLocal: Integer;
  public
    {@foreign}property Local: Integer read FLocal;
  end;

  TNoPrivate = class
  public
    Tag: Integer;
    {@nopriv}property TagValue: Integer read Tag;
  end;

  TNoSections = class
    Tag: Integer;
    {@nosec}property TagValue: Integer read Tag;
  end;

  TStrictOnly = class
  strict private
    FTag: Integer;
  public
    {@strictonly}property Tag: Integer read FTag;
  end;

  TTwoPrivates = class
  private
    FFirst: Integer;
  public
    procedure Touch;
  private
    FSecond: Integer;
  public
    {@twopriv}property First: Integer read FFirst;
  end;

  // The private section holds only methods: a new field goes ahead of them.
  TMethodsOnly = class
  private
    function GetTag: Integer;
  public
    {@methonly}property Tag: Integer read GetTag;
  end;

  // The private section is BELOW the public one.
  TPrivateLast = class
  public
    {@privlast}procedure Touch;
  private
    FTag: Integer;
  end;

  TClassVars = class
  public
    class function Shared: Integer; static;
  private
    FInst: Integer;
    class var FShared: Integer;
  public
    {@classvars}property Inst: Integer read FInst;
  end;

  {$M+}
  TPublished = class
  private
    FCaption: string;
  published
    {@published}property Caption: string read FCaption;
  end;
  {$M-}

  TPropRec = record
  private
    FX: Integer;
  public
    {@rec}property X: Integer read FX;
  end;

  TPlainRec = record
    X: Integer;
    {@plainrec}procedure Touch;
  end;

  TPropBox<T> = class
  private
    FItem: T;
  public
    {@box}property Item: T read FItem;
  end;

  TPropOuter = class
  public
    type
      TPropInner = class
      end;
  private
    FDummy: Integer;
  public
    {@outer}property Dummy: Integer read FDummy;
  end;

  TImplementer = class(TInterfacedObject, IThing)
  private
    FDummy: Integer;
  public
    {@impl}property Dummy: Integer read FDummy;
  end;

  TPersonHelper = class helper for TPerson
    {@helper}function Twice: Integer;
  end;

implementation

{ TPerson }

function TPerson.GetAge: Integer;
begin
  Result := FAge + FCode + FPoint.X;
end;

procedure TPerson.SetTitle(A, B: Integer);
begin
  if A > B then
    SetTitle(B, A);
end;

{ TStrictBase }

function TStrictBase.Sum: Integer;
begin
  Result := FHidden + FSeen;
end;

{ TTwoPrivates }

procedure TTwoPrivates.Touch;
begin
  FSecond := FFirst;
end;

{ TMethodsOnly }

function TMethodsOnly.GetTag: Integer;
begin
  Result := 0;
end;

{ TPrivateLast }

procedure TPrivateLast.Touch;
begin
  FTag := 0;
end;

{ TClassVars }

class function TClassVars.Shared: Integer;
begin
  Result := FShared;
end;

{ TPlainRec }

procedure TPlainRec.Touch;
begin
end;

{ TPersonHelper }

function TPersonHelper.Twice: Integer;
begin
  Result := Age * 2;
end;

end.
