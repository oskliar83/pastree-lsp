unit WarnSwitch;

interface

procedure RunSwitch;

implementation

procedure OldOne; deprecated;
begin
end;

procedure PlatOne; platform;
begin
end;

procedure Use(A: Integer);
begin
end;

procedure HintsOff;
var
{$HINTS OFF}
  {@w1}NeverA: Integer; // H2164 - the state at the end of the routine decides
{$HINTS ON}
  {@w2}NeverB: Integer; // H2164
begin
end;

{$HINTS OFF}
procedure HintsOffWhole;
var
  {@w3}NeverC: Integer; // none
  D: Integer;
begin
  {@w4}D := 1; // none
end;
{$HINTS ON}

procedure WarnIds(P: Pointer);
var
  U: string;
  A: AnsiString;
  N: Integer;
begin
  A := 'a';
  {@w5}OldOne; // W1000
  {$WARN SYMBOL_DEPRECATED OFF}
  {@w6}OldOne; // none
  {@w7}PlatOne; // W1002
  {$WARN SYMBOL_DEPRECATED ON}
  {@w8}OldOne; // W1000
  {$WARN SYMBOL_PLATFORM OFF}
  {@w9}PlatOne; // none
  {$WARN SYMBOL_PLATFORM DEFAULT}
  {@w10}PlatOne; // W1002
  {$WARNINGS OFF}
  {@w11}OldOne; // none
  U := {@w12}A; // none
  {$WARNINGS ON}
  U := {@w13}A; // W1057
  {$WARN IMPLICIT_STRING_CAST OFF}
  U := {@w14}A; // none
  {$WARN IMPLICIT_STRING_CAST DEFAULT}
  // off unless asked for: unsafe code, and the integer conversions
  N := 0;
  N := N + PInteger{@w15}(P)^; // none
  N := N + Integer{@w16}(P); // none
  {$WARN UNSAFE_CODE ON}
  N := N + PInteger(P){@w17}^; // W1047
  {$WARN UNSAFE_CODE OFF}
  Use(N + Length(U));
end;

{$WARN NO_RETVAL OFF}
function {@w18}NoResultQuiet: Integer; // none
begin
end;
{$WARN NO_RETVAL ON}

function {@w19}NoResultLoud: Integer; // W1035
begin
end;

{$MESSAGE HINT 'a hint by directive'} {@w20}// H1054
{$MESSAGE WARN 'a warning by directive'} {@w21}// W1054
{$HINTS OFF}
{$MESSAGE HINT 'a silenced hint'} {@w22}// none
{$HINTS ON}
{$WARN MESSAGE_DIRECTIVE OFF}
{$MESSAGE WARN 'a silenced warning'} {@w23}// none
{$WARN MESSAGE_DIRECTIVE ON}
{$IFDEF NO_SUCH_SYMBOL}
{$MESSAGE WARN 'in dead code'} {@w24}// none
{$ENDIF}

procedure RunSwitch;
begin
{@x}
  HintsOff;
  HintsOffWhole;
  WarnIds(nil);
  Use(NoResultQuiet + NoResultLoud);
end;

end.
