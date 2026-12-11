unit InactiveUnit;

// Every branch holds a MESSAGE and a routine. dcc32 37.0 (Win32) prints the
// hint of each branch it compiles: the names ending "live". A branch named
// "dead" is skipped by the compiler.

interface

procedure RunInactive;

implementation

{$IFDEF MSWINDOWS}
{$MESSAGE HINT 'r01 live'}
{@r01}procedure R01; begin end;
{$ELSE}
{$MESSAGE HINT 'r02 dead'}
{@r02}procedure R02; begin end;
{$ENDIF}

{$IFNDEF MSWINDOWS}
{$MESSAGE HINT 'r03 dead'}
{@r03}procedure R03; begin end;
{$ELSE}
{$MESSAGE HINT 'r04 live'}
{@r04}procedure R04; begin end;
{$ENDIF}

{$IFDEF CPUX86}
{$MESSAGE HINT 'r05 live'}
{@r05}procedure R05; begin end;
{$ENDIF}

{$IFDEF CPUX64}
{$MESSAGE HINT 'r06 dead'}
{@r06}procedure R06; begin end;
{$ENDIF}

{$IF Defined(WIN32) and not Defined(WIN64)}
{$MESSAGE HINT 'r07 live'}
{@r07}procedure R07; begin end;
{$ELSEIF Defined(WIN64)}
{$MESSAGE HINT 'r08 dead'}
{@r08}procedure R08; begin end;
{$ELSE}
{$MESSAGE HINT 'r09 dead'}
{@r09}procedure R09; begin end;
{$IFEND}

{$IF CompilerVersion >= 37}
{$MESSAGE HINT 'r10 live'}
{@r10}procedure R10; begin end;
{$ELSE}
{$MESSAGE HINT 'r11 dead'}
{@r11}procedure R11; begin end;
{$ENDIF}

{$IF CompilerVersion < 20.0}
{$MESSAGE HINT 'r12 dead'}
{@r12}procedure R12; begin end;
{$ELSEIF CompilerVersion < 30.0}
{$MESSAGE HINT 'r13 dead'}
{@r13}procedure R13; begin end;
{$ELSEIF CompilerVersion < 99.0}
{$MESSAGE HINT 'r14 live'}
{@r14}procedure R14; begin end;
{$ELSE}
{$MESSAGE HINT 'r15 dead'}
{@r15}procedure R15; begin end;
{$ENDIF}

{$DEFINE LOCAL_A}
{$IFDEF LOCAL_A}
{$MESSAGE HINT 'r16 live'}
{@r16}procedure R16; begin end;
{$ENDIF}
{$UNDEF LOCAL_A}
{$IFDEF LOCAL_A}
{$MESSAGE HINT 'r17 dead'}
{@r17}procedure R17; begin end;
{$ENDIF}

// a DEFINE inside a dead branch does not define
{$IFDEF NO_SUCH_SYMBOL}
{$DEFINE FROM_DEAD}
{$MESSAGE HINT 'r18 dead'}
{@r18}procedure R18; begin end;
  {$IFDEF MSWINDOWS}
  {$MESSAGE HINT 'r19 dead'}
  {@r19}procedure R19; begin end;
  {$ELSE}
  {$MESSAGE HINT 'r20 dead'}
  {@r20}procedure R20; begin end;
  {$ENDIF}
{$ENDIF}
{$IFDEF FROM_DEAD}
{$MESSAGE HINT 'r21 dead'}
{@r21}procedure R21; begin end;
{$ELSE}
{$MESSAGE HINT 'r22 live'}
{@r22}procedure R22; begin end;
{$ENDIF}

// nested, the outer one live
{$IFDEF MSWINDOWS}
  {$IFDEF NO_SUCH_SYMBOL}
  {$MESSAGE HINT 'r23 dead'}
  {@r23}procedure R23; begin end;
  {$ELSE}
  {$MESSAGE HINT 'r24 live'}
  {@r24}procedure R24; begin end;
  {$ENDIF}
{$MESSAGE HINT 'r25 live'}
{@r25}procedure R25; begin end;
{$ENDIF}

{$IFOPT R+}
{$MESSAGE HINT 'r26 dead'}
{@r26}procedure R26; begin end;
{$ELSE}
{$MESSAGE HINT 'r27 live'}
{@r27}procedure R27; begin end;
{$ENDIF}

{$R+}
{$IFOPT R+}
{$MESSAGE HINT 'r28 live'}
{@r28}procedure R28; begin end;
{$ENDIF}
{$R-}
{$IFOPT R-}
{$MESSAGE HINT 'r29 live'}
{@r29}procedure R29; begin end;
{$ENDIF}

type
  TKind = (kOne, kTwo);

const
  Level = 3;
  Flag = True;
  NoFlag = False;
  Ratio = 1.5;

