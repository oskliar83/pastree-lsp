unit StructRtl;

// Audit fixture (structure): conditions over what System declares, and names
// of System in type positions. Only the scenario that runs with the RTL on
// its search path asks about this unit. Markers as in StructCond: l... is
// compiled by dcc 37.0 (Win32), d... is not.

interface

type
  TRtlObject = class({@ancestor}TInterfacedObject)
  public
    FOwner: {@fieldType}TObject;
    FGuid: {@recordType}TGUID;
    constructor Create;
  end;
  TRtlClass = class of {@classOf}TObject;

const
  R0 = 0;{@l0}
{$IF Declared(System)}
  R1 = 1;{@l1}
{$ELSE}
  R1 = -1;{@d1}
{$IFEND}
{$IF System.SizeOf(Integer) = 4}
  R2 = 2;{@l2}
{$ELSE}
  R2 = -2;{@d2}
{$IFEND}
{$IF SizeOf(TGUID) = 16}
  R3 = 3;{@l3}
{$ELSE}
  R3 = -3;{@d3}
{$IFEND}
{$IF Declared(TObject) and Declared(System.TObject)}
  R4 = 4;{@l4}
{$ELSE}
  R4 = -4;{@d4}
{$IFEND}
{$IF SizeOf(TMethod) = 8}
  R5 = 5;{@l5}
{$ELSE}
  R5 = -5;{@d5}
{$IFEND}
{$IF System.MaxInt = MaxInt}
  R6 = 6;{@l6}
{$ELSE}
  R6 = -6;{@d6}
{$IFEND}
{$IF SizeOf(TTextRec) = 730}
  R7 = 7;{@l7}
{$ELSE}
  R7 = -7;{@d7}
{$IFEND}
{$IF Ord(High(TTypeKind)) > 20}
  R8 = 8;{@l8}
{$ELSE}
  R8 = -8;{@d8}
{$IFEND}
{$IF SizeOf(TInterfacedObject) = 4}
  R9 = 9;{@l9}
{$ELSE}
  R9 = -9;{@d9}
{$IFEND}
{$IF Declared(TNoSuchRtlType)}
  R10 = -10;{@d10}
{$ELSE}
  R10 = 10;{@l10}
{$IFEND}
{$IF SizeOf(TVarData) = 16}
  R11 = 11;{@l11}
{$ELSE}
  R11 = -11;{@d11}
{$IFEND}
{$IF System.RTLVersion >= 37}
  R12 = 12;{@l12}
{$ELSE}
  R12 = -12;{@d12}
{$IFEND}

implementation

constructor TRtlObject.Create;
begin
  inherited {@inheritedCreate}Create;
  FOwner := {@classCall}TObject.{@rtlMethod}Create;
  if FOwner.{@rtlClassMethod}ClassName = '' then
    FOwner := nil;
end;

end.
