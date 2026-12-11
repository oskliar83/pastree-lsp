unit StructTok2;

// Audit fixture (structure): identifier roles, second half - type names
// inside type expressions, scoped names, namesakes across scopes - for
// textDocument/semanticTokens. A marker stands right before its token.

interface

uses
  StructBase, StructTok;

type
  {$SCOPEDENUMS ON}
  {@declScoped}TShade = (Light, Dark);
  {$SCOPEDENUMS OFF}
  TShades = set of {@setOf}TShade;
  TWidgets = array of {@arrayOf}TWidget;
  TGrid = array[{@indexType}TKind] of {@elemType}TRec;
  PWidget = ^{@ptrTarget}TWidget;
  TNotify = procedure(ASender: {@procTypeParam}TWidget) of object;
  TMaker = reference to function: {@refResult}TWidget;
  TText = type {@strongOf}string;
  TShort = {@shortString}string[10];

  TOuter = class
  public
    type
      {@declNested}TNested = class
        Tag: Integer;
      end;
  private
    FNested: {@nestedInOwner}TNested;
    FShade: TShade;
    // A FIELD spelled like the type TBase.
    {@declFieldNamesake}TBase: Integer;
    function GetShade: TShade;
    procedure SetShade(const {@declSetterParam}Value: TShade);
  public
    constructor Create;
    function Self2: {@ownResult}TOuter;
    procedure UseField;
    class function Generic1<{@declMethodTypeParam}T>(const A: {@methodTypeParamUse}T): T; static;
    property {@declPropShade}Shade: TShade read {@propGetter}GetShade write {@propSetter}SetShade;
    property Nested: TNested read {@propField}FNested;
  end;

  TDerived = class({@qualAncestor}StructTok2.TOuter)
  public
    procedure UseField;
  end;

  IWorker = interface
    procedure Work;
  end;

  TWorker = class(TInterfacedObject, IWorker)
  private
    procedure DoWork;
  public
    procedure {@resIntf}IWorker.{@resMethod}Work = {@resTarget}DoWork;
  end;

const
  {@declTypedConst}CRec: {@typedConstType}TRec = ({@recConstField}F: 1);
  CShade = {@scopedType}TShade.{@scopedValue}Dark;
  CKinds: array[TKind] of Integer = (0, 1);

function Roles(const {@declOpenArr}AItems: array of {@openArrType}TWidget): {@funcResult}Integer;

implementation

constructor TOuter.Create;
begin
  inherited {@inheritedCall}Create;
  FNested := {@nestedCtor}TNested.Create;
end;

function TOuter.GetShade: TShade;
begin
  Result := FShade;
end;

procedure TOuter.SetShade(const Value: TShade);
begin
  FShade := {@setterParamUse}Value;
end;

function TOuter.Self2: TOuter;
begin
  Result := {@selfUse}Self;
end;

procedure TOuter.UseField;
begin
  // Inside TOuter the bare name is the field, not StructBase's class.
  {@fieldNamesakeUse}TBase := 1;
  Self.{@fieldNamesakeSelf}TBase := 2;
end;

procedure TDerived.UseField;
var
  LBase: StructBase.{@qualifiedPastField}TBase;
begin
  LBase := nil;
  if LBase = nil then
    {@inheritedField}TBase := 3;
end;

procedure TWorker.DoWork;
begin
end;

class function TOuter.Generic1<T>(const A: T): T;
begin
  Result := A;
end;

function Roles(const AItems: array of TWidget): Integer;
type
  {@declLocalType}TLocal = record
    L: Integer;
  end;
const
  {@declLocalConst}CLocalMax = 3;
label
  {@declLabel}Finish;
var
  LShade: TShade;
  LOuter: {@outerType}TOuter;
  LNested: {@nestedQual}TOuter.{@nestedType}TNested;
  LLocal: {@localTypeUse}TLocal;
  LKind: TKind;
  LMaker: TMaker;
  LText: TText;
  LIndex: Integer;
  LGrid: TGrid;
  LPtr: PWidget;
begin
  Result := {@lengthCall}Length({@openArrUse}AItems);
  LShade := {@scopedUseType}TShade.{@scopedUseValue}Light;
  if LShade in [TShade.Light, TShade.Dark] then
    Inc(Result);
  LOuter := TOuter.Create;
  LNested := LOuter.{@propChain}Nested;
  LNested.{@nestedFieldUse}Tag := Ord({@highArg}High({@highType}TKind));
  with {@withTarget}LNested do
    {@withMember}Tag := Tag + 1;
  LLocal.L := {@localConstUse}CLocalMax;
  LKind := {@enumCast}TKind(1);
  case LKind of
    {@caseLabel}kdNone: Result := 0;
    kdSome: Result := 1;
  end;
  LMaker := function: {@anonResult}TWidget
    begin
      Result := {@anonTypeUse}TWidget.Make;
    end;
  LText := {@strongCast}TText('x');
  for LIndex := Ord({@lowCall}Low(TKind)) to Ord(High(TKind)) do
    LGrid[TKind(LIndex)].F := LIndex;
  LPtr := nil;
  if (LPtr = nil) and (LMaker = nil) and (LText = '') then
    goto {@gotoLabel}Finish;
  Result := Result + TOuter.{@genericCall}Generic1<{@genericCallArg}Integer>(1) + {@typedConstUse}CRec.{@typedConstField}F;
  Result := Result + SizeOf({@sizeOfVar}LGrid) + {@defaultCall}Default({@defaultArg}Integer);
  LOuter.{@propWrite}Shade := {@constUseScoped}CShade;
  var {@declInline}LInline: {@inlineType}TWidget := nil;
  for var {@declForVar}LItem in AItems do
    LInline := {@forVarUse}LItem;
  if LInline <> nil then
    {@unitQualCall}StructTok.{@unitQualRoutine}UseAll(LInline, '');
{@labelSite}Finish:
  {@undeclaredLine}Result := Result + 0;
end;

end.
