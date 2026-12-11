unit CcOther;

// A second used unit: `Shared` is declared here and in CcBase.

interface

type
  TOtherRec = record
    OtherX: Integer;
    OtherY: string;
  end;

const
  Shared = 'two';

var
  GOtherVar: TOtherRec;

procedure OtherProc;

implementation

procedure OtherProc;
begin
end;

end.
