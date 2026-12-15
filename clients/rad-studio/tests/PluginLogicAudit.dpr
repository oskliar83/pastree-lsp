program PluginLogicAudit;

// The plugin's IDE-free units, held to what the EDITOR and the COMPILER say
// is true - the audit's counterpart of LspTextSmoke, which checks that the
// same units do what they were written to do.
//
// Covered: TokenShift (the semantic tokens and the inactive-code spans carried
// onto edited text), DirectiveText (which word is a link or a hover target),
// FormatText (the server's edits over the buffer's bytes, the caret through
// them), OutlineRows (the Go To table), NavSymbols (the navigation toolbar's
// tree), DcuNames and the URI functions of LspClient.
//
// Check      - a truth the unit keeps; a failure fails the run.
// KnownLie   - a truth the unit does NOT keep today: printed as KNOWN LIE and
//              not counted. The expectation is the truthful one, so the day
//              the unit is fixed the line fails the run with "now holds" and
//              is to be turned into a Check.
//
// No server, no IDE, no file of the repository touched: one scratch file is
// written beside the exe and deleted again (the DcuNames section).
//
// Built and run by build.bat with the other harnesses.
// Exit code 1 on any failure.

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Types,
  System.IOUtils,
  System.Generics.Collections,
  PasTreeIdePlugin.TokenShift,
  PasTreeIdePlugin.DirectiveText,
  PasTreeIdePlugin.FormatText,
  PasTreeIdePlugin.OutlineRows,
  PasTreeIdePlugin.NavSymbols,
  PasTreeIdePlugin.DcuNames,
  PasTreeIdePlugin.LspClient;

var
  GFailures: Integer;
  GLies: Integer;

procedure Check(ACondition: Boolean; const AName: string);
begin
  if ACondition then
    Writeln('  [ok]   ', AName)
  else
  begin
    Writeln('  [FAIL] ', AName);
    Inc(GFailures);
  end;
end;

procedure KnownLie(ATruthHolds: Boolean; const AName: string);
begin
  if ATruthHolds then
  begin
    Writeln('  [FAIL] now holds, make it a Check: ', AName);
    Inc(GFailures);
  end
  else
  begin
    Writeln('  KNOWN LIE: ', AName);
    Inc(GLies);
  end;
end;

// ---------------------------------------------------------------------------
// TokenShift
// ---------------------------------------------------------------------------

const
  cZhe = #$0416;   // a Cyrillic capital, one UTF-16 unit, two UTF-8 bytes

// The base text of most cases: a routine with a dead $IFDEF block. The
// server's answer for it holds a `comment` token over each of rows 4 and 5,
// column 1 to the line's end (PasLsp.Server, AddInactive: one per covered
// line, clipped to the line's text).
function DeadBlockBase: TArray<string>;
begin
  Result := SplitBaseLines(
    'procedure P;'#13#10 +             // 1
    'begin'#13#10 +                    // 2
    '{$IFDEF NEVER}'#13#10 +           // 3
    '  if A then begin'#13#10 +        // 4  dead
    '  end;'#13#10 +                   // 5  dead
    '{$ENDIF}'#13#10 +                 // 6
    '  if B then begin'#13#10 +        // 7
    'end;');                           // 8
end;

// Whether base row ARow is one of ADead, the rows the answer greyed.
function DeadRow(const ADead: array of Integer; ARow: Integer): Boolean;
var
  LIdx: Integer;
begin
  Result := False;
  for LIdx := 0 to High(ADead) do
    if ADead[LIdx] = ARow then
      Exit(True);
end;

// One paint pass over ALines (the editor's text now), top to bottom, as
// SemanticPaint runs it: the hint starts at 0 and is carried along. Answers
// whether row ARow is painted as inactive code - its line was matched to a
// dead base row (ADead) and the span over that row survives the shift.
// AFirstRow is the first row the pass paints: the top of the window.
function PaintedDeadIn(const ABase: TArray<string>;
  const ADead: array of Integer; const ALines: TArray<string>; ARow: Integer;
  AFirstRow: Integer = 1): Boolean;
var
  LRow, LFrom, LTo: Integer;
  LHint: TShiftPass;
  LShift: TLineShift;
begin
  Result := False;
  LHint := Default(TShiftPass);
  for LRow := AFirstRow to ARow do
  begin
    LShift := ShiftForLine(ABase, LRow, ALines[LRow - 1], LHint);
    if LRow < ARow then
      Continue;
    if (LShift.BaseRow = 0) or not DeadRow(ADead, LShift.BaseRow) then
      Exit(False);
    Result := ShiftSpan(LShift, ALines[LRow - 1], 1,
      Length(ABase[LShift.BaseRow - 1]) + 1, LFrom, LTo);
  end;
end;

// The same over DeadBlockBase, whose dead rows are 4 and 5.
function PaintedDead(const ABase, ALines: TArray<string>;
  ARow: Integer): Boolean;
begin
  Result := PaintedDeadIn(ABase, [4, 5], ALines, ARow);
end;

procedure TestTokenShiftTruths;
var
  LBase: TArray<string>;
  LShift: TLineShift;
  LFrom, LTo, LIdx: Integer;
  LHint: TShiftPass;
  LText, LBig: string;
