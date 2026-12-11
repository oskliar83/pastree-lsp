unit StructCond2;

// Audit fixture (structure): inactive code, the harder half - conditions
// over constant expressions, and dead text that only looks like a
// directive. Markers as in StructCond: `l...` is compiled by dcc 37.0
// (Win32), `d...` is not; read from a scratch copy with garbage at each
// marker.

interface

uses
  StructBase;

type
  TPairRec = record
    A: Byte;
    B: Integer;
  end;
  TPackedRec = packed record
    A: Byte;
    B: Integer;
  end;
  TSmall = (smA, smB, smC);

const
  CNum = 7;
  CStr = 'abc';
  CFlag = True;
  CFlt = 1.5;
  CSet = [1, 3];
  CArr: array[0..2] of Integer = (1, 2, 3);
  K0 = 0;{@l0}
{$IF CNum > 5}
  K1 = 1;{@l1}
{$ELSE}
  K1 = -1;{@d1}
{$IFEND}
{$IF CStr = 'abc'}
  K2 = 2;{@l2}
{$ELSE}
  K2 = -2;{@d2}
{$IFEND}
{$IF CFlag and (CNum + 1 = 8)}
  K3 = 3;{@l3}
{$ELSE}
  K3 = -3;{@d3}
{$IFEND}
{$IF SizeOf(TPairRec) = 8}
  K4 = 4;{@l4}
{$ELSE}
  K4 = -4;{@d4}
{$IFEND}
{$IF SizeOf(TPackedRec) = 8}
  K5 = -5;{@d5}
{$ELSE}
  K5 = 5;{@l5}
{$IFEND}
{$IF SizeOf(TSmall) = 1}
  K6 = 6;{@l6}
{$ELSE}
  K6 = -6;{@d6}
{$IFEND}
{$IF High(TSmall) = smC}
  K7 = 7;{@l7}
{$ELSE}
  K7 = -7;{@d7}
{$IFEND}
{$IF Declared(TBase) and Declared(StructBase.TNamesake)}
  K8 = 8;{@l8}
{$ELSE}
  K8 = -8;{@d8}
{$IFEND}
{$IF SizeOf(Char) = 2}
  K9 = 9;{@l9}
{$ELSE}
  K9 = -9;{@d9}
{$IFEND}
{$IF SizeOf(Extended) = 10}
  K10 = 10;{@l10}
{$ELSE}
  K10 = -10;{@d10}
{$IFEND}
{$IF High(Integer) = 2147483647}
  K11 = 11;{@l11}
{$ELSE}
  K11 = -11;{@d11}
{$IFEND}
{$IF (CNum shl 2 = 28) and (CNum mod 4 = 3) and (CNum div 2 = 3)}
  K12 = 12;{@l12}
{$ELSE}
  K12 = -12;{@d12}
{$IFEND}
{$IF Ord(smB) = 1}
  K13 = 13;{@l13}
{$ELSE}
  K13 = -13;{@d13}
{$IFEND}
{$IF Length(CStr) = 3}
  K14 = 14;{@l14}
{$ELSE}
  K14 = -14;{@d14}
{$IFEND}
{$IF SizeOf(NativeInt) = SizeOf(Pointer)}
  K15 = 15;{@l15}
{$ELSE}
  K15 = -15;{@d15}
{$IFEND}
{$IF CompilerVersion < 37.0}
  K16 = -16;{@d16}
{$ELSEIF Declared(CNoSuch)}
  K16 = -160;{@d16a}
{$ELSEIF CNum = 7}
  K16 = 16;{@l16}
{$ELSE}
  K16 = -1600;{@d16b}
{$IFEND}
(*$IFDEF COND2_NEVER*)
  K17 = -17;{@d17}
(*$ELSE*)
  K17 = 17;{@l17}
