unit PasTreeIdePlugin.DirectiveText;

{
  Which identifier in a line of source is a NAME INSIDE A DIRECTIVE, or the
  `inherited` keyword - the pure string tests behind the Ctrl+Click
  override's PointOnUnaskedLink (PasTreeIdePlugin.GotoDeclaration) and the
  Ctrl+hover link (PasTreeIdePlugin.CtrlHoverLink), kept apart because they
  link nothing, so LspTextSmoke can hold them to cases. Recognized: $IFDEF X, $IFNDEF X,
  $DEFINE X, $UNDEF X (the one symbol after the keyword) and every name of a
  $IF / $ELSEIF expression - a Defined(X) argument, a constant like
  CompilerVersion, a Declared(X) argument - in brace and (*$...*) spelling
  alike. (Directives are spelled without braces in these comments: a brace
  would end the comment.) Only a directive the compiler would read as one:
  not one written inside a string, after `//` or inside another comment, and
  not a quoted word of an $IF expression. One line at a time - a directive
  continued on the next line, or a comment opened on an earlier one, is not
  seen.
}

interface

uses
  System.Types;

/// <summary>
/// Locates a conditional symbol at 1-based column ACol of ALine. On success
/// AFrom/ATo bracket the identifier, ATo exclusive.
/// </summary>
function DirectiveNameAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;

/// <summary>
/// The `inherited` keyword covering 1-based ACol of ALine, AFrom/ATo
/// bracketing it (ATo exclusive) - not in a string, not after `//`, not in a
/// brace or (* *) comment opened on this line. A comment opened on an
/// earlier line is not seen (one line at a time, as above).
/// </summary>
function InheritedKeywordAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;

/// <summary>
/// A name the IDE never asks the Insight Provider to browse, with PasTree
/// selected: a conditional symbol (DirectiveNameAt - the IDE's tokenizer
/// sees a comment) or the `inherited` keyword (a reserved word). Measured on
/// 37.0, 2026-11-06: a Ctrl+Click on either reached neither
/// GetCodeInsightType nor AsyncGotoDefinitionEx, and the IDE drew no
/// Ctrl+hover underline - so the click and the underline are the plugin's
/// (PasTreeIdePlugin.GotoDeclaration, PasTreeIdePlugin.CtrlHoverLink).
/// And a name holding a non-ASCII letter (NonAsciiNameAt).
/// </summary>
function UnaskedLinkAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;

/// <summary>
/// The identifier covering 1-based ACol when it holds a letter outside
/// ASCII - `XXX` in Cyrillic - in code, not in a string or a comment of
/// this line. The IDE's own Ctrl+Click chain does not see such a name: it
/// drew no underline under it, and asked AsyncGotoDefinitionEx about char
/// 18 where the click was on char 29, or not at all (2026-12-14, a line
/// `Result := XXX(1, 2) and YYY();` with both names Cyrillic). So the click
/// and the underline are ours, as for the two cases above - and so for any
/// identifier right of a non-ASCII letter on the line, ASCII or not: the IDE
/// reads the pointer's column as UTF-8 bytes there and lands on a name to
/// the left.
/// </summary>
function NonAsciiNameAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;

