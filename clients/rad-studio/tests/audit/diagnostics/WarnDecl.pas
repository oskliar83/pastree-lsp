unit WarnDecl;

interface

type
  TOldClass = class
  end deprecated;

  TMixed = class
  public
    procedure OldM; deprecated 'use NewM';
    procedure NewM;
    procedure PlatM; platform;
    procedure LibM; library;
    procedure ExpM; experimental;
    constructor Create; deprecated;
  end;

  TOldAlias = Integer deprecated;

  TPlatRec = record
    X: Integer;
  end platform;

  TBase = class
  public
    procedure Virt; virtual;
    procedure Virt2(A: Integer); virtual;
    procedure Stat;
    procedure Dyn; dynamic;
    procedure Ovl(A: Integer); overload; virtual;
    constructor Create; virtual;
    destructor Destroy; override;
  end;

  THider = class(TBase)
  public
    procedure {@h1}Virt; // W1010
    procedure {@h2}Virt2(A: string); // W1010
    procedure {@h3}Stat; // none
    procedure {@h4}Dyn; // W1010
    procedure {@h5}Ovl(A: string); overload; // none
    constructor {@h6}Create; // W1010
  end;

  TPolite = class(TBase)
  public
    procedure {@h7}Virt; reintroduce; // none
    procedure {@h8}Virt2(A: string); reintroduce; overload; // none
    procedure {@h9}Dyn; override; // none
    constructor {@h10}Create; override; // none
  end;

  TNoDtor = class
  public
    destructor {@h11}Destroy; // W1010
  end;

  TAbs = class
  public
    procedure Must; virtual; abstract;
    class function Make: TAbs;
  end;

  TAbsDone = class(TAbs)
  public
    procedure Must; override;
  end;

  TAbsHalf = class(TAbs)
  end;

  TAbsClass = class of TAbs;

  TPublished = class
  {@p1}published // W1055
    procedure Ping;
  end;

  {$M+}
  TPublishedRtti = class
  {@p2}published // none
    procedure Ping;
  end;
  {$M-}

procedure OldProc; deprecated;
procedure OldMsg; deprecated 'use NewProc';
procedure PlatProc; platform;
procedure ExpProc; experimental;
procedure RunDecl;

const
  OldConst = 5 deprecated;

var
  OldVar: Integer deprecated;
  PlatVar: Integer platform;

implementation

procedure TMixed.OldM; begin end;
procedure TMixed.NewM; begin {@s0}OldM; end; // W1000
procedure TMixed.PlatM; begin end;
procedure TMixed.LibM; begin end;
procedure TMixed.ExpM; begin end;
constructor TMixed.Create; begin end;

procedure TBase.Virt; begin end;
procedure TBase.Virt2(A: Integer); begin end;
procedure TBase.Stat; begin end;
procedure TBase.Dyn; begin end;
procedure TBase.Ovl(A: Integer); begin end;
constructor TBase.Create; begin end;
destructor TBase.Destroy; begin inherited; end;

procedure THider.Virt; begin end;
procedure THider.Virt2(A: string); begin end;
procedure THider.Stat; begin end;
procedure THider.Dyn; begin end;
procedure THider.Ovl(A: string); begin end;
constructor THider.Create; begin end;

procedure TPolite.Virt; begin end;
procedure TPolite.Virt2(A: string); begin end;
procedure TPolite.Dyn; begin end;
constructor TPolite.Create; begin end;

destructor TNoDtor.Destroy; begin end;

class function TAbs.Make: TAbs;
begin
  Result := {@a0}Create; // none
end;

procedure TAbsDone.Must; begin end;

procedure TPublished.Ping; begin end;
procedure TPublishedRtti.Ping; begin end;

procedure OldProc; begin end;
procedure OldMsg; begin end;
procedure PlatProc; begin end;
procedure ExpProc; begin end;

procedure RunDecl;
var
  A: {@s1}TOldClass; // W1000
  B: TMixed;
  C: {@s2}TOldAlias; // W1000
  R: {@s3}TPlatRec; // W1002
  O: TAbs;
  M: TAbsClass;
begin
  A := {@s4}TOldClass.Create; // W1000
  A.Free;
  B := TMixed.{@s5}Create; // W1000
  B.{@s6}OldM; // W1000
  B.{@s7}NewM; // none
  B.{@s8}PlatM; // W1002
  B.{@s9}LibM; // W1001
  B.{@s10}ExpM; // W1003
  B.Free;
  {@s11}OldProc; // W1000
  {@s12}OldMsg; // W1000
  {@s13}PlatProc; // W1002
  {@s14}ExpProc; // W1003
  C := {@s15}OldConst; // W1000
  C := C + {@s16}OldVar; // W1000
  C := C + {@s17}PlatVar; // W1002
  R.X := C;
  O := TAbs{@a1}.Create; // W1020
  O.Free;
  O := TAbsDone{@a2}.Create; // none
  O.Free;
  O := TAbsHalf{@a3}.Create; // W1020
  O.Free;
  M := TAbsDone;
  O := M{@a4}.Create; // none
  O.Free;
  THider.Create.Free;
  TPolite.Create.Free;
  TNoDtor.Create.Free;
  TPublished.Create.Free;
  TPublishedRtti.Create.Free;
  TAbs.Make.Free;
end;

end.
