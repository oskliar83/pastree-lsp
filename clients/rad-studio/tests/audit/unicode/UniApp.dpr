program UniApp;
// The unicode audit's project: names in Cyrillic (2 UTF-8 bytes a letter,
// one screen cell) and in CJK ideographs (3 bytes, two cells), and a
// character outside the BMP (4 bytes, a surrogate pair in UTF-16) in a
// string and in a comment. LSP counts columns in UTF-16 code units, so
// every answer right of such a character is where a byte count or a cell
// count would show. Compiles clean with dcc32 and dcc64.
{$APPTYPE CONSOLE}
uses
  UniNames in 'UniNames.pas';

begin
  if 检查 then
    Смайл;
end.