/// <summary>
/// The identifier run covering 1-based ACol of S - letters, digits and
/// underscores, not digit-led - AFrom/ATo bracketing it, ATo exclusive. Purely
/// lexical: a keyword or a word in a comment is a run too. The hover hint
/// uses it to ask the server only where an answer can come from.
/// </summary>
function IdentRunAt(const S: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;

/// <summary>
/// The dotted head left of the name being typed at 1-based ACol of ALine -
/// `System.Win.` for `System.Win.Reg|` and for `System.Win.|` - or '' when
/// the name has no dot before it. Identifier segments each followed by a
/// dot, written without blanks. Code completion filters the rows the server
/// answers as whole dotted names (a `uses` clause's units) by it, since the
/// IDE filters by the last segment alone (PasTreeIdePlugin.CodeInsight,
/// UnderDottedHead).
/// </summary>
function DottedHeadBefore(const ALine: string; ACol: Integer): string;

/// <summary>
/// The x of the point AOffset characters into a run (0 = its left edge),
/// proportionally within the run's own rect by the CELLS its characters
/// take: the editor draws an East Asian wide character - a CJK ideograph,
/// a Hangul syllable, a full-width form - two cells wide, and counting
/// characters put every type colour right of one some cells too far left
/// (Alex, 2026-12-14, `function X(Y, Z: Integer): Boolean` in Chinese). An
/// offset outside the run counts one cell per character.
/// </summary>
function RunX(const ARect: TRect; const AText: string; AOffset: Integer): Integer;

/// <summary>
/// The cells the editor draws C in: 2 for an East Asian wide character,
/// 0 for the low half of a surrogate pair (the high half counts the pair),
/// 1 otherwise.
/// </summary>
function CharCells(C: Char): Integer;

/// <summary>
/// The 1-based character column of ALine holding 1-based CELL column
/// ACellCol - what the editor counts a pointer position in, a wide
/// character taking two (CharCells). Past the text one cell is one column.
/// </summary>
function CellColumnToChar(const ALine: string; ACellCol: Integer): Integer;

/// <summary>
/// The cells the first ACount characters of AText take (CharCells); a
/// character past its end counts one.
/// </summary>
function CellsOf(const AText: string; ACount: Integer): Integer;

implementation

uses
  System.SysUtils,
  System.Character;

function IsIdentStart(C: Char): Boolean;
begin
  Result := C.IsLetter or (C = '_');
end;

function IsIdentChar(C: Char): Boolean;
begin
  Result := C.IsLetterOrDigit or (C = '_');
end;

{ The identifier run covering 1-based ACol in S, or False if ACol is not on
  one. A digit-led run is not an identifier. }
function IdentRunAt(const S: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;
begin
  Result := False;
  if (ACol < 1) or (ACol > Length(S)) or not IsIdentChar(S[ACol]) then
    Exit;
  AFrom := ACol;
  while (AFrom > 1) and IsIdentChar(S[AFrom - 1]) do
    Dec(AFrom);
  if not IsIdentStart(S[AFrom]) then
    Exit;
  ATo := ACol + 1;
  while (ATo <= Length(S)) and IsIdentChar(S[ATo]) do
    Inc(ATo);
  Result := True;
end;

{ The directive - brace-dollar or (*$...*) - whose body contains 1-based ACol.
  ABodyFrom is the index of the first character after `$`, ABodyTo the
  index of the closing brace (or the * of *)), exclusive. The line is read as
  the compiler reads it, left to right: a string literal, a `//` comment and
  a comment whose first character is not `$` hold no directive, however
  much one is written inside them (the audit of 2026-12-11: `DEBUG` after
  `//`, in a string, in a brace comment was a link). A comment or a string
  opened on an earlier line is not seen. }
function DirectiveAround(const S: string; ACol: Integer;
  out ABodyFrom, ABodyTo: Integer): Boolean;
var
  I, LClose: Integer;
begin
  Result := False;
  I := 1;
  while I <= Length(S) do
  begin
    case S[I] of
      '''':
        begin
          // A string; '' inside it closes and reopens it - the same walk.
          LClose := I + 1;
          while (LClose <= Length(S)) and (S[LClose] <> '''') do
            Inc(LClose);
          I := LClose + 1;
          Continue;
        end;
      '/':
        if (I < Length(S)) and (S[I + 1] = '/') then
          Exit;   // the rest of the line is a comment
      '{':
        begin
          LClose := Pos('}', S, I + 1);
          if LClose = 0 then
            Exit;   // unterminated on this line: nothing further can match
          if (I < Length(S)) and (S[I + 1] = '$') then
          begin
            ABodyFrom := I + 2;
            ABodyTo := LClose;
            if (ACol >= ABodyFrom) and (ACol < ABodyTo) then
              Exit(True);
          end;
          I := LClose + 1;
          Continue;
        end;
      '(':
        if (I < Length(S)) and (S[I + 1] = '*') then
        begin
          LClose := Pos('*)', S, I + 2);
          if LClose = 0 then
            Exit;
          if (I + 2 <= Length(S)) and (S[I + 2] = '$') then
          begin
            ABodyFrom := I + 3;
            ABodyTo := LClose;
            if (ACol >= ABodyFrom) and (ACol < ABodyTo) then
              Exit(True);
          end;
          I := LClose + 2;
          Continue;
        end;
    end;
    Inc(I);
  end;
end;

{ Whether 1-based ACol of S lies inside a string literal that starts at or
  after AFrom and before ATo - a quoted value in an `$IF` expression. }
function InStringBetween(const S: string; AFrom, ATo, ACol: Integer): Boolean;
var
  I, LClose: Integer;
begin
  Result := False;
  I := AFrom;
  while I < ATo do
  begin
    if S[I] = '''' then
    begin
      LClose := I + 1;
      while (LClose < ATo) and (S[LClose] <> '''') do
        Inc(LClose);
      if (ACol > I) and (ACol < LClose) then
        Exit(True);
      I := LClose + 1;
      Continue;
    end;
    Inc(I);
  end;
end;

{ The word starting at AFrom (an identifier run), upper-cased; AAfter is the
  index just past it. }
function WordAt(const S: string; AFrom: Integer; out AAfter: Integer): string;
begin
  AAfter := AFrom;
  while (AAfter <= Length(S)) and IsIdentChar(S[AAfter]) do
    Inc(AAfter);
  Result := UpperCase(Copy(S, AFrom, AAfter - AFrom));
end;

function SkipBlanks(const S: string; AFrom, ALimit: Integer): Integer;
begin
  Result := AFrom;
  while (Result < ALimit) and (S[Result] <= ' ') do
    Inc(Result);
end;

function DirectiveNameAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;
var
  LBodyFrom, LBodyTo, LAfter, LArg, LNext: Integer;
  LKeyword, LWord: string;
begin
  Result := False;
  if not DirectiveAround(ALine, ACol, LBodyFrom, LBodyTo) then
    Exit;
  LKeyword := WordAt(ALine, LBodyFrom, LAfter);
  if (LKeyword = 'IFDEF') or (LKeyword = 'IFNDEF') or (LKeyword = 'DEFINE')
    or (LKeyword = 'UNDEF') then
  begin
    // Exactly one symbol, the first identifier after the keyword; the hover
    // must be on it, not on the keyword or the braces.
    LArg := SkipBlanks(ALine, LAfter, LBodyTo);
    if (LArg >= LBodyTo) or not IsIdentStart(ALine[LArg]) then
      Exit;
    if not IdentRunAt(ALine, LArg, AFrom, ATo) then
      Exit;
    Result := (ACol >= AFrom) and (ACol < ATo) and (ATo <= LBodyTo);
    Exit;
  end;
  if (LKeyword = 'IF') or (LKeyword = 'ELSEIF') then
  begin
    // Any NAME of the expression: a Defined(X) argument, a constant
    // (CompilerVersion), a Declared(X) or SizeOf(T) argument - the server
    // answers each (PasTree's DefineAt and IfNameAt). Not an operator word,
    // and not a callee (Defined, Declared, SizeOf - a word followed by `(`).
    if not IdentRunAt(ALine, ACol, AFrom, ATo) then
      Exit;
    if (AFrom <= LAfter) or (ATo > LBodyTo) or
       InStringBetween(ALine, LAfter, LBodyTo, ACol) then
      Exit;
    LWord := UpperCase(Copy(ALine, AFrom, ATo - AFrom));
    if (LWord = 'AND') or (LWord = 'OR') or (LWord = 'NOT') or
       (LWord = 'XOR') or (LWord = 'DIV') or (LWord = 'MOD') or
       (LWord = 'SHL') or (LWord = 'SHR') or (LWord = 'IN') then
      Exit;
    LNext := SkipBlanks(ALine, ATo, LBodyTo);
    Result := (LNext >= LBodyTo) or (ALine[LNext] <> '(');
  end;
end;

{ True when 1-based ACol of S is code: not inside a string, a `//` comment,
  or a brace / (* *) comment - as far as this one line shows. }
function IsCodeAt(const S: string; ACol: Integer): Boolean;
var
  I, LClose: Integer;
begin
  I := 1;
  while (I <= Length(S)) and (I <= ACol) do
  begin
    case S[I] of
      '''':
        begin
          // A string; '' inside it is an escaped quote and continues it.
          LClose := I + 1;
          while (LClose <= Length(S)) and (S[LClose] <> '''') do
            Inc(LClose);
          if ACol <= LClose then
            Exit(False);
          I := LClose + 1;
          Continue;
        end;
      '/':
        if (I < Length(S)) and (S[I + 1] = '/') then
          Exit(False);
      '{':
        begin
          LClose := Pos('}', S, I + 1);
          if (LClose = 0) or (ACol <= LClose) then
            Exit(False);
          I := LClose + 1;
          Continue;
        end;
      '(':
        if (I < Length(S)) and (S[I + 1] = '*') then
        begin
          LClose := Pos('*)', S, I + 2);
          if (LClose = 0) or (ACol <= LClose + 1) then
            Exit(False);
          I := LClose + 2;
          Continue;
        end;
    end;
    Inc(I);
  end;
  Result := True;
end;

function InheritedKeywordAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;
begin
  Result := IdentRunAt(ALine, ACol, AFrom, ATo)
    and SameText(Copy(ALine, AFrom, ATo - AFrom), 'inherited')
    // Not `&inherited`, an identifier spelled like the keyword.
    and ((AFrom = 1) or (ALine[AFrom - 1] <> '&'))
    and IsCodeAt(ALine, AFrom);
end;

function UnaskedLinkAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;
begin
  Result := DirectiveNameAt(ALine, ACol, AFrom, ATo)
    or InheritedKeywordAt(ALine, ACol, AFrom, ATo)
    or NonAsciiNameAt(ALine, ACol, AFrom, ATo);
end;

const
  // Reserved words: a run IdentRunAt finds that names nothing.
  cReservedWords: array [0 .. 63] of string = ('and', 'array', 'as', 'asm',
    'begin', 'case', 'class', 'const', 'constructor', 'destructor',
    'dispinterface', 'div', 'do', 'downto', 'else', 'end', 'except',
    'exports', 'file', 'finalization', 'finally', 'for', 'function', 'goto',
    'if', 'implementation', 'in', 'inherited', 'initialization', 'inline',
    'interface', 'is', 'label', 'library', 'mod', 'nil', 'not', 'object',
    'of', 'or', 'packed', 'procedure', 'program', 'property', 'raise',
    'record', 'repeat', 'resourcestring', 'set', 'shl', 'shr', 'string',
    'then', 'threadvar', 'to', 'try', 'type', 'unit', 'until', 'uses', 'var',
    'while', 'with', 'xor');

function NonAsciiNameAt(const ALine: string; ACol: Integer;
  out AFrom, ATo: Integer): Boolean;
var
  LIdx: Integer;
  LWord: string;
begin
  Result := False;
  if not IdentRunAt(ALine, ACol, AFrom, ATo) then
    Exit;
  LWord := Copy(ALine, AFrom, ATo - AFrom);
  for LIdx := Low(cReservedWords) to High(cReservedWords) do
    if SameText(LWord, cReservedWords[LIdx]) then
      Exit;
  // From the line's start, not the name's: right of a non-ASCII letter the
  // IDE reads the pointer's character column as a byte column, so it
  // underlines and resolves the name some letters left of an ASCII name too.
  for LIdx := 1 to ATo - 1 do
    if Ord(ALine[LIdx]) > $7F then
      Exit(IsCodeAt(ALine, AFrom));
end;

function DottedHeadBefore(const ALine: string; ACol: Integer): string;
var
  LIdx, LSeg, LFrom: Integer;
begin
  Result := '';
  if ACol > Length(ALine) + 1 then
    ACol := Length(ALine) + 1;
  // Past the segment being typed (empty right after a dot).
  LIdx := ACol - 1;
  while (LIdx >= 1) and IsIdentChar(ALine[LIdx]) do
    Dec(LIdx);
  LFrom := LIdx + 1;
  // Then `ident.` pairs leftward; a dot with no identifier before it stops
  // the walk with the pairs already taken.
  while (LIdx >= 1) and (ALine[LIdx] = '.') do
  begin
    LSeg := LIdx - 1;
    while (LSeg >= 1) and IsIdentChar(ALine[LSeg]) do
      Dec(LSeg);
    if (LSeg = LIdx - 1) or not IsIdentStart(ALine[LSeg + 1]) then
      Break;
    LFrom := LSeg + 1;
    LIdx := LSeg;
  end;
  // LFrom is the head's first character; the segment typed starts after
  // the last dot.
  LIdx := ACol - 1;
  while (LIdx >= 1) and IsIdentChar(ALine[LIdx]) do
    Dec(LIdx);
  if LFrom <= LIdx then
    Result := Copy(ALine, LFrom, LIdx - LFrom + 1);
end;

{ Two for an East Asian wide character, one otherwise; a surrogate pair
  counts its two cells on the high half. }
function CharCells(C: Char): Integer;
begin
  case Ord(C) of
    $1100..$115F, $2E80..$303E, $3041..$33FF, $3400..$4DBF, $4E00..$9FFF,
    $A000..$A4CF, $AC00..$D7A3, $F900..$FAFF, $FE30..$FE4F, $FF00..$FF60,
    $FFE0..$FFE6, $D800..$DBFF:
      Result := 2;
    $DC00..$DFFF:
      Result := 0;
  else
    Result := 1;
  end;
end;

function CellsOf(const AText: string; ACount: Integer): Integer;
var
  LIdx: Integer;
begin
  Result := 0;
  for LIdx := 1 to ACount do
    if LIdx <= Length(AText) then
      Inc(Result, CharCells(AText[LIdx]))
    else
      Inc(Result);
end;

function RunX(const ARect: TRect; const AText: string; AOffset: Integer): Integer;
var
  LTotal, LCells: Integer;
begin
  LTotal := CellsOf(AText, Length(AText));
  if LTotal < 1 then
    Exit(ARect.Left);
  if AOffset >= 0 then
    LCells := CellsOf(AText, AOffset)
  else
    LCells := AOffset;
  // MulDiv's rounding without Winapi: this unit links nothing.
  Result := ARect.Left + Round(Int64(LCells) * ARect.Width / LTotal);
end;

function CellColumnToChar(const ALine: string; ACellCol: Integer): Integer;
var
  LIdx, LCells, LWidth: Integer;
begin
  LCells := 0;
  for LIdx := 1 to Length(ALine) do
  begin
    LWidth := CharCells(ALine[LIdx]);
    if ACellCol - 1 < LCells + LWidth then
      Exit(LIdx);
    Inc(LCells, LWidth);
  end;
  Result := Length(ALine) + 1 + (ACellCol - 1 - LCells);
end;

end.
