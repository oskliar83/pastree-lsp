unit Struct.Odd deprecated 'audit fixture';

// Audit fixture (structure): declarations in their less usual spellings,
// for pastree/outline and textDocument/documentSymbol.

interface

uses
  StructBase;

const
  CA = 1; CB = 2;{@CAB}
  CSetConst = [1, 2, 3];{@CSetConst}
  CArrConst: array[0..1] of Integer = (1, 2);{@CArrConst}
  CMulti ={@CMulti}
    'one' +
    'two';{@CMultiEnd}

type
  TOddAttr = class(TCustomAttribute){@TOddAttr}
  end;

  [TOddAttr]{@AttrLine}
  TTagged = class{@TTagged}
  public
    [TOddAttr]
    FTagged: Integer;{@FTagged}
    [TOddAttr]
    procedure Tagged;{@Tagged}
  end;{@TTaggedEnd}

  TEmptyRec = record end;{@TEmptyRec}
  TOneLine = class(TObject) end;{@TOneLine}
  TAbstract = class abstract{@TAbstract}
    procedure Must; virtual; abstract;
  end;
  TSealed = class sealed(TAbstract){@TSealed}
    procedure Must; override;{@SealedMust}
  end;
  TPacked = packed record{@TPacked}
    A: Byte;
    B: Integer;
  end;
  TOldObject = object{@TOldObject}
    V: Integer;{@OldV}
    procedure Step;{@OldStep}
  end;

  TTaggedVariant = record{@TTaggedVariant}
    case Tag: Byte of{@VarTag}
      0: (I: Integer);
      1: (R: record{@AnonRec}
            RA, RB: Byte;{@AnonFields}
          end);
  end;{@TTaggedVariantEnd}

  THolder = record{@THolder}
    Inner: record{@InnerField}
      P, Q: Integer;{@InnerPQ}
    end;
    Handler: procedure(X: Integer) of object;{@HandlerField}
    Cells: array[0..1] of record C: Char; end;{@CellsField}
    &Type: Integer;{@AmpField}
  end;{@THolderEnd}

  IOddIntf = interface{@IOddIntf}
    ['{0E9A1F37-52C4-4C5B-8E6D-3A7B1C2D4E5F}']
    procedure Act;
    function GetValue: Integer;
    property Value: Integer read GetValue;
  end;

  TSections = class(TInterfacedObject, IOddIntf){@TSections}
  strict private
    type
      TPrivKind = (pkA, pkB);{@TPrivKind}
    const
      CPriv = 4;{@CPriv}
    var
      FKind: TPrivKind;{@FKindVar}
    class var
      FShared: Integer;{@FShared}
      FShared2: Integer;{@FShared2}
    var
      FAfter: Integer;{@FAfter}
    class threadvar
      FTls: Integer;{@FTls}
  private
    function GetValue: Integer;
    procedure DoAct;
    function GetCell(ARow, ACol: Integer): Integer;
    function GetIndexed(AIndex: Integer): Integer;
  public
    procedure IOddIntf.Act = DoAct;{@Resolution}
    procedure Long({@LongDecl}
      A: Integer;      // the first
      var C: Integer;
      const B: string = 'x'); overload;{@LongDeclEnd}
    procedure Long; overload; inline; deprecated 'use the other';{@LongDecl2}
    function Generic<T: class, constructor>(const A: T): T;{@GenericDecl}
    property Value: Integer read GetValue;{@PropValue}
    property Cells[ARow, ACol: Integer]: Integer read GetCell; default;{@PropCells}
    property First: Integer index 0 read GetIndexed;{@PropFirst}
    property Second: Integer index 1 read GetIndexed stored False;{@PropSecond}
  end;{@TSectionsEnd}

  TPromoter = class(TSections){@TPromoter}
  published
    property Value;{@Promoted}
  end;

  TManaged = record{@TManaged}
    H: Integer;
    class operator Initialize(out Dest: TManaged);{@OpInit}
    class operator Finalize(var Dest: TManaged);
    constructor Create(AH: Integer);{@RecCtor}
  end;

  TFunc<T, R> = reference to function(const A: T): R;{@TFunc}
  IGen<T> = interface{@IGen}
    function Get: T;
  end;
  TGenRec<T: record> = record{@TGenRec}
    V: T;
    class operator Implicit(const A: T): TGenRec<T>;{@GenOpDecl}
  end;
  TOuter<T> = class{@TOuter}
  public
    type
      TInner<U> = class{@TInnerGen}
        procedure Mix(const A: T; const B: U);{@MixDecl}
      end;
  end;

