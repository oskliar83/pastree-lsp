unit CcSync;

// Prototype sync: every pair here is in step as dcc reads it, and several are
// spelled differently on the two sides (defaults, a parameter list left out,
// another letter case). A case retypes one header - the typed text ends in a
// line comment that hides the old one - and asks for the other half.

interface

type
  TSync = class
  public
    {@dPlain}procedure Plain(A: Integer);
    {@dDefaults}function Defaults(A: Integer = 5; const S: string = 'x'): Integer;
    {@dVirt}procedure Virt(A: Integer); virtual;
    {@dKlass}class procedure Klass(A: Integer); static;
    {@dOver}procedure Over(A: Integer); overload;
    procedure Over(const S: string); overload;
    {@dOmitted}procedure Omitted(A: Integer; const S: string);
    {@dResOmitted}function ResOmitted(A: Integer): string;
    {@dSpelled}procedure Spelled(const A: string; B: Integer);
    {@dGen}procedure Gen<T: class>(A: T);
    {@dCreate}constructor Create(AOwner: TObject);
    {@dMulti}procedure Multi(A: Integer; B: string);
    {@dMorph}procedure Morph(A: Integer);
  end;

  TSyncTwin = class
  public
    {@dTwin}procedure Plain(A: Integer);
  end;

  TSyncBox<T> = class
  public
    {@dBox}procedure Put(const A: T);
  end;

  TSyncOuter = class
  public
    type
      TSyncInner = class
      public
        {@dInner}procedure Deep(A: Integer);
      end;
  end;

  ISyncable = interface
    {@dIntf}procedure Touch(A: Integer);
  end;

{@dFree}procedure FreeSync(A: Integer);

{@outside}
implementation

{@iFwd}procedure Fwd(A: Integer); forward;

{ TSync }

{@iPlain}procedure TSync.Plain(A: Integer);
begin
  {@bPlain}
end;

{@iDefaults}function TSync.Defaults(A: Integer; const S: string): Integer;
begin
  {@bDefaults}Result := 0;
end;

{@iVirt}procedure TSync.Virt(A: Integer);
begin
end;

{@iKlass}class procedure TSync.Klass(A: Integer);
begin
end;

procedure TSync.Over(A: Integer);
begin
  {@bOver}
end;

procedure TSync.Over(const S: string);
begin
end;

{@iOmitted}procedure TSync.Omitted;
begin
  {@bOmitted}
end;

function TSync.ResOmitted;
begin
  {@bResOmitted}Result := '';
end;

procedure TSync.Spelled(const a: String; b: integer);
begin
  {@bSpelled}
end;

{@iGen}procedure TSync.Gen<T>(A: T);
begin
end;

{@iCreate}constructor TSync.Create(AOwner: TObject);
begin
end;

procedure TSync.Multi(A: Integer;
  B: string);
begin
  {@bMulti}
end;

{@iMorph}procedure TSync.Morph(A: Integer);
begin
end;

{ TSyncTwin }

procedure TSyncTwin.Plain(A: Integer);
begin
end;

{ TSyncBox<T> }

{@iBox}procedure TSyncBox<T>.Put(const A: T);
begin
end;

{ TSyncOuter.TSyncInner }

{@iInner}procedure TSyncOuter.TSyncInner.Deep(A: Integer);
begin
end;

{@iFree}procedure FreeSync(A: Integer);
begin
  Fwd(A);
end;

{@bodyFwd}procedure Fwd(A: Integer);
begin
end;

end.