(*$ENDIF*)
{$ifdef cond2_never}
  K18 = -18;{@d18}
{$else}
  K18 = 18;{@l18}
{$endif}
{$IFDEF COND2_NEVER}
  // {$ENDIF} in a line comment of a dead branch
  K19 = -19;{@d19}
  KStr = 'it''s {$ENDIF} in a string';{@d19a}
  { a brace comment in dead code }
  K19b = -190;{@d19b}
{$ENDIF}
  K19 = 19;{@l19}
{$IFNDEF COND2_NEVER}
  K20 = 20;{@l20}
  // {$ELSE} in a line comment of a live branch
  K20a = 200;{@l20a}
  K20s = '{$ELSE}';{@l20s}
{$ELSE}
  K20 = -20;{@d20}
{$ENDIF}
{ $IFDEF COND2_NEVER - a blank after the brace: a comment, not a directive }
  K21 = 21;{@l21}
{$IFDEF COND2_NEVER} K22 = -22; {$ELSE} K22 = 22;{@l22} {$ENDIF} K22a = 220;{@l22a}
{$IF Defined(COND2_NEVER) or
     (CNum = 7)}
  K23 = 23;{@l23}
{$ELSE}
  K23 = -23;{@d23}
{$IFEND}
{$IFDEF COND2_NEVER}
  {$IF CNum = 7}
  K24 = -24;{@d24}
  {$IFEND}
  {$IFOPT R-}
  K24a = -240;{@d24a}
  {$ENDIF}
{$ELSE}
  K24 = 24;{@l24}
{$ENDIF}
{$IFDEF MSWINDOWS}{$IFDEF CPUX86}
  K25 = 25;{@l25}
{$ENDIF}{$ENDIF}
{$IF NOT DEFINED(COND2_NEVER) AND DEFINED(MSWINDOWS)}
  K26 = 26;{@l26}
{$IFEND}
{$IF Defined(MSWINDOWS) xor Defined(CPUX86)}
  K27 = -27;{@d27}
{$IFEND}
{$IF 1.5 > 1}
  K28 = 28;{@l28}
{$IFEND}
{$IF not CFlag}
  K29 = -29;{@d29}
{$IFEND}
{$IF CNum in [1, 7]}
  K30 = 30;{@l30}
{$ELSE}
  K30 = -30;{@d30}
{$IFEND}
{$IF not (CFlag)}
  K31 = -31;{@d31}
{$ELSE}
  K31 = 31;{@l31}
{$IFEND}
{$IF CFlag = not CFlag}
  K32 = -32;{@d32}
{$ELSE}
  K32 = 32;{@l32}
{$IFEND}
{$IF TSmall(2) = smC}
  K33 = 33;{@l33}
{$ELSE}
  K33 = -33;{@d33}
{$IFEND}
{$IF Char(65) = 'A'}
  K34 = 34;{@l34}
{$ELSE}
  K34 = -34;{@d34}
{$IFEND}
{$IF Byte('A') = 65}
  K35 = 35;{@l35}
{$ELSE}
  K35 = -35;{@d35}
{$IFEND}
{$IF Trunc(CFlt) = 1}
  K36 = 36;{@l36}
{$ELSE}
  K36 = -36;{@d36}
{$IFEND}
{$IF Round(2.5) = 2}
  K37 = 37;{@l37}
{$ELSE}
  K37 = -37;{@d37}
{$IFEND}
{$IF Hi($1234) = $12}
  K38 = 38;{@l38}
{$ELSE}
  K38 = -38;{@d38}
{$IFEND}
{$IF Lo($1234) = $34}
  K39 = 39;{@l39}
{$ELSE}
  K39 = -39;{@d39}
{$IFEND}
{$IF Sqr(3) = 9}
  K40 = 40;{@l40}
{$ELSE}
  K40 = -40;{@d40}
{$IFEND}
{$IF Swap($1234) = $3412}
  K41 = 41;{@l41}
{$ELSE}
  K41 = -41;{@d41}
{$IFEND}
{$IF Pi > 3}
  K42 = 42;{@l42}
{$ELSE}
  K42 = -42;{@d42}
{$IFEND}
{$IF Int(CFlt) = 1}
  K43 = 43;{@l43}
{$ELSE}
  K43 = -43;{@d43}
{$IFEND}
{$IF Frac(CFlt) = 0.5}
  K44 = 44;{@l44}
{$ELSE}
  K44 = -44;{@d44}
{$IFEND}
{$IF CStr[1] = 'a'}
  K45 = -45;{@d45}
{$ELSE}
  K45 = 45;{@l45}
{$IFEND}
{$IF SizeOf(CArr) = 12}
  K46 = 46;{@l46}
{$ELSE}
  K46 = -46;{@d46}
{$IFEND}
{$IF SizeOf(CStr) = 4}
  K47 = 47;{@l47}
{$ELSE}
  K47 = -47;{@d47}
{$IFEND}
{$IF 3 in CSet}
  K48 = 48;{@l48}
{$ELSE}
  K48 = -48;{@d48}
{$IFEND}
{$IF Declared(System)}
  K49 = 49;{@l49}
{$ELSE}
  K49 = -49;{@d49}
{$IFEND}
{$IF NoSuchName > 1}
  K50 = 50;{@l50}
{$ELSE}
  K50 = -50;{@d50}
{$IFEND}
{$IF NoSuchName}
  K51 = -51;{@d51}
{$ELSE}
  K51 = 51;{@l51}
{$IFEND}
{$UNDEF MSWINDOWS}
{$IFDEF MSWINDOWS}
  K52 = -52;{@d52}
{$ELSE}
  K52 = 52;{@l52}
{$ENDIF}
{$DEFINE MSWINDOWS}

implementation

end.
