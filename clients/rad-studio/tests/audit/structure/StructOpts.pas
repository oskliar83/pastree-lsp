unit StructOpts;

// Audit fixture (structure): the compiler options in effect at a position
// (pastree/optionsAt). Each marker sits on a constant between two
// directives. What dcc 37.0 has in force there was read from a scratch copy
// that tests every switch with IFOPT at the marker and prints the size of
// an enumeration and of a record declared there.

interface

const
  O0 = 0;{@o0}
{$R+}
  O1 = 1;{@o1}
{$Q+,O-}
  O2 = 2;{@o2}
{$RANGECHECKS OFF}
  O3 = 3;{@o3}
{$PUSHOPT}
{$R+}
{$OVERFLOWCHECKS OFF}
{$OPTIMIZATION ON}
  O4 = 4;{@o4}
{$POPOPT}
  O5 = 5;{@o5}
{$Z4}
  O6 = 6;{@o6}
{$MINENUMSIZE 2}
  O7 = 7;{@o7}
{$Z-}
{$A1}
  O8 = 8;{@o8}
{$ALIGN 4}
  O9 = 9;{@o9}
{$A+}
  O10 = 10;{@o10}
{$SCOPEDENUMS ON}
  O11 = 11;{@o11}
{$SCOPEDENUMS OFF}
{$POINTERMATH ON}
  O12 = 12;{@o12}
{$POINTERMATH OFF}
{$H-}
  O13 = 13;{@o13}
{$LONGSTRINGS ON}
{$HINTS OFF}
{$WARNINGS OFF}
{$WARN SYMBOL_DEPRECATED OFF}
  O14 = 14;{@o14}
{$HINTS ON}
{$WARNINGS ON}
{$B+}{$T+}{$J+}
  O15 = 15;{@o15}
{$BOOLEVAL OFF}
{$TYPEDADDRESS OFF}
{$WRITEABLECONST OFF}
(*$W+*)
  O16 = 16;{@o16}
{$w-}
{$IFDEF OPTS_NEVER}
  {$Q+}
  {$R+}
{$ENDIF}
  O17 = 17;{@o17}
{$IFOPT O-}
  {$I-}
{$ELSE}
  {$C-}
{$ENDIF}
  O18 = 18;{@o18}
{$I StructOpts.inc}
  O19 = 19;{@o19}
{$PUSHOPT}
{$PUSHOPT}
{$M+}
{$POPOPT}
{$V-}
  O20 = 20;{@o20}
{$POPOPT}
  O21 = 21;{@o21}
{$X+} {$R+} {$Q-}
  O22 = 22;{@o22}
{$R-}{@o23}
{$ZEROBASEDSTRINGS ON}
{$STACKFRAMES ON}
{$TYPEINFO ON}
{$ASSERTIONS OFF}
  O24 = 24;{@o24}
{$ZEROBASEDSTRINGS OFF}
{$IOCHECKS ON}
{$SAFEDIVIDE ON}
{$VARSTRINGCHECKS OFF}
{$OPENSTRINGS OFF}
{$EXTENDEDSYNTAX ON}
{$IMPORTEDDATA OFF}
  O25 = 25;{@o25}

implementation

end.
