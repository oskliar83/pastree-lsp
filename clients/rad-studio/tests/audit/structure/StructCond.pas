unit StructCond;

// Audit fixture (structure): inactive code and the defines in effect.
// Every branch holds one constant; its marker says what dcc 37.0 (Win32, no
// project defines) does with the line: `l...` is compiled (live), `d...` is
// not (dead). Checked by putting garbage at each marker in a scratch copy:
// a live line then fails to compile, a dead one does not.

interface

{$DEFINE COND_ON}{@defOn}
{$I StructCond.inc}

const
  C0 = 0;{@l0}
{$IFDEF COND_ON}
  C1 = 1;{@l1}
{$ELSE}
  C1 = -1;{@d1}
{$ENDIF}
{$IFNDEF COND_ON}
  C2 = -2;{@d2}
{$ELSE}
  C2 = 2;{@l2}
{$ENDIF}
{$IFDEF COND_OFF}
  C3 = -3;{@d3}
  {$IFDEF COND_ON}
  C3a = -31;{@d3a}
  {$ELSE}
  C3b = -32;{@d3b}
  {$ENDIF}
  {$DEFINE COND_DEAD_DEFINE}{@defDead}
{$ELSE}
  C3 = 3;{@l3}
  {$IFDEF COND_OFF}
  C3c = -33;{@d3c}
  {$ELSE}
  C3c = 33;{@l3c}
  {$ENDIF}
{$ENDIF}
{$IFDEF COND_DEAD_DEFINE}
  C3d = -34;{@d3d}
{$ENDIF}
{$IF Defined(COND_ON) and not Defined(COND_OFF)}
  C4 = 4;{@l4}
{$ELSEIF Defined(COND_ON)}
  C4 = -4;{@d4a}
{$ELSE}
  C4 = -44;{@d4b}
{$IFEND}
{$IF Defined(COND_OFF)}
  C5 = -5;{@d5a}
{$ELSEIF CompilerVersion = 37.0}
  C5 = 5;{@l5}
{$ELSEIF True}
  C5 = -55;{@d5b}
{$ELSE}
  C5 = -555;{@d5c}
{$ENDIF}
{$IF CompilerVersion > 37.0}
  C6 = -6;{@d6}
{$ELSE}
  C6 = 6;{@l6}
{$ENDIF}
{$IF CompilerVersion >= 37}
  C7 = 7;{@l7}
{$ELSE}
  C7 = -7;{@d7}
{$ENDIF}
{$IF RTLVersion < 37.0}
  C8 = -8;{@d8}
{$ELSE}
  C8 = 8;{@l8}
{$ENDIF}
{$IF (CompilerVersion >= 36.0) and (RTLVersion >= 36.0) and Defined(MSWINDOWS)}
  C9 = 9;{@l9}
{$ELSE}
  C9 = -9;{@d9}
{$ENDIF}
{$IF Declared(C0) and (C1 = 1)}
  C10 = 10;{@l10}
{$ELSE}
  C10 = -10;{@d10}
{$ENDIF}
{$IF Declared(CNoSuchName)}
  C11 = -11;{@d11}
{$ELSE}
  C11 = 11;{@l11}
{$ENDIF}
{$IF SizeOf(Pointer) = 4}
  C12 = 12;{@l12}
{$ELSE}
  C12 = -12;{@d12}
{$ENDIF}
{$IFDEF COND_FROM_INC}
  C13 = 13;{@l13}
{$ELSE}
  C13 = -13;{@d13}
{$ENDIF}
{$IFOPT R+}
  C14 = -14;{@d14}
{$ELSE}
  C14 = 14;{@l14}
{$ENDIF}
{$R+}
{$IFOPT R+}
  C15 = 15;{@l15}
{$ELSE}
  C15 = -15;{@d15}
{$ENDIF}
{$R-}
{$IFDEF MSWINDOWS}
  C16 = 16;{@l16}
{$ENDIF}
{$IFDEF WIN32}
  C17 = 17;{@l17}
{$ENDIF}
{$IFDEF WIN64}
  C18 = -18;{@d18}
{$ENDIF}
{$IFDEF CPUX86}
  C19 = 19;{@l19}
{$ENDIF}
{$IFDEF CPUX64}
  C20 = -20;{@d20}
{$ENDIF}
{$IFDEF LINUX}
  C21 = -21;{@d21}
{$ENDIF}
{$IFDEF VER370}
  C22 = 22;{@l22}
{$ENDIF}
{$IFDEF VER360}
  C23 = -23;{@d23}
{$ENDIF}
{$IFDEF UNICODE}
  C24 = 24;{@l24}
{$ENDIF}
{$IFDEF CONDITIONALEXPRESSIONS}
  C25 = 25;{@l25}
{$ENDIF}
{$IFDEF DEBUG}
  C26 = -26;{@d26}
{$ENDIF}
{$IFDEF CPU386}
  C27 = 27;{@l27}
{$ENDIF}
{$IFDEF ASSEMBLER}
  C28 = 28;{@l28}
{$ENDIF}
{$IFDEF cond_on}
  C29 = 29;{@l29}
{$ENDIF}
{$UNDEF COND_ON}{@undefOn}
{$IFDEF COND_ON}
  C30 = -30;{@d30}
{$ELSE}
  C30 = 30;{@l30}
{$ENDIF}
{$DEFINE COND_OFF}{@defOff}
{$IFDEF COND_OFF}
  C31 = 31;{@l31}
{$ENDIF}
{$UNDEF COND_OFF}{@undefOff}
{$IF Defined(COND_OFF) or Defined(COND_ON)}
  C32 = -32;{@d32}
{$IFEND}
{$IFDEF STRUCT_PROJECT_DEFINE}
  C33 = -33;{@d33}
{$ELSE}
  C33 = 33;{@l33}
{$ENDIF}
{$IF not Defined(COND_ON)} C34 = 34;{@l34} {$ELSE} C34 = -34; {$ENDIF}
{$IFDEF COND_ON} C35 = -35; {$ELSE} C35 = 35;{@l35} {$ENDIF}

function CondSum: Integer;

implementation

function CondSum: Integer;
begin
  Result := C0;{@body0}
{$IFDEF COND_FROM_INC}
  Result := Result + C13;{@lbody}
  {$DEFINE COND_IN_BODY}{@defBody}
{$ELSE}
  Result := Result - 1;{@dbody}
{$ENDIF}
  {$IFDEF COND_IN_BODY}Inc(Result);{@lbody2}{$ENDIF}
end;{@bodyEnd}

end.
