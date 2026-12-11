unit StructOpts2;

// Audit fixture (structure): the compiler options in effect at a position,
// the harder half - directives that share a letter with a switch, unusual
// spellings, the numeric forms. Read from dcc 37.0 the same way as
// StructOpts.

interface

const
  P0 = 0;{@p0}
{$M 16384,1048576}
  P1 = 1;{@p1}
{$M+}
{$MINSTACKSIZE 16384}
  P2 = 2;{@p2}
{$M-}
{$rangechecks on}
{$Overflowchecks On}
  P3 = 3;{@p3}
{$R-,Q-}
{$R+ range checks from here}
  P4 = 4;{@p4}
{$R-}
{$Z+}
  P5 = 5;{@p5}
{$Z2}
  P6 = 6;{@p6}
{$MINENUMSIZE 1}
{$A-}
  P7 = 7;{@p7}
{$A2}
  P8 = 8;{@p8}
{$ALIGN ON}
  P9 = 9;{@p9}
{$A4,Z4,R+}
  P10 = 10;{@p10}
{$A8,Z1,R-}
{$DEBUGINFO OFF}
{$LOCALSYMBOLS OFF}
{$REFERENCEINFO OFF}
{$STACKCHECKS ON}
  P11 = 11;{@p11}
{$D+,L+,Y+,S-}
{$YD}
  P12 = 12;{@p12}
{$Y+}
{$O-}{$O+}{$O-}
  P13 = 13;{@p13}
{$O+}
{$WARN SYMBOL_PLATFORM OFF}
{$DEFINE OPTS2_ON}
{$IFDEF OPTS2_ON}{$B+}{$ELSE}{$T+}{$ENDIF}
  P14 = 14;{@p14}
{$B-}
{$IF Defined(OPTS2_OFF)}
  {$J+}
{$ELSEIF Defined(OPTS2_ON)}
  {$G-}
{$ELSE}
  {$X-}
{$IFEND}
  P15 = 15;{@p15}
{$G+}
{$PUSHOPT}{$R+}{$POPOPT}{$PUSHOPT}{$Q+}
  P16 = 16;{@p16}
{$POPOPT}
  P17 = 17;{@p17}
{ $R+ a comment: a blank after the brace }
// {$Q+} in a line comment
  P18 = 18;{@p18}
{$VARPROPSETTER ON}
{$LEGACYIFEND ON}
{$RTTI EXPLICIT METHODS([vcPublic])}
  P19 = 19;{@p19}
{$VARPROPSETTER OFF}
{$LEGACYIFEND OFF}
{$RTTI INHERIT}
  P20 = 20;{@p20}

implementation

{$R+}

function Opts2Sum: Integer;
begin
  Result := P0;{@b21}
  {$Q+}
  Inc(Result);{@b22}
  {$Q-}
end;{@b23}

end.
