unit DemoHoverOverload;

{ Fixture for LspClientSmoke 5c-ter: the hover of an overloaded name is the
  overload the line calls, and says how many more the name has. THoDialog
  overrides the one-parameter Run and inherits the parameterless one - a
  dialog class overriding the overload that takes a parent window is the
  shape (Alex, 2026-11-30: the bare name in an `if` showed the override). }

interface

type
  THoBase = class
    function Run: Boolean; overload; virtual;
    function Run(AParent: Integer): Boolean; overload; virtual;
    function Run(const AName: string; AParent: Integer): Boolean; overload;
    procedure Single;
  end;

  THoDialog = class(THoBase)
    function Run(AParent: Integer): Boolean; override;
  end;

procedure HoUse(ADialog: THoDialog);

implementation

function THoBase.Run: Boolean;
begin
  Result := True;
end;

function THoBase.Run(AParent: Integer): Boolean;
begin
  Result := AParent > 0;
end;

function THoBase.Run(const AName: string; AParent: Integer): Boolean;
begin
  Result := (AName <> '') and (AParent > 0);
end;

procedure THoBase.Single;
begin
end;

function THoDialog.Run(AParent: Integer): Boolean;
begin
  Result := AParent = 0;
end;

procedure HoUse(ADialog: THoDialog);
begin
  if ADialog.Run then
    ADialog.Single;
  while ADialog.Run(7) do
    Break;
end;

end.
