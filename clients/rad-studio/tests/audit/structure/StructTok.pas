unit StructTok;

// Audit fixture (structure): every identifier role, for
// textDocument/semanticTokens. A marker stands right before the token a
// case asks about, so the token's column is the marker's `col`.

interface

uses
  {@usesBase}StructBase;

type
  {@declKind}TKind = ({@declNone}kdNone, kdSome);

  TWidget = class;
  TWidgetClass = class of {@classOf}TWidget;

  {@declAttr}MarkAttribute = class({@attrBase}TCustomAttribute)
  public
    constructor Create(const AName: {@builtinString}string);
  end;

  {@declIntf}IThing = interface
    procedure {@declIntfMethod}Act;
  end;

  {@declRec}TRec = record
    {@declField}F: {@builtinInt}Integer;
  end;

  PRec = ^{@ptrTo}TRec;

  [{@attrUse}Mark('w')]
  {@declWidget}TWidget = class({@ancestor}TBase, {@implIntf}IThing)
  private
    FKind: {@fieldType}TKind;
    FRec: TRec;
    function GetKind: TKind;
  public
    procedure Act;
    class function Make: {@resultType}TWidget;
    // A PROPERTY spelled like the type TRec: in TWidget's methods the bare
    // name is the property.
    property {@declPropNamesake}TRec: Integer read FRec.F;
    property {@declProp}Kind: TKind read GetKind;
  end;

  EWidgetError = class({@rtlAncestor}TObject)
  end;

  {@declGeneric}TList<{@declTypeParam}T: class> = class
    FItem: {@typeParamUse}T;
    function First: T;
  end;

  TKeeper<T: {@constraint}TBase> = class
  end;

  TWidgetList = TList<{@genericArgDecl}TWidget>;

  TWidgetHelper = class helper for {@helperFor}TWidget
    function Twice: Integer;
  end;

const
  {@declConst}CLimit = 10;

var
  {@declGlobal}GWidget: TWidget;

function {@declFunc}UseAll({@declParam}AWidget: TWidget; const AName: string): Integer;
function Multi(
  A: {@multi1}TWidget;
  B: {@multi2}TKind): {@multi3}TRec;

implementation

constructor MarkAttribute.Create(const AName: string);
begin
  inherited Create;
end;

function TWidget.GetKind: TKind;
begin
  Result := {@fieldUse}FKind;
end;

procedure {@implOwner}TWidget.{@implMethod}Act;
begin
  FKind := {@enumUse}kdSome;
  FRec.F := {@propNamesakeUse}TRec;
end;

class function TWidget.Make: TWidget;
begin
  Result := nil;
end;

function TList<{@implTypeParam}T>.First: T;
begin
  Result := FItem;
end;

function TWidgetHelper.Twice: Integer;
begin
  Result := 2;
end;

// A PARAMETER spelled like the type TWidget.
function ParamShadow({@declParamNamesake}TWidget: Integer): Integer;
begin
  Result := {@paramNamesakeUse}TWidget;
end;

function Multi(
  A: TWidget;
  B: TKind): TRec;
begin
  Result.F := Ord(B);
end;

function UseAll(AWidget: TWidget; const AName: string): Integer;
var
  {@declLocalNamesake}TKind: Integer;
  LObj: {@rtlObject}TObject;
  LW: {@varType}TWidget;
  LCls: TWidgetClass;
  LList: TWidgetList;
  LRec: {@unitQual}StructTok.{@unitQualType}TRec;
  LBase: {@otherUnit}StructBase.{@otherUnitType}TBase;
  LP: PRec;
  LNs: TNamesake;
  LI: IThing;
begin
  {@localNamesakeUse}TKind := 1;
  LObj := {@paramUse}AWidget;
  LW := {@cast}TWidget(LObj);
  if LObj is {@isType}TWidget then
    LW := LObj as {@asType}TWidget;
  LW := {@classCall}TWidget.{@classMethodUse}Make;
  LCls := {@classRef}TWidget;
  LList := TList<{@genericArg}TWidget>.Create;
  LRec.F := SizeOf({@sizeOf}TRec) + SizeOf({@sizeOfBuiltin}Integer);
  LP := @LRec;
  LBase := LW;
  LNs := TNamesake.{@rtlCreate}Create;
  Result := LNs.{@methodNamesakeUse}TWidget + TKind + {@constUse}CLimit;
  try
    LW.Act;
  except
    on {@excVar}E: {@excType}EWidgetError do
      Result := 0;
  end;
  {@lineComment}// TWidget in a line comment
  {@braceComment}{ TWidget in a brace comment }
  if {@beforeString}AName =
    {@inString}'TWidget' then
    Result := Length(AName) + Ord(kdSome) + Ord({@unitQualEnumUnit}StructTok.{@unitQualEnum}kdNone);
  LI := LW;
  LI.{@intfCall}Act;
  Result := Result + LW.{@helperCall}Twice + {@castBuiltin}Integer(LW.{@propUse}Kind);
  if (LP <> nil) and (LCls <> nil) and (LList <> nil) and (LBase <> nil) then
    {@globalUse}GWidget := LW;{@beforeDead}
{$IFDEF TOK_NEVER}
  LW := TWidget.Make;{@deadLine}
{$ENDIF}
  {@typeHere}Result := Result + {@freeCall}ParamShadow(1);
end;{@useAllEnd}

{$I StructTok.inc}

end.