var
  GInit: Integer = 5;{@GInit}
  GAbs: Integer absolute GInit;{@GAbs}
  GAnon: record AX, AY: Integer; end;{@GAnon}

function ExtBeep(AFreq, ADuration: Cardinal): LongBool; stdcall;{@ExtDecl}
procedure Inlined; inline;{@InlinedDecl}
procedure &Begin;{@AmpRoutine}
procedure CaseDiff(A: Integer);{@CaseDiffDecl}

implementation

uses
  StructEmpty;{@ImplUses}

function ExtBeep; external 'kernel32.dll' name 'Beep';{@ExtImpl}

procedure Inlined;{@InlinedImpl}
begin
end;

procedure &Begin;{@AmpImpl}
begin
end;

// The body spells the name in another case, and leaves the parameters out.
procedure CASEDIFF;{@CaseDiffImpl}
begin
end;{@CaseDiffEnd}

procedure AsmRoutine; assembler;{@AsmRoutine}
asm
  nop
end;{@AsmEnd}

procedure WithInner;{@WithInner}
var
  LFn: TFunc<Integer, Integer>;
begin
  LFn := function(const A: Integer): Integer
    var
      LInAnon: Integer;
    begin
      LInAnon := A;
      Result := LInAnon;
    end;
  if LFn(1) = 1 then
  begin
    var LInline: Integer := 2;
    GInit := LInline;
  end;
end;{@WithInnerEnd}

{ TTagged }

procedure TTagged.Tagged;
begin
end;

{ TSealed }

procedure TSealed.Must;
begin
end;

{ TOldObject }

procedure TOldObject.Step;{@OldStepImpl}
begin
  Inc(V);
end;

{ TSections }

procedure TSections.DoAct;
begin
end;

function TSections.GetValue: Integer;
begin
  Result := CPriv + Ord(FKind) + FAfter;
end;

function TSections.GetCell(ARow, ACol: Integer): Integer;
begin
  Result := ARow + ACol;
end;

function TSections.GetIndexed(AIndex: Integer): Integer;
begin
  Result := AIndex;
end;

procedure TSections.Long({@LongImpl}
  A: Integer;
  var C: Integer;
  const B: string);
begin
  C := A;
end;{@LongImplEnd}

procedure TSections.Long;{@LongImpl2}
begin
end;

function TSections.Generic<T>(const A: T): T;{@GenericImpl}
begin
  Result := A;
end;

{ TManaged }

class operator TManaged.Initialize(out Dest: TManaged);
begin
  Dest.H := 0;
end;

class operator TManaged.Finalize(var Dest: TManaged);
begin
end;

constructor TManaged.Create(AH: Integer);{@RecCtorImpl}
begin
  H := AH;
end;

{ TGenRec<T> }

class operator TGenRec<T>.Implicit(const A: T): TGenRec<T>;{@GenOpImpl}
begin
  Result.V := A;
end;{@GenOpImplEnd}

{ TOuter<T>.TInner<U> }

procedure TOuter<T>.TInner<U>.Mix(const A: T; const B: U);{@MixImpl}
begin
end;{@MixImplEnd}

begin{@OldInit}
  GInit := CA + CB;
{@OldInitEnd}end.