{$IF Level > 2}
{$MESSAGE HINT 'r30 live'}
{@r30}procedure R30; begin end;
{$ELSE}
{$MESSAGE HINT 'r31 dead'}
{@r31}procedure R31; begin end;
{$IFEND}

{$IF Declared(Level) and Flag}
{$MESSAGE HINT 'r32 live'}
{@r32}procedure R32; begin end;
{$IFEND}

{$IF Declared(NoSuchName)}
{$MESSAGE HINT 'r33 dead'}
{@r33}procedure R33; begin end;
{$IFEND}

{$IF SizeOf(Pointer) = 4}
{$MESSAGE HINT 'r34 live'}
{@r34}procedure R34; begin end;
{$ELSE}
{$MESSAGE HINT 'r35 dead'}
{@r35}procedure R35; begin end;
{$IFEND}

{$IF Defined(UNICODE) and (SizeOf(Char) = 2) or False}
{$MESSAGE HINT 'r36 live'}
{@r36}procedure R36; begin end;
{$IFEND}

{$IFDEF DEBUG}
{$MESSAGE HINT 'r37 dead'}
{@r37}procedure R37; begin end;
{$ENDIF}

{$IFDEF CONDITIONALEXPRESSIONS}
{$MESSAGE HINT 'r38 live'}
{@r38}procedure R38; begin end;
{$ENDIF}

{$IFDEF VER370}
{$MESSAGE HINT 'r39 live'}
{@r39}procedure R39; begin end;
{$ENDIF}

{$IFDEF VER360}
{$MESSAGE HINT 'r40 dead'}
{@r40}procedure R40; begin end;
{$ENDIF}

{$DEFINE OUTER_DEF}
{$I Regions.inc}

{$IFDEF FROM_INC}
{$MESSAGE HINT 'r41 live'}
{@r41}procedure R41; begin end;
{$ELSE}
{$MESSAGE HINT 'r42 dead'}
{@r42}procedure R42; begin end;
{$ENDIF}

// dead code may hold anything: it is not compiled
{$IFDEF NO_SUCH_SYMBOL}
procedure Broken(;
var X: NoSuchType = 'unterminated;
  Undeclared := 1 +;
{$ENDIF}

{$IF False}
this is not Pascal at all {$MESSAGE ERROR 'dead error'}
{$IFEND}

{$IFDEF ASSEMBLER} {$MESSAGE HINT 'r43 live'} {$ENDIF}
{$IFDEF CPU386} {$MESSAGE HINT 'r44 live'} {$ENDIF}
{$IFDEF CPUARM} {$MESSAGE HINT 'r45 dead'} {$ENDIF}
{$IFDEF CONSOLE} {$MESSAGE HINT 'r46 live'} {$ENDIF}
{$IFDEF NATIVECODE} {$MESSAGE HINT 'r47 live'} {$ENDIF}
{$IFDEF LINUX} {$MESSAGE HINT 'r48 dead'} {$ENDIF}
{$IFDEF POSIX} {$MESSAGE HINT 'r49 dead'} {$ENDIF}
{$IFDEF CPU32BITS} {$MESSAGE HINT 'r50 live'} {$ENDIF}
{$IF RTLVersion >= 37} {$MESSAGE HINT 'r51 live'} {$IFEND}
{$IF Defined(DCC) and Declared(CompilerVersion)} {$MESSAGE HINT 'r52 live'} {$IFEND}
{$IF High(Integer) > 0} {$MESSAGE HINT 'r53 live'} {$IFEND}
{$IF not Flag} {$MESSAGE HINT 'r54 dead'} {$IFEND}
{$IF (Level = 3) xor Flag} {$MESSAGE HINT 'r55 dead'} {$IFEND}
{$IF not (Flag)} {$MESSAGE HINT 'r56 dead'} {$IFEND}
{$IF not NoFlag} {$MESSAGE HINT 'r57 live'} {$IFEND}
{$IF Trunc(Ratio) = 1} {$MESSAGE HINT 'r58 live'} {$IFEND}
{$IF TKind(1) = kTwo} {$MESSAGE HINT 'r59 live'} {$IFEND}
{$IFOPT Z1} {$MESSAGE HINT 'r60 live'} {$ENDIF}
{$IFOPT A8} {$MESSAGE HINT 'r61 live'} {$ENDIF}
{$IF Flag and not NoFlag} {$MESSAGE HINT 'r62 live'} {$IFEND}
{$IF Flag and not Flag} {$MESSAGE HINT 'r63 dead'} {$IFEND}

procedure RunInactive;
begin
  R01; R04; R05; R07; R10; R14; R16; R22; R24; R25; R27; R28; R29; R30;
  R32; R34; R36; R38; R39; R41; Inc01; Inc03;
end;

end.
