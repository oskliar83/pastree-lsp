program UniErrApp;
// The unicode audit's errors: every one stands right of a Cyrillic letter,
// an ideograph or a surrogate pair. dcc32 reports, in this order:
//   UniErr.pas(14) E2003 Undeclared identifier: '值3'
//   UniErr.pas(15) E2010 Incompatible types: 'Integer' and 'string'
//   UniErr.pas(16) E2010 Incompatible types: 'string' and 'Integer'
{$APPTYPE CONSOLE}
uses
  UniErr in 'UniErr.pas';

begin
  Ошибки;
end.
