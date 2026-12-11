unit StructBom; interface const {@bomFirstLine}CBom = 1;

// Audit fixture (structure): a unit saved with a UTF-8 byte order mark, as
// the IDE saves by default. The mark is not text: columns start after it.

type
  {@bomType}TBomRec = record
    {@bomField}Value: {@bomBuiltin}Integer;
  end;

{$IFDEF BOM_NEVER}
const CBomDead = 0;{@bomDead}
{$ENDIF}

function {@bomFunc}BomValue(const ARec: {@bomUse}TBomRec): Integer;

implementation

function BomValue(const ARec: TBomRec): Integer;{@bomImpl}
begin
  Result := ARec.Value + CBom;
end;{@bomImplEnd}

end.
