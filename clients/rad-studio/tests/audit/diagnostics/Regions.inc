// Included by InactiveUnit.pas. FROM_INC is defined here, for the includer.
{$DEFINE FROM_INC}
{$IFDEF MSWINDOWS}
{$MESSAGE HINT 'i01 live'}
{@i01}procedure Inc01; begin end;
{$ELSE}
{$MESSAGE HINT 'i02 dead'}
{@i02}procedure Inc02; begin end;
{$ENDIF}
{$IFDEF OUTER_DEF}
{$MESSAGE HINT 'i03 live'}
{@i03}procedure Inc03; begin end;
{$ENDIF}