begin
  Writeln('TokenShift: what holds');

  LBase := SplitBaseLines('a'#13#10'b'#10'c'#13#10);
  Check((Length(LBase) = 4) and (LBase[0] = 'a') and (LBase[1] = 'b') and
    (LBase[2] = 'c') and (LBase[3] = ''),
    'SplitBaseLines: CRLF and LF both end a line, the CR dropped');
  Check(Length(SplitBaseLines('')) <= 1, 'SplitBaseLines: an empty text');

  LBase := SplitBaseLines(
    'type'#13#10 +
    '  TFoo = class'#13#10 +
    '    FItem: TBar;'#13#10 +
    '  end;');
  // `TBar` is [12, 16) on row 3.
  LHint := Default(TShiftPass);
  LShift := ShiftForLine(LBase, 3, '    FItem: TBar;', LHint);
  Check(LShift.Same and (LShift.BaseRow = 3) and
    ShiftToken(LShift, '    FItem: TBar;', 12, 16, LFrom, LTo) and
    (LFrom = 12) and (LTo = 16), 'an untouched line keeps its token');

  LHint := Default(TShiftPass);
  LText := '    FItems: TBar;';
  LShift := ShiftForLine(LBase, 3, LText, LHint);
  Check(not LShift.Same and (LShift.BaseRow = 3) and
    ShiftToken(LShift, LText, 12, 16, LFrom, LTo) and (LFrom = 13) and
    (LTo = 17) and (Copy(LText, LFrom, LTo - LFrom) = 'TBar'),
    'a character typed before the type name moves the token with it');

  LHint := Default(TShiftPass);
  LText := '    FItem: TBar; // x';
  LShift := ShiftForLine(LBase, 3, LText, LHint);
  Check(ShiftToken(LShift, LText, 12, 16, LFrom, LTo) and (LFrom = 12),
    'text typed after the type name leaves the token where it was');

  LHint := Default(TShiftPass);
  LText := '    FItem: TBaar;';
  LShift := ShiftForLine(LBase, 3, LText, LHint);
  Check(not ShiftToken(LShift, LText, 12, 16, LFrom, LTo),
    'a character typed inside the type name drops the token');

  LHint := Default(TShiftPass);
  LText := '    FItem: TBar2;';
  LShift := ShiftForLine(LBase, 3, LText, LHint);
  Check(not ShiftToken(LShift, LText, 12, 16, LFrom, LTo),
    'a character typed right after the name made another name: dropped');

  LHint := Default(TShiftPass);
  LText := '    FItem: xTBar;';
  LShift := ShiftForLine(LBase, 3, LText, LHint);
  Check(not ShiftToken(LShift, LText, 12, 16, LFrom, LTo),
    'a character typed right before the name made another name: dropped');

  LHint := Default(TShiftPass);
  LText := '    FItem: T' + cZhe + 'Bar;';
  LShift := ShiftForLine(LBase, 3, LText, LHint);
  Check(not ShiftToken(LShift, LText, 12, 16, LFrom, LTo),
    'a non-ASCII letter typed inside the name drops the token');

  // Non-ASCII BEFORE the token: columns are UTF-16 units on both sides.
  LBase := SplitBaseLines('  ' + cZhe + cZhe + ': TBar;');
  LHint := Default(TShiftPass);
  LText := '  ' + cZhe + cZhe + cZhe + ': TBar;';
  LShift := ShiftForLine(LBase, 1, LText, LHint);
  Check(ShiftToken(LShift, LText, 7, 11, LFrom, LTo) and (LFrom = 8) and
    (Copy(LText, LFrom, LTo - LFrom) = 'TBar'),
    'a Cyrillic letter typed before the name moves the token by one column');

  // A tab-indented line: the base text holds the tab as one character.
  LBase := SplitBaseLines(#9'X: TBar;');
  LHint := Default(TShiftPass);
  LText := #9#9'X: TBar;';
  LShift := ShiftForLine(LBase, 1, LText, LHint);
  Check(ShiftToken(LShift, LText, 5, 9, LFrom, LTo) and (LFrom = 6),
    'a tab typed before the name moves the token by one CHARACTER');

  // Lines inserted and deleted above.
  LBase := SplitBaseLines('one'#10'two'#10'three: TBar;'#10'four');
  LHint := Default(TShiftPass);
  LShift := ShiftForLine(LBase, 6, 'three: TBar;', LHint);
  Check(LShift.Same and (LShift.BaseRow = 3) and (LHint.Offset = -3),
    'three lines pasted above: the line is found three rows up');
  LShift := ShiftForLine(LBase, 7, 'four', LHint);
  Check(LShift.Same and (LShift.BaseRow = 4),
    'and the next line follows at the same offset');
  LHint := Default(TShiftPass);
  LShift := ShiftForLine(LBase, 1, 'three: TBar;', LHint);
  Check(LShift.Same and (LShift.BaseRow = 3) and (LHint.Offset = 2),
    'two lines deleted above: the line is found two rows down');
  LHint := Default(TShiftPass);
  LShift := ShiftForLine(LBase, 3, 'three: TBar;', LHint);
  Check(LShift.Same and (LShift.BaseRow = 3),
    'undo of an edit: the line reads as the base again and is itself');

  LHint := Default(TShiftPass);
  LShift := ShiftForLine(LBase, 2, '   ', LHint);
  Check((LShift.BaseRow = 0) and (LHint.Offset = 0),
    'a blank line carries nothing and does not move the pass');
  LHint := Default(TShiftPass);
  LShift := ShiftForLine(LBase, 0, 'one', LHint);
  Check(LShift.BaseRow = 0, 'row 0 is no row');
  LHint := Default(TShiftPass);
  LShift := ShiftForLine(nil, 1, 'one', LHint);
  Check(LShift.BaseRow = 0, 'no base text: nothing to carry');

  // A paste bigger than the search window: the line below is not found as
  // itself (documented - it waits for the answer). It must not be given a
  // token of the row it now stands on either, unless the same name is there.
  LBig := '';
  for LIdx := 1 to 300 do
    LBig := LBig + 'line' + IntToStr(LIdx) + ': TBar;'#10;
  LBase := SplitBaseLines('head'#10'unique: TFoo;'#10 + LBig);
  LHint := Default(TShiftPass);
  LText := 'unique: TFoo;';
  LShift := ShiftForLine(LBase, 260, LText, LHint);
  Check(not LShift.Same and
    not ShiftToken(LShift, LText, 9, 13, LFrom, LTo),
    '258 lines pasted above: the line is not painted with another row''s type');

  // A span goes only onto a line matched unchanged: an edited dead line
  // waits for the answer (TokenShift's header - the price of never greying
  // a live line).
  LBase := DeadBlockBase;
  LHint := Default(TShiftPass);
  LText := '  if A and C then begin';
  LShift := ShiftForLine(LBase, 4, LText, LHint);
  Check(not ShiftSpan(LShift, LText, 1, Length(LBase[3]) + 1, LFrom, LTo),
    'typing inside a dead line: no grey on it until the answer');
  Check(PaintedDead(LBase, LBase, 4) and PaintedDead(LBase, LBase, 5) and
    not PaintedDead(LBase, LBase, 3) and not PaintedDead(LBase, LBase, 7),
    'the untouched text: rows 4 and 5 are dead, the rest is not');
end;

procedure TestTokenShiftLies;
var
  LBase, LNow: TArray<string>;
begin
  Writeln('TokenShift: inactive-code grey on text the answer never described');
  LBase := DeadBlockBase;

  // 1. Enter at the end of row 7, then `  end;` typed on the new row 8. The
  //    new line is live code. Its text is the dead row 5's, three rows up -
  //    the nearest line that reads the same - so it is matched to it as
  //    "unchanged but moved" and painted with its span.
  LNow := SplitBaseLines(
    'procedure P;'#10 +
    'begin'#10 +
    '{$IFDEF NEVER}'#10 +
    '  if A then begin'#10 +
    '  end;'#10 +
    '{$ENDIF}'#10 +
    '  if B then begin'#10 +
    '  end;'#10 +                      // 8  typed now, live
    'end;');
  Check(PaintedDead(LBase, LNow, 5), 'the dead `  end;` of row 5 stays grey');
  Check(not PaintedDead(LBase, LNow, 8),
    'a live line typed below a dead block is not grey because the block '
    + 'holds a line that reads the same');

  // 2. Two statements typed above the dead block (Enter, `  X;`, Enter,
  //    `  Y;` after row 2). Row 4 now holds `  Y;`, new and live; no base line
  //    reads like it, so it is taken for an EDIT of base row 4 - the dead
  //    `  if A then begin` that stood there - and inherits its span.
  LNow := SplitBaseLines(
    'procedure P;'#10 +
    'begin'#10 +
    '  X;'#10 +                        // 3  typed now
    '  Y;'#10 +                        // 4  typed now
    '{$IFDEF NEVER}'#10 +
    '  if A then begin'#10 +
    '  end;'#10 +
    '{$ENDIF}'#10 +
    '  if B then begin'#10 +
    'end;');
  Check(PaintedDead(LBase, LNow, 6) and PaintedDead(LBase, LNow, 7),
    'the dead rows, two rows lower now, stay grey');
  Check(not PaintedDead(LBase, LNow, 4),
    'a new live line that lands on the row a dead line stood on is not grey');

  // 3. The mirror: the dead row 4 retyped to read like the live row 7. The
  //    line is dead, but it is EDITED, and nothing in its text says so: it
  //    is not taken for row 7 (that would skip the {$ENDIF} of row 6, so the
  //    pass carries no grey below it either) nor greyed as row 4. Losing the
  //    grey of an edited dead line until the answer is the price of never
  //    greying a live one - decided with the fix of the three above.
  LNow := SplitBaseLines(
    'procedure P;'#10 +
    'begin'#10 +
    '{$IFDEF NEVER}'#10 +
    '  if B then begin'#10 +           // 4  dead, edited
    '  end;'#10 +
    '{$ENDIF}'#10 +
    '  if B then begin'#10 +
    'end;');
  Check(not PaintedDead(LBase, LNow, 4) and not PaintedDead(LBase, LNow, 5),
    'a dead line edited to read like a live line nearby: no grey until the '
    + 'answer, and none below the directive the match would skip');

  // 4. A pass that starts ON an edited line. Two comment lines above the
  //    routine were deleted, then the live line after the block was edited,
  //    both before the next answer. Painted from the top of the routine, the
  //    pass learns the offset from `begin` and the line is live. Painted
  //    with that line as the FIRST of the pass - it is the top line of the
  //    window, or it alone is repainted - the offset is still 0, the line is
  //    taken for an edit of the base row with its number, a dead one, and
  //    goes grey.
  LBase := SplitBaseLines(
    '// a'#10 +                        // 1
    '// b'#10 +                        // 2
    'begin'#10 +                       // 3
    '{$IFDEF NEVER}'#10 +              // 4
    '  Dead1;'#10 +                    // 5  dead
    '  Dead2;'#10 +                    // 6  dead
    '{$ENDIF}'#10 +                    // 7
    '  Live;'#10 +                     // 8
    'end;');                           // 9
  LNow := SplitBaseLines(
    'begin'#10 +
    '{$IFDEF NEVER}'#10 +
    '  Dead1;'#10 +
    '  Dead2;'#10 +
    '{$ENDIF}'#10 +
    '  Live2;'#10 +                    // 6  live, edited
    'end;');
  Check(not PaintedDeadIn(LBase, [5, 6], LNow, 6, 1),
    'a pass from the top finds the offset first: the edited line is live');
  Check(PaintedDeadIn(LBase, [5, 6], LNow, 3, 1) and
    PaintedDeadIn(LBase, [5, 6], LNow, 4, 1),
    'and the dead rows, two rows higher now, stay grey');
  Check(not PaintedDeadIn(LBase, [5, 6], LNow, 6, 6),
    'a pass that starts on the edited live line does not paint it grey');

  // Around the fix: what a span is still carried onto, and what not.
  LBase := DeadBlockBase;
  // Enter on row 2: the block moves down one row - an insert the pass saw.
  LNow := SplitBaseLines('procedure P;'#10'begin'#10#10'{$IFDEF NEVER}'#10 +
    '  if A then begin'#10'  end;'#10'{$ENDIF}'#10'  if B then begin'#10'end;');
  Check(PaintedDead(LBase, LNow, 5) and PaintedDead(LBase, LNow, 6) and
    not PaintedDead(LBase, LNow, 4) and not PaintedDead(LBase, LNow, 8),
    'an empty line inserted above the block: the block, one row down, stays '
    + 'grey');
  // Row 2 deleted: the block moves up one row.
  LNow := SplitBaseLines('procedure P;'#10'{$IFDEF NEVER}'#10 +
    '  if A then begin'#10'  end;'#10'{$ENDIF}'#10'  if B then begin'#10'end;');
  Check(PaintedDead(LBase, LNow, 3) and PaintedDead(LBase, LNow, 4) and
    not PaintedDead(LBase, LNow, 6),
    'a line deleted above the block: the block, one row up, stays grey');
  // The {$IFDEF} line deleted: what was dead is live now.
  LNow := SplitBaseLines('procedure P;'#10'begin'#10 +
    '  if A then begin'#10'  end;'#10'{$ENDIF}'#10'  if B then begin'#10'end;');
  Check(not PaintedDead(LBase, LNow, 3) and not PaintedDead(LBase, LNow, 4),
    'the directive line deleted: the lines it ruled are not grey');
  // A directive typed above the block: the rest of the pass carries none.
  LNow := SplitBaseLines('procedure P;'#10'{$IFDEF X} begin'#10 +
    '{$IFDEF NEVER}'#10'  if A then begin'#10'  end;'#10'{$ENDIF}'#10 +
    '  if B then begin'#10'end;');
  Check(not PaintedDead(LBase, LNow, 4) and not PaintedDead(LBase, LNow, 5),
    'a directive written on an edited line above: no grey below it');
  // The dead block copied below itself: the copy is live code.
  LNow := SplitBaseLines('procedure P;'#10'begin'#10'{$IFDEF NEVER}'#10 +
    '  if A then begin'#10'  end;'#10'{$ENDIF}'#10'  if B then begin'#10 +
    '  if A then begin'#10'  end;'#10'end;');
  Check(PaintedDead(LBase, LNow, 4) and PaintedDead(LBase, LNow, 5) and
    not PaintedDead(LBase, LNow, 8) and not PaintedDead(LBase, LNow, 9),
    'the dead lines copied below the block: the copies are not grey');
  // ... and above it, before the {$IFDEF}.
  LNow := SplitBaseLines('procedure P;'#10'begin'#10 +
    '  if A then begin'#10'  end;'#10'{$IFDEF NEVER}'#10 +
    '  if A then begin'#10'  end;'#10'{$ENDIF}'#10'  if B then begin'#10'end;');
  Check(not PaintedDead(LBase, LNow, 3) and not PaintedDead(LBase, LNow, 4),
    'the dead lines copied above the block: the copies are not grey');
  // A pass of one line, the text untouched: in place, grey.
  Check(PaintedDeadIn(LBase, [4, 5], LBase, 5, 5),
    'a pass of the one dead line, nothing edited: grey');
  // A pass that starts below an insert it never saw: it cannot tell a moved
  // line from a copy, so it carries none (until the answer).
  LNow := SplitBaseLines('procedure P;'#10'begin'#10'  X;'#10 +
    '{$IFDEF NEVER}'#10'  if A then begin'#10'  end;'#10'{$ENDIF}'#10 +
    '  if B then begin'#10'end;');
  Check(not PaintedDeadIn(LBase, [4, 5], LNow, 6, 5) and
    PaintedDeadIn(LBase, [4, 5], LNow, 6, 1),
    'a pass that starts below an unseen insert carries no grey; one from '
    + 'the top does');
end;

// ---------------------------------------------------------------------------
// DirectiveText
// ---------------------------------------------------------------------------

procedure TestDirectiveText;
var
  LFrom, LTo: Integer;
  LLine: string;

  function NameAt(const ALine, AWord: string): Boolean;
  begin
    Result := DirectiveNameAt(ALine, Pos(AWord, ALine), LFrom, LTo) and
      (Copy(ALine, LFrom, LTo - LFrom) = AWord);
  end;

begin
  Writeln('DirectiveText: what holds');
  Check(NameAt('{$IFDEF DEBUG}', 'DEBUG'), 'IFDEF: its symbol');
  Check(NameAt('  {$IFNDEF  DEBUG} X; {$ENDIF}', 'DEBUG'),
    'IFNDEF with two blanks, code after it');
  Check(NameAt('(*$DEFINE FAST*)', 'FAST'), 'the (*$ *) spelling');
  Check(not DirectiveNameAt('{$IFDEF DEBUG}', 3, LFrom, LTo),
    'the keyword itself is not a name');
  Check(NameAt('{$IFDEF A} X; {$ELSE} Y; {$ENDIF} {$IFDEF B}', 'B'),
    'the second directive of a line');
  Check(NameAt('{$IF Defined(DEBUG) and (CompilerVersion >= 36)}', 'DEBUG'),
    'IF: the argument of Defined');
  Check(NameAt('{$IF Defined(DEBUG) and (CompilerVersion >= 36)}',
    'CompilerVersion'), 'IF: a constant');
  Check(not NameAt('{$IF Defined(DEBUG) and (CompilerVersion >= 36)}',
    'Defined'), 'IF: a callee is not a name');
  Check(not NameAt('{$IF Defined(DEBUG) and (CompilerVersion >= 36)}', 'and'),
    'IF: an operator word is not a name');
  Check(not DirectiveNameAt('  X := DEBUG;', 8, LFrom, LTo),
    'a word outside any directive');
  Check(not DirectiveNameAt('{$IFDEF DEBUG', 9, LFrom, LTo),
    'a directive not closed on the line');
  Check(not DirectiveNameAt('', 1, LFrom, LTo), 'an empty line');

  LLine := '  inherited Create(AOwner);';
  Check(InheritedKeywordAt(LLine, 5, LFrom, LTo) and (LFrom = 3) and
    (LTo = 12), 'inherited in code');
  Check(not InheritedKeywordAt('  S := ''inherited'';', 10, LFrom, LTo),
    'inherited in a string');
  Check(not InheritedKeywordAt('  X; // inherited', 12, LFrom, LTo),
    'inherited after //');
  Check(not InheritedKeywordAt('  { inherited } X;', 6, LFrom, LTo),
    'inherited in a brace comment');
  Check(not InheritedKeywordAt('  (* inherited *) X;', 7, LFrom, LTo),
    'inherited in a (* *) comment');
  Check(not InheritedKeywordAt('  &inherited := 1;', 5, LFrom, LTo),
    '&inherited is an identifier');
  Check(InheritedKeywordAt('  S := ''it''''s''; inherited;', 19, LFrom, LTo),
    'inherited after a string with a doubled quote');
  Check(InheritedKeywordAt('  {$IFDEF A} inherited; {$ENDIF}', 15, LFrom, LTo),
    'inherited between two directives');

  Check(IdentRunAt('  ' + cZhe + 'uk1 := 2;', 4, LFrom, LTo) and (LFrom = 3)
    and (LTo = 7), 'IdentRunAt: a name with a Cyrillic letter');
  Check(not IdentRunAt('  123abc', 5, LFrom, LTo),
    'IdentRunAt: a digit-led run is not a name');
  Check(not IdentRunAt('  Foo', 6, LFrom, LTo),
    'IdentRunAt: the column just past the name is not on it');
  Check(IdentRunAt(#9'Foo', 2, LFrom, LTo) and (LFrom = 2) and (LTo = 5),
    'IdentRunAt: a tab before the name is one character');

  // The IDE's own Ctrl+click does not tokenize a non-ASCII name (no
  // underline, a garbage column), so the plugin claims the click itself.
  Check(NonAsciiNameAt('  X := ' + cZhe + cZhe + cZhe + '();', 9, LFrom, LTo)
    and (LFrom = 8) and (LTo = 11), 'NonAsciiNameAt: a Cyrillic name');
  Check(UnaskedLinkAt('  X := ' + cZhe + cZhe + cZhe + '();', 8, LFrom, LTo)
    and (LFrom = 8) and (LTo = 11), 'UnaskedLinkAt claims a Cyrillic name');
  Check(not NonAsciiNameAt('  X := Foo();', 9, LFrom, LTo),
    'NonAsciiNameAt: an ASCII name is left to the IDE');
  Check(NonAsciiNameAt('  X := ' + cZhe + '(Foo) and Bar;', 11, LFrom, LTo)
    and (LFrom = 10) and (LTo = 13),
    'NonAsciiNameAt: an ASCII name right of a Cyrillic letter is claimed');
  Check(not NonAsciiNameAt('  X := ' + cZhe + '(Foo) and Bar;', 16, LFrom, LTo),
    'NonAsciiNameAt: a reserved word right of a Cyrillic letter is no link');
  Check(not NonAsciiNameAt('  X := Foo(' + cZhe + ');', 4, LFrom, LTo),
    'NonAsciiNameAt: a name left of the first Cyrillic letter is the IDE''s');

  // Every size a character comes in: ASCII (1 UTF-8 byte, 1 cell), Cyrillic
  // (2 bytes, 1 cell), a CJK ideograph (3 bytes, 2 cells), a character
  // outside the BMP (4 bytes, a surrogate pair, 2 cells). dcc takes the
  // first three in a name; the fourth only in a string or a comment, where
  // it still moves every column right of it.
  Check(NonAsciiNameAt('  ' + #$503C + '1 := 1;', 3, LFrom, LTo)
    and (LFrom = 3) and (LTo = 5), 'NonAsciiNameAt: a CJK name');
  Check(NonAsciiNameAt('  S := ''' + #$D83D#$DE00 + '''; X := 1;', 14,
    LFrom, LTo) and (LFrom = 14) and (LTo = 15),
    'NonAsciiNameAt: a name right of a surrogate pair in a string');
  Check(not NonAsciiNameAt('  // ' + #$503C + #$52A0, 6, LFrom, LTo),
    'NonAsciiNameAt: CJK in a comment is no link');

  Check(CharCells('a') = 1, 'CharCells: ASCII is one cell');
  Check(CharCells(cZhe) = 1, 'CharCells: Cyrillic is one cell');
  Check(CharCells(#$503C) = 2, 'CharCells: a CJK ideograph is two cells');
  Check(CharCells(#$AC00) = 2, 'CharCells: a Hangul syllable is two cells');
  Check(CharCells(#$FF21) = 2, 'CharCells: a full-width letter is two cells');
  Check((CharCells(#$D83D) = 2) and (CharCells(#$DE00) = 0),
    'CharCells: a surrogate pair is two cells, on its high half');

  // 'a' + Cyrillic + CJK + '1' = 1 + 1 + 2 + 1 = 5 cells over 50 px.
  Check(RunX(Rect(100, 0, 150, 10), 'a' + cZhe + #$503C + '1', 0) = 100,
    'RunX: offset 0 is the left edge');
  Check(RunX(Rect(100, 0, 150, 10), 'a' + cZhe + #$503C + '1', 2) = 120,
    'RunX: past ASCII and Cyrillic, one cell each');
  Check(RunX(Rect(100, 0, 150, 10), 'a' + cZhe + #$503C + '1', 3) = 140,
    'RunX: past the CJK ideograph, two cells');
  Check(RunX(Rect(100, 0, 150, 10), 'a' + cZhe + #$503C + '1', 4) = 150,
    'RunX: the run''s end is the right edge');
  Check(RunX(Rect(100, 0, 150, 10), 'a' + cZhe + #$503C + '1', -1) = 90,
    'RunX: left of the run, one cell per character');
  // 'x' + pair + 'y' = 1 + 2 + 1 = 4 cells over 40 px.
  Check(RunX(Rect(0, 0, 40, 10), 'x' + #$D83D#$DE00 + 'y', 3) = 30,
    'RunX: past a surrogate pair, two cells for two characters');
  Check(RunX(Rect(0, 0, 40, 10), 'abcd', 2) = 20,
    'RunX: an ASCII run maps as it always did');
  // '  ' + CJK + '1, ' + CJK + '2: Integer;' - cells 1-2 blank, 3-4 the
  // first ideograph, 13-19 Integer (the pointer log of 2026-12-14).
  LLine := '  ' + #$503C + '1, ' + #$503C + '2: Integer;';
  Check(CellColumnToChar(LLine, 2) = 2, 'CellColumnToChar: left of a wide character, cells are characters');
  Check((CellColumnToChar(LLine, 3) = 3) and (CellColumnToChar(LLine, 4) = 3),
    'CellColumnToChar: both cells of an ideograph are its character');
  Check(CellColumnToChar(LLine, 5) = 4, 'CellColumnToChar: right of one ideograph, one column less');
  Check((CellColumnToChar(LLine, 13) = 11) and (CellColumnToChar(LLine, 19) = 17),
    'CellColumnToChar: Integer right of two ideographs');
  Check(CellColumnToChar(LLine, 22) = 20, 'CellColumnToChar: past the text, a cell per column');
  Check(CellColumnToChar('x' + #$D83D#$DE00 + 'y', 4) = 4,
    'CellColumnToChar: a surrogate pair is two cells, two characters');
  Check(CellColumnToChar('  ' + cZhe + '1', 4) = 4, 'CellColumnToChar: Cyrillic is one cell');
  Check(not NonAsciiNameAt('  S := ''' + cZhe + cZhe + ''';', 10, LFrom, LTo),
    'NonAsciiNameAt: a Cyrillic word in a string is no link');
  Check(not NonAsciiNameAt('  X; // ' + cZhe + cZhe, 10, LFrom, LTo),
    'NonAsciiNameAt: a Cyrillic word in a comment is no link');

  Check(DottedHeadBefore('uses System.Win.Reg', 20) = 'System.Win.',
    'DottedHeadBefore: two segments');
  Check(DottedHeadBefore('  Foo.', 7) = 'Foo.', 'DottedHeadBefore: after a dot');
  Check(DottedHeadBefore('  Foo', 6) = '', 'DottedHeadBefore: no dot');
  Check(DottedHeadBefore('  X := 1.5', 11) = '',
    'DottedHeadBefore: a number is not a head');

  Writeln('DirectiveText: a link where the compiler sees no directive');
  // dcc: `// {$IFDEF DEBUG}` is a comment to the end of the line; a string
  // literal is a string; `{ ... {$IFDEF X} }` is ONE comment that began at
  // the first brace (a directive is a comment whose first character is $).
  Check(not NameAt('  X; // {$IFDEF DEBUG}', 'DEBUG'),
    'a directive written after // is a comment, its symbol no link');
  Check(not NameAt('  S := ''{$IFDEF DEBUG}'';', 'DEBUG'),
    'a directive written in a string literal is text, its symbol no link');
  Check(not NameAt('  { old: {$IFDEF DEBUG} }', 'DEBUG'),
    'a directive inside a brace comment is comment text, its symbol no link');
  Check(not NameAt('{$IF Mode = ''Fast''}', 'Fast'),
    'a word of a string literal in an $IF expression is no name');
  Check(not NameAt('  (* old: {$IFDEF DEBUG} *)', 'DEBUG'),
    'a directive inside a (* *) comment is comment text');
  Check(NameAt('  S := ''it''''s''; {$IFDEF DEBUG}', 'DEBUG'),
    'a directive after a string with a doubled quote is one');
  Check(NameAt('  { note } {$IFDEF DEBUG}', 'DEBUG'),
    'a directive after a closed brace comment is one');
  Check(NameAt('  (* note *) {$DEFINE FAST}', 'FAST'),
    'a directive after a closed (* *) comment is one');
  Check(NameAt('{$IF (Mode = ''Fast'') and Defined(DEBUG)}', 'DEBUG'),
    'a name after a quoted value in an $IF expression is still one');
  Check(NameAt('{$IF Mode = ''x''}', 'Mode'),
    'the name compared with a quoted value is one');
end;

// ---------------------------------------------------------------------------
// FormatText
// ---------------------------------------------------------------------------

function Edit(ALine, AChar, AEndLine, AEndChar: Integer;
  const AText: string): TFormatEdit;
begin
  Result.Line := ALine;
  Result.Character := AChar;
  Result.EndLine := AEndLine;
  Result.EndCharacter := AEndChar;
  Result.Text := AText;
end;

procedure TestFormatText;
var
  LBuf, LOut: UTF8String;
  LBytes: TArray<TFormatByteEdit>;
  LError: string;
begin
  Writeln('FormatText: what holds');

  // Line 0: a Cyrillic string, then two blanks to squeeze. BOM in front.
  // UTF-16: S(0) :(1) =(2) '(3) Zhe(4) Zhe(5) '(6) ;(7) blank(8) blank(9) X(10)
  LBuf := UTF8String(#$FEFF + 'S:=''' + cZhe + cZhe + ''';  X;'#13#10'Y;');
  Check(FormatByteEdits(LBuf, [Edit(0, 8, 0, 10, ' ')], LBytes, LError) and
    (LBytes[0].Start = 3 + 8 + 2) and (LBytes[0].Stop = 3 + 10 + 2),
    'BOM and two Cyrillic letters before the edit: 3 + 2 bytes further');
  LOut := ApplyFormatByteEdits(LBuf, LBytes);
  Check(LOut = UTF8String(#$FEFF + 'S:=''' + cZhe + cZhe + '''; X;'#13#10'Y;'),
    'and the buffer after it reads as the server meant');

  // A character outside the BMP: two UTF-16 units, four bytes.
  LBuf := UTF8String('S:=''' + #$D83D#$DE00 + ''';  X;');
  Check(FormatByteEdits(LBuf, [Edit(0, 8, 0, 10, ' ')], LBytes, LError) and
    (LBytes[0].Start = 8 + 2) and (LBytes[0].Stop = 10 + 2),
    'a surrogate pair before the edit counts two units, four bytes');
  Check(not FormatByteEdits(LBuf, [Edit(0, 5, 0, 5, ' ')], LBytes, LError),
    'a position inside a surrogate pair is refused');

  LBuf := UTF8String('A;'#10#9#9'B;'#10'C;');
  Check(FormatByteEdits(LBuf, [Edit(1, 0, 1, 2, '  ')], LBytes, LError) and
    (LBytes[0].Start = 3) and (LBytes[0].Stop = 5),
    'LF-only lines; two tabs are two characters, replaced by blanks');
  Check(ApplyFormatByteEdits(LBuf, LBytes) = UTF8String('A;'#10'  B;'#10'C;'),
    'and applied');
  Check(not FormatByteEdits(LBuf, [Edit(1, 0, 1, 9, '')], LBytes, LError),
    'an end past the line''s last character is refused');
  Check(not FormatByteEdits(LBuf, [Edit(3, 0, 3, 0, ' ')], LBytes, LError),
    'a line past the last is refused');
  Check(not FormatByteEdits(LBuf, [Edit(1, 0, 1, 3, '')], LBytes, LError),
    'an edit that would delete a letter is refused');
  Check(not FormatByteEdits(LBuf, [Edit(1, 0, 1, 2, ''), Edit(1, 1, 1, 2, '')],
    LBytes, LError), 'two edits that overlap are refused');
  Check(FormatByteEdits(LBuf, [Edit(0, 2, 1, 2, #10'  ')], LBytes, LError) and
    (ApplyFormatByteEdits(LBuf, LBytes) = UTF8String('A;'#10'  B;'#10'C;')),
    'an edit across a line break, whitespace only');
  Check(FormatByteEdits('', nil, LBytes, LError) and (LBytes = nil),
    'no buffer, no edits');
  Check(FormatByteEdits(LBuf, [Edit(2, 2, 2, 2, #10)], LBytes, LError) and
    (LBytes[0].Start = Length(LBuf)),
    'an insertion at the very end of the text');

  LBuf := UTF8String('BEGIN'#10'  X;'#10'END.');
  Check(FormatByteEdits(LBuf, [Edit(0, 0, 0, 5, 'begin')], LBytes, LError),
    'a reserved word in another case is the formatter''s to change');
  Check(MapOffsetThroughEdits(0, LBytes) = 0,
    'a caret before the re-cased word stays');
  Check(MapOffsetThroughEdits(5, LBytes) = 5,
    'a caret after the re-cased word stays');
  Check(MapOffsetThroughEdits(9, LBytes) = 9, 'a caret further on stays');

  Writeln('FormatText: where the caret lands');
  // The editor's caret stood between `BE` and `GIN`. The word is the same
  // word, the same length; the caret belongs where it was.
  Check(MapOffsetThroughEdits(2, LBytes) = 2,
    'a caret inside a word whose case changes stays between the same letters');
  Check(MapOffsetThroughEdits(4, LBytes) = 4,
    'and before its last letter');
  LBuf := UTF8String('A;  B;');
  Check(FormatByteEdits(LBuf, [Edit(0, 2, 0, 4, #13#10)], LBytes, LError) and
    (MapOffsetThroughEdits(3, LBytes) = 4),
    'two blanks re-laid as a line break of the same length: the caret goes '
    + 'past it, not between CR and LF');
  LBuf := UTF8String('X := 1;  BEGIN');
  Check(FormatByteEdits(LBuf, [Edit(0, 7, 0, 9, ' '), Edit(0, 9, 0, 14,
    'begin')], LBytes, LError) and (MapOffsetThroughEdits(11, LBytes) = 10),
    'a re-cased word after a squeezed gap: shifted by the gap, then kept '
    + 'between the same letters');
end;

// ---------------------------------------------------------------------------
// OutlineRows
// ---------------------------------------------------------------------------

const
  cTable =
    '{"scope":"module","future":{"a":["]","}"],"b":null},' +
    '"kinds":["section","type","routine","var","uses"],' +
    '"heads":["interface","type","procedure","var","uses","implementation"],' +
    '"sections":["","interface","implementation"],' +
    '"owners":["","TFoo"],' +
    '"files":[["file:///c%3A/src/My%20Unit.pas","My Unit",-1]],' +
    '"rows":[' +
    '[0,0,0,"","",1,0,0,0,0,3,1,[],[3,1,20,1]],' +
    '[1,1,0,"TFoo"," = class(TObject)",1,0,0,0,0,6,3,[10,7],[6,3,10,7]],' +
    '[3,3,1,"FName",": string",1,0,0,0,0,8,5,[3,6]],' +
    '[2,2,1,"Say","(const A: string = \"x\\\\y\\u0416\")",1,false,0,0,0,9,15],' +
    '[0,5,0,"","",2,0,0,0,0,20,1,[],[20,1,30,1]],' +
    '[2,2,1,"Say","(const A: string)",2,true,0,0,0,22,16,[],[22,1,25,5]]' +
    ']}';

procedure TestOutlineRows;
var
  LRows: TArray<TLspOutlineRow>;
  LError: string;
begin
  Writeln('OutlineRows: what holds');
  LRows := ParseOutlineTable(cTable, 'P.dproj', LError);
  Check((LError = '') and (Length(LRows) = 6),
    'the table reads: six rows, an unknown key with brackets in its strings '
    + 'skipped (' + LError + ')');
  if Length(LRows) = 6 then
  begin
    Check(SameText(LRows[0].FilePath, 'c:\src\My Unit.pas') and
      (LRows[0].UnitName = 'My Unit') and (LRows[0].UnitId = -1) and
      (LRows[0].ProjectFile = 'P.dproj'),
      'the file: a percent-encoded blank and colon, the unit, the project');
    Check((LRows[0].Kind = 'section') and (LRows[0].Head = 'interface') and
      (LRows[0].Key = 'interface') and (OutlineNameColumn(LRows[0]) =
      'interface'), 'a landmark row is named by its head word');
    Check((LRows[1].Name = 'TFoo') and (LRows[1].Line = 6) and
      (LRows[1].Col = 3) and (Length(LRows[1].TypeSpans) = 2) and
      (LRows[1].TypeSpans[0] = 10) and (LRows[1].ExtEndLine = 10) and
      (LRows[1].ExtEndCol = 7), 'a type row: position, type spans, extent');
    Check((LRows[2].Owner = 'TFoo') and (LRows[2].Key = 'tfoo.fname') and
      (LRows[2].ExtEndLine = 0), 'a member: Owner.Name, no extent sent');
    // The table spells that detail with an escaped quote and two escaped
    // backslashes on each side of the y.
    Check(LRows[3].Detail = '(const A: string = "x\\y\' + 'u0416")',
      'escapes in a detail: an escaped quote, escaped backslashes');
    Check(not LRows[3].IsImpl and LRows[5].IsImpl and (LRows[3].TypeSpans = nil),
      'isImpl as false / true, a row with twelve elements');
    Check((LRows[5].Section = 'implementation') and (LRows[5].ExtStartLine = 22)
      and (LRows[5].ExtEndCol = 5), 'a body row''s extent');
  end;
  Check((ParseOutlineTable('null', 'P', LError) = nil) and (LError = ''),
    'null reads as an empty list, no error');
  Check((ParseOutlineTable('  {}', 'P', LError) = nil) and (LError = ''),
    'an empty object reads as an empty list');
  Check((ParseOutlineTable('{"rows":[[0,0,0,"","",0,0,0,0,0,1,1]]}', 'P',
    LError) = nil) and LError.Contains('out of range'),
    'rows before their tables: an error, no row');
  Check((ParseOutlineTable(Copy(cTable, 1, Length(cTable) - 40), 'P', LError)
    = nil) and (LError <> ''), 'a table cut short: an error, no partial list');
  Check((ParseOutlineTable('{"kinds":["a"],"heads":["h"],"sections":[""],' +
    '"owners":[""],"files":[],"rows":[[0,0,0,"N","",0,0,0,0,0,1,1]]}', 'P',
    LError) = nil) and LError.Contains('file index'),
    'a row naming a file the table does not hold: an error');
  Check(ParseOutlineTable('{"rows":', 'P') = nil,
    'the overload without an error text returns the empty list');
  LRows := ParseOutlineTable('{"kinds":["type"],"heads":["type"],' +
    '"sections":[""],"owners":[""],"files":[["file:///c%3A/u.pas","u",-1]],' +
    '"rows":[[0,0,0,"T\' + 'u0416","a\tb\nc\/d",0,0,0,0,0,1,1]]}', 'P', LError);
  Check((Length(LRows) = 1) and (LRows[0].Name = 'T' + cZhe) and
    (LRows[0].Detail = 'a'#9'b'#10'c/d') and (LRows[0].Key = 't' +
    #$0436), 'a \u escape, \t, \n and \/ ; the key keeps a '
    + 'non-ASCII letter folded (' + LError + ')');
  Check((FoldLower('TFoo' + cZhe) = 'tfoo' + #$0436) and
    (FoldUpper('tfoo' + #$0436) = 'TFOO' + cZhe) and
    (FoldLower('ABC') = 'abc') and (FoldUpper('') = ''),
    'FoldLower / FoldUpper: ASCII and Cyrillic alike, the length kept');
  Check(Pos(FoldUpper(#$0436 + 'uk'), FoldUpper('T' + cZhe + 'uk')) = 2,
    'the completion filter: a Cyrillic name typed in the other case matches');
end;

// ---------------------------------------------------------------------------
// NavSymbols
// ---------------------------------------------------------------------------

function Row(const AKind, AHead, AOwner, AName, ADetail: string;
  AImpl: Boolean; ALine, ACol: Integer; ASL: Integer = 0; ASC: Integer = 0;
  AEL: Integer = 0; AEC: Integer = 0;
  const AFile: string = 'c:\u.pas'): TLspOutlineRow;
begin
  Result := Default(TLspOutlineRow);
  Result.Kind := AKind;
  Result.Head := AHead;
  Result.Owner := AOwner;
  Result.Name := AName;
  Result.Detail := ADetail;
  Result.IsImpl := AImpl;
  Result.Line := ALine;
  Result.Col := ACol;
  Result.ExtStartLine := ASL;
  Result.ExtStartCol := ASC;
  Result.ExtEndLine := AEL;
  Result.ExtEndCol := AEC;
  Result.FilePath := AFile;
end;

procedure TestNavSymbols;
var
  LTree: TNavSymbols;
  LRows: TArray<TLspOutlineRow>;
  LIntf, LImpl: TNavSymbol;
begin
  Writeln('NavSymbols: what holds');
  LRows := [
    Row('section', 'interface', '', '', '', False, 3, 1, 3, 1, 19, 1),
    Row('uses', 'uses', '', '', '', False, 4, 1, 4, 1, 5, 20),
    Row('uses', 'uses', '', 'System.SysUtils', '', False, 5, 3),
    Row('type', 'type', '', 'TFoo', ' = class(TObject)', False, 8, 3, 8, 3, 12, 7),
    Row('var', 'var', 'TFoo', 'FName', ': string', False, 9, 5, 9, 5, 9, 18),
    Row('routine', 'procedure', 'TFoo', 'Say', '(A: Integer)', False, 10, 15,
      10, 5, 11, 1),
    Row('type', 'type', '', 'IBar', ' = interface', False, 13, 3, 13, 3, 14, 7),
    Row('type', 'type', '', 'TRec', ' = record', False, 15, 3, 15, 3, 16, 7),
    Row('type', 'type', '', 'TFooClass', ' = class of TFoo', False, 17, 3),
    Row('type', 'type', '', 'TOther', ' = class', False, 2, 3, 2, 3, 3, 7,
      'c:\inc.inc'),
    Row('section', 'implementation', '', '', '', False, 20, 1, 20, 1, 40, 1),
    Row('routine', 'procedure', 'TFoo', 'Say', '(A: Integer)', True, 22, 16,
      22, 1, 30, 5),
    Row('routine', 'procedure', '', 'Local', '', True, 23, 13, 23, 3, 26, 7),
    Row('type', 'type', '', 'TLocal', ' = record', False, 24, 7, 24, 7, 25, 9),
    Row('routine', 'procedure', '', cZhe + 'uk', '', True, 32, 11, 32, 1, 35, 5)
  ];
  LTree := BuildNavSymbols('C:\U.pas', LRows);
  Check(Length(LTree) = 2, 'two sections at the top; the file name matched '
    + 'without regard to case');
  if Length(LTree) <> 2 then
    Exit;
  LIntf := LTree[0];
  LImpl := LTree[1];
  Check((LIntf.Name = 'interface') and (LIntf.Kind = cNavModule) and
    (LIntf.Detail = 'section') and (LIntf.Range.Start.Line = 2) and
    (LIntf.Range.Stop.Line = 18), 'a section: Kind 2, its extent 0-based');
  Check((Length(LIntf.Children) = 5), 'the interface holds uses and four '
    + 'types; the include''s type is left out');
  if Length(LIntf.Children) = 5 then
  begin
    Check((LIntf.Children[0].Name = 'uses') and
      (Length(LIntf.Children[0].Children) = 1) and
      (LIntf.Children[0].Children[0].Kind = cNavFile) and
      (LIntf.Children[0].Children[0].Name = 'System.SysUtils'),
      'uses, its unit under it as a File');
    Check((LIntf.Children[1].Kind = cNavClass) and
      (Length(LIntf.Children[1].Children) = 2) and
      (LIntf.Children[1].Children[0].Kind = cNavField) and
      (LIntf.Children[1].Children[0].Name = 'FName: string') and
      (LIntf.Children[1].Children[1].Kind = cNavMethod) and
      (LIntf.Children[1].Children[1].Detail = 'declaration'),
      'a class, its field and its method declaration under it');
    Check((LIntf.Children[1].Range.Start.Line = 7) and
      (LIntf.Children[1].Range.Start.Character = 2) and
      (LIntf.Children[1].Range.Stop.Line = 11) and
      (LIntf.Children[1].SelectionRange.Stop.Character = 2 + 4),
      'a type starts at its name and ends where its node ends');
    Check((LIntf.Children[2].Kind = cNavInterface) and
      (LIntf.Children[3].Kind = cNavStruct) and
      (LIntf.Children[4].Kind = cNavStruct),
      'interface, record, and `class of` (a Struct, not a Class)');
    Check((LIntf.Children[4].Range.Start.Line = 16) and
      (LIntf.Children[4].Range.Stop.Line = 16) and
      (LIntf.Children[4].Range.Stop.Character = 2 + Length('TFooClass')),
      'a row with no extent has its name as its range');
  end;
  Check(Length(LImpl.Children) = 2,
    'the implementation holds two bodies; the routine and the type nested '
    + 'in the first are not symbols');
  if Length(LImpl.Children) = 2 then
  begin
    Check((LImpl.Children[0].Name = 'TFoo.Say(A: Integer)') and
      (LImpl.Children[0].Detail = 'implementation') and
      (LImpl.Children[0].Range.Start.Line = 21) and
      (LImpl.Children[0].Range.Start.Character = 0) and
      (LImpl.Children[0].Range.Stop.Line = 29),
      'a body: Owner.Name, from its first token to its end');
    Check(LImpl.Children[1].Name = UTF8String(cZhe + 'uk'),
      'a non-ASCII name goes out as UTF-8');
    Check((Length(LImpl.Children[1].Name) = 4) and
      (LImpl.Children[1].SelectionRange.Stop.Character = 10 + 3),
      'and its selection is counted in characters, not bytes');
  end;
  Check(BuildNavSymbols('c:\u.pas', nil) = nil, 'no rows, no tree');
end;

// ---------------------------------------------------------------------------
// DcuNames and the URI functions
// ---------------------------------------------------------------------------

procedure TestDcuNamesAndUris;
var
  LReal, LText, LDir: string;
begin
  Writeln('DcuNames: what holds');
  Check(IsDcuPath('C:\lib\Foo.DCU') and not IsDcuPath('C:\lib\Foo.dcu.pas'),
    'IsDcuPath: by extension, any case');
  Check(DcuVirtualName('C:\lib\Foo.dcu') = 'C:\lib\Foo.dcu.pas',
    'the tab''s name is the .dcu path with .pas appended');
  Check(DcuPathOfVirtual('Q:\no\such\Foo.DCU.PAS') = 'Q:\no\such\Foo.DCU',
    'and back, any case');
  Check(DcuPathOfVirtual('C:\src\Foo.pas') = '', 'a plain source is not one');
  Check(DcuPathOfAny('Q:\no\such\Foo.dcu') = 'Q:\no\such\Foo.dcu',
    'DcuPathOfAny: the .dcu itself');
  Check(LspPathOf('Q:\no\such\Foo.dcu.pas') = 'Q:\no\such\Foo.dcu',
    'LspPathOf: the server hears the .dcu');
  Check(LspPathOf('C:\src\Foo.pas') = 'C:\src\Foo.pas',
    'LspPathOf: a source unchanged');

  // A REAL unit whose name ends in .Dcu (the reader of .dcu files in PasTree
  // is one): on disk, so not a generated tab.
  LDir := ExtractFilePath(ParamStr(0));
  LReal := LDir + 'AuditScratch.Dcu.pas';
  TFile.WriteAllText(LReal, 'unit AuditScratch.Dcu; interface implementation end.');
  try
    Check((DcuPathOfVirtual(LReal) = '') and (LspPathOf(LReal) = LReal),
      'a real source named *.Dcu.pas is itself, not a generated tab');
  finally
    TFile.Delete(LReal);
  end;

  RememberDcuText('Q:\Lib\Foo.dcu', 'unit Foo;');
  Check(TryGetDcuText('q:\lib\foo.DCU', LText) and (LText = 'unit Foo;'),
    'a remembered text is found by the .dcu, any case');
  Check(TryGetDcuText('Q:\Lib\Foo.dcu.pas', LText) and (LText = 'unit Foo;'),
    'and by the tab''s name');
  Check(not TryGetDcuText('Q:\Lib\Bar.dcu', LText) and (LText = ''),
    'another .dcu has none');
  Check(Length(RememberedDcuPaths) = 1, 'one path remembered');
  ForgetDcuTexts;
  Check(not TryGetDcuText('Q:\Lib\Foo.dcu', LText), 'forgotten');

  Writeln('LspClient URIs: what holds');
  Check(PathToLspUri('C:\Src\My Unit.pas') = 'file:///c%3A/Src/My%20Unit.pas',
    'a drive path: lower-case drive, the colon and the blank escaped');
  Check(SameText(LspUriToPath(PathToLspUri('C:\Src\My Unit.pas')),
    'C:\Src\My Unit.pas'), 'and back (the drive letter comes back lower-case)');
  Check(LspUriToPath(PathToLspUri('C:\Src\My Unit.pas')) <> 'C:\Src\My Unit.pas',
    'the round trip is NOT the same string: compare paths with SameText');
  LText := 'c:\' + cZhe + 'uk\100%#done&x.pas';
  Check(LspUriToPath(PathToLspUri(LText)) = LText,
    'Cyrillic, percent, hash and ampersand survive the round trip');
  LText := 'c:\smile' + #$D83D#$DE00 + '\u.pas';
  Check(LspUriToPath(PathToLspUri(LText)) = LText,
    'a character outside the BMP survives the round trip');
  Check(LspUriToPath(PathToLspUri('\\server\share\dir\u.pas')) =
    '\\server\share\dir\u.pas', 'a UNC path survives the round trip');
  Check(LspUriToPath('file://server/share/u.pas') = '\\server\share\u.pas',
    'the host form of a UNC URI');
  Check(LspUriToPath('http://x/y') = '', 'not a file URI: no path');
  Check(LspUriToPath('file:///c%3A/a%2') = 'c:\a%2',
    'a percent with one hex digit is kept as it is');
  Check(PathToLspUri('Q:\no\such\Foo.dcu.pas') = 'file:///q%3A/no/such/Foo.dcu',
    'a generated tab goes to the server under its .dcu');
end;

begin
  try
    TestTokenShiftTruths;
    TestTokenShiftLies;
    TestDirectiveText;
    TestFormatText;
    TestOutlineRows;
    TestNavSymbols;
    TestDcuNamesAndUris;
  except
    on E: Exception do
    begin
      Writeln('  [FAIL] exception: ', E.ClassName, ': ', E.Message);
      Inc(GFailures);
    end;
  end;
  Writeln;
  if GFailures = 0 then
    Writeln(Format('RESULT: PASS (%d known lies)', [GLies]))
  else
  begin
    Writeln(Format('RESULT: FAIL (%d checks failed, %d known lies)',
      [GFailures, GLies]));
    ExitCode := 1;
  end;
end.
