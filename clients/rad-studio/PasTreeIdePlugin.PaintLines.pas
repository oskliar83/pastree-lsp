unit PasTreeIdePlugin.PaintLines;

{
  WHICH LINE A PAINT EVENT IS FOR - below a folded block, not the one the
  paint context names.

  INTACodeEditorPaintContext carries EditorLineNum (documented as the
  visible line) and LogicalLineNum (the line of code), plus LineState. Below
  a folded block - a $REGION, a type, a method - they are wrong in one
  consistent way (the probes of 2026-11-03, a collapsed 3-line $REGION):
  EditorLineNum holds the LOGICAL line, and LogicalLineNum and LineState map
  that number through the folds a second time. The run "Index: Integer;" on
  line 55 came with EditorLineNum 55, LogicalLineNum 57 and the state of
  line 57; INTACodeEditorState.LineState[EditorLineNum] answered 57 as well.
  Every type colour below the fold was the line two rows down's, at its
  columns, and every squiggle and gutter glyph sat two rows up. Above the
  first fold both numbers agree and the context is right.

  A mouse position is not affected: PointToCharacterPos gives a visible line
  LineState maps correctly, which is why Ctrl+Click and the hover tooltip
  were right under the same fold.

  So the logical line is EditorLineNum, and its state is looked up among the
  visible lines (LineStateOfLogical). A text run is also checked against the
  line's text (PaintedRow): what the IDE hands a painter is not documented
  to behave, and the run itself cannot be wrong about where it stands.

  MAIN THREAD only, as the paint events are.
}

interface

uses
  System.Types, System.UITypes, Vcl.Graphics, ToolsAPI.Editor;

/// <summary>
/// The state of the line a paint event is for: the context's own above the
/// first fold, else the line whose LogicalLineNum is the context's
/// EditorLineNum. nil when it cannot be found.
/// </summary>
function PaintedLineState(
  const AContext: INTACodeEditorPaintContext): INTACodeEditorLineState;

/// <summary>
/// The logical row a text run (AText at column AColNum) is painted on, and
/// its line state when the state's text was confirmed to hold the run (nil
/// otherwise). 0 = not known: paint nothing. Unconfirmed - a folded line's
/// "..." box, a tab-indented line whose columns are not characters - the
/// context's row is trusted only above the first fold.
/// ACharCol is the run's column in CHARACTERS of the line: AColNum, or
/// AColNum read as a UTF-8 byte column when that is where the line holds
/// the run - right of a non-ASCII letter the two differ, and the run's
/// pixels map to characters. 0 when the run was not confirmed in the line.
/// </summary>
function PaintedRow(const AContext: INTACodeEditorPaintContext;
  AColNum: Integer; const AText: string;
  out ALine: INTACodeEditorLineState): Integer; overload;
function PaintedRow(const AContext: INTACodeEditorPaintContext;
  AColNum: Integer; const AText: string;
  out ALine: INTACodeEditorLineState; out ACharCol: Integer): Integer; overload;

/// <summary>
/// The x of the point AOffset characters into the run AText drawn in ARect
/// (PasTreeIdePlugin.DirectiveText.RunX). A run holding a wide character - a
/// CJK ideograph - is placed as the IDE places it: every character on the
/// cell grid from the run's left edge, a wide one two cells, the canvas'
/// width of `0` a cell. Its rect is one cell per CHARACTER and too short, so
/// nothing is scaled to it.
/// </summary>
function RunPixelX(const AContext: INTACodeEditorPaintContext;
  const ARect: TRect; const AText: string; AOffset: Integer): Integer;

/// <summary>
/// INTACodeEditorState.PointToCharacterPos with the column in CHARACTERS.
/// The IDE answers a CELL column, and the one nearest the pointer, not the
/// one under it (see the implementation): a wide character - a CJK
/// ideograph, a Hangul syllable - takes two cells (DirectiveText.CharCells),
/// so right of one the column named a character further right. On a line
/// with a wide character this answers the character whose cell is under the
/// pointer; a line with none is unchanged.
/// </summary>
function PointToTextPos(const AState: INTACodeEditorState;
  const APoint: TPoint; out AColumn, AVisibleLine: Integer): Boolean;

/// <summary>
/// Whether AText holds a character the editor draws other than one cell -
/// a CJK ideograph, a Hangul syllable, a surrogate pair. Such a run is
/// never overpainted a token at a time but repainted whole (RepaintWideRun).
/// </summary>
function IsWideRun(const AText: string): Boolean;

/// <summary>
/// Wipes the run to the end of its cells and draws AText again, character
/// I (0-based) in AColors[I] and AStyles[I], each character on the cell grid
/// RunPixelX describes. Overpainting one token left the edges of the IDE's
/// glyphs beside it, and drawing the run as one string pulled the text left
/// by the two pixels a wide glyph is narrower than its two cells. Leaves the
/// canvas font in ABaseStyle.
/// </summary>
procedure RepaintWideRun(ACanvas: TCanvas; const ARect: TRect;
  const AText: string; const AColors: TArray<TColor>;
  const AStyles: TArray<TFontStyles>; const ABaseStyle: TFontStyles);

/// <summary>
/// The colours a wide run was last repainted in by the type colouring, kept
/// for a later painter of the same run (the Ctrl+hover link) that must
/// repaint it whole as well and would otherwise wipe them.
/// </summary>
procedure RememberWideRun(const ARect: TRect; const AText: string;
  const AColors: TArray<TColor>; const AStyles: TArray<TFontStyles>);
function RecallWideRun(const ARect: TRect; const AText: string;
  out AColors: TArray<TColor>; out AStyles: TArray<TFontStyles>): Boolean;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Math, PasLsp.SourceText,
  PasTreeIdePlugin.DirectiveText, PasTreeIdePlugin.LspSession;

var
  // Lines hidden above the last line found: tried first, so a line below a
  // fold costs one LineState call rather than a walk.
  GFoldHint: Integer;

{ The state of logical line ALogical, nil when it is hidden or not found.
  INTACodeEditorState.LineState is indexed by the VISIBLE line, and answers
  only for the lines in the window: any other gives LogicalLineNum -1 (and
  the first line's text), above the window and below it alike - so no
  binary search over the file (it never found the lines just under the
  fold). A fold above hides lines, never adds them, so the visible line is
  at or above ALogical: walked upward from there until the logical number
  drops below ALogical or the walk leaves the window. }
function LineStateOfLogical(const AState: INTACodeEditorState;
  ALogical: Integer): INTACodeEditorLineState;
var
  LVisible, LNum: Integer;
  LInWindow: Boolean;
  LLine: INTACodeEditorLineState;
begin
  Result := nil;
  if (GFoldHint > 0) and (ALogical - GFoldHint >= 1) then
  begin
    LLine := AState.LineState[ALogical - GFoldHint];
    if Assigned(LLine) and (LLine.LogicalLineNum = ALogical) then
      Exit(LLine);
  end;
  LInWindow := False;
  LVisible := ALogical;
  while LVisible >= 1 do
  begin
    LLine := AState.LineState[LVisible];
    if LLine = nil then
      Exit;
    LNum := LLine.LogicalLineNum;
    if LNum = ALogical then
    begin
      GFoldHint := ALogical - LVisible;
      Exit(LLine);
    end;
    if LNum >= 0 then
    begin
      if LNum < ALogical then
        Exit;   // hidden in a fold
      LInWindow := True;
    end
    else if LInWindow then
      Exit;     // walked out of the top of the window
    Dec(LVisible);
  end;
end;

function PaintedLineState(
  const AContext: INTACodeEditorPaintContext): INTACodeEditorLineState;
var
  LState: INTACodeEditorState;
begin
  if AContext.EditorLineNum = AContext.LogicalLineNum then
    // Nothing folded above: the common case, no lookup.
    Exit(AContext.LineState);
  Result := nil;
  LState := AContext.EditorState;
  if Assigned(LState) then
    Result := LineStateOfLogical(LState, AContext.EditorLineNum);
end;

function PaintedRow(const AContext: INTACodeEditorPaintContext;
  AColNum: Integer; const AText: string;
  out ALine: INTACodeEditorLineState): Integer;
var
  LCharCol: Integer;
begin
  Result := PaintedRow(AContext, AColNum, AText, ALine, LCharCol);
end;

function PaintedRow(const AContext: INTACodeEditorPaintContext;
  AColNum: Integer; const AText: string;
  out ALine: INTACodeEditorLineState; out ACharCol: Integer): Integer;
var
  LText: string;
  LIdx: Integer;
begin
  ACharCol := 0;
  ALine := PaintedLineState(AContext);
  if Assigned(ALine) then
  begin
    LText := ALine.Text;
    if Copy(LText, AColNum, Length(AText)) = AText then
    begin
      ACharCol := AColNum;
      Exit(ALine.LogicalLineNum);
    end;
    // Right of a non-ASCII character the IDE may count the run's column in
    // UTF-8 bytes, as IOTAEditPosition.Column does.
    LIdx := Utf8ColumnToCharInLine(LText, AColNum);
    if (LIdx <> AColNum) and (Copy(LText, LIdx, Length(AText)) = AText) then
    begin
      ACharCol := LIdx;
      Exit(ALine.LogicalLineNum);
    end;
  end;
  ALine := nil;
  if AContext.EditorLineNum = AContext.LogicalLineNum then
    Result := AContext.LogicalLineNum
  else
    Result := 0;
end;

function RunPixelX(const AContext: INTACodeEditorPaintContext;
  const ARect: TRect; const AText: string; AOffset: Integer): Integer;
begin
  // The IDE places every character of a run on the cell grid from the run's
  // left edge, a wide one two cells with its glyph at the left (the ink
  // probe of 2026-12-14); its rect is one cell per CHARACTER and short.
  if IsWideRun(AText) and Assigned(AContext) and Assigned(AContext.Canvas) then
  begin
    if AOffset < 0 then   // left of the run: a cell per character
      Exit(ARect.Left + AOffset * AContext.Canvas.TextWidth('0'));
    Exit(ARect.Left + CellsOf(AText, AOffset) * AContext.Canvas.TextWidth('0'));
  end;
  Result := RunX(ARect, AText, AOffset);
end;

{ WHAT THE IDE'S COLUMN IS, read off coreide370 (2026-12-14):
  TCodeEditorState.PointToCharacterPos refuses a point outside the editor's
  rect and otherwise answers TCustomEditControl.ColFromX(X), which is

    (X - <code left edge> + CharWidth div 2) div CharWidth + LeftColumn + 1

  - a column of CELLS, the same for every line, and rounded to the nearest
  cell boundary as a caret is placed, not the cell under the pointer. On a
  line of one-cell characters the half cell goes unnoticed (a name is found
  from either of its ends); right of a two-cell character it named the next
  character from the middle of the one before. So the cell under the pointer
  is asked for half a cell to the left - exactly the formula above without
  its rounding term - and walked to a character over the line's text. }
function PointToTextPos(const AState: INTACodeEditorState;
  const APoint: TPoint; out AColumn, AVisibleLine: Integer): Boolean;
var
  LLine: INTACodeEditorLineState;
  LText: string;
  LCell, LCol, LVis, LHalf: Integer;
begin
  Result := AState.PointToCharacterPos(APoint, AColumn, AVisibleLine);
  if not Result then
    Exit;
  LLine := AState.LineState[AVisibleLine];
  if LLine = nil then
    Exit;
  LText := LLine.Text;
  if not IsWideRun(LText) then
    Exit;
  LCell := AColumn;
  // CharWidth arrived with 23.0 (INTACodeEditorState290). 22.0 is asked for
  // the pixel distance between two neighbouring cells instead.
{$IF Declared(INTACodeEditorState290)}
  LHalf := AState.CharWidth div 2;
{$ELSE}
  LHalf := (AState.GetCharacterPosPx(AColumn + 1, AVisibleLine).Left -
    AState.GetCharacterPosPx(AColumn, AVisibleLine).Left) div 2;
{$IFEND}
  if (LHalf > 0) and
     AState.PointToCharacterPos(Point(APoint.X - LHalf, APoint.Y), LCol, LVis)
     and (LVis = AVisibleLine) then
    LCell := LCol;
  AColumn := CellColumnToChar(LText, LCell);
end;

function IsWideRun(const AText: string): Boolean;
var
  LIdx: Integer;
begin
  for LIdx := 1 to Length(AText) do
    if CharCells(AText[LIdx]) <> 1 then
      Exit(True);
  Result := False;
end;

procedure RepaintWideRun(ACanvas: TCanvas; const ARect: TRect;
  const AText: string; const AColors: TArray<TColor>;
  const AStyles: TArray<TFontStyles>; const ABaseStyle: TFontStyles);
var
  LCell, LPos, LCells, LWidth: Integer;
begin
  ACanvas.Font.Style := ABaseStyle;
  LCell := ACanvas.TextWidth('0');
  LWidth := CellsOf(AText, Length(AText)) * LCell;
  if LWidth < ACanvas.TextWidth(AText) then
    LWidth := ACanvas.TextWidth(AText);
  ACanvas.FillRect(Rect(ARect.Left, ARect.Top, ARect.Left + LWidth,
    ARect.Bottom));
  // Character by character on the IDE's grid (RunPixelX): drawn as one
  // string, a wide glyph's own width pulled the rest left (Alex: the
  // underlined name looked squeezed).
  LCells := 0;
  LPos := 1;
  while LPos <= Length(AText) do
  begin
    ACanvas.Font.Color := AColors[LPos - 1];
    ACanvas.Font.Style := AStyles[LPos - 1];
    if (CharCells(AText[LPos]) = 2) and (LPos < Length(AText)) and
       (CharCells(AText[LPos + 1]) = 0) then
    begin
      ACanvas.TextOut(ARect.Left + LCells * LCell, ARect.Top,
        Copy(AText, LPos, 2));   // a surrogate pair, one glyph
      Inc(LCells, 2);
      Inc(LPos, 2);
      Continue;
    end;
    ACanvas.TextOut(ARect.Left + LCells * LCell, ARect.Top, AText[LPos]);
    Inc(LCells, CharCells(AText[LPos]));
    Inc(LPos);
  end;
  ACanvas.Font.Style := ABaseStyle;
end;

var
  GWideRect: TRect;
  GWideText: string;
  GWideColors: TArray<TColor>;
  GWideStyles: TArray<TFontStyles>;

procedure RememberWideRun(const ARect: TRect; const AText: string;
  const AColors: TArray<TColor>; const AStyles: TArray<TFontStyles>);
begin
  GWideRect := ARect;
  GWideText := AText;
  GWideColors := Copy(AColors);
  GWideStyles := Copy(AStyles);
end;

function RecallWideRun(const ARect: TRect; const AText: string;
  out AColors: TArray<TColor>; out AStyles: TArray<TFontStyles>): Boolean;
begin
  Result := (GWideRect = ARect) and (GWideText = AText) and
    (Length(GWideColors) = Length(AText));
  if Result then
  begin
    AColors := Copy(GWideColors);
    AStyles := Copy(GWideStyles);
  end;
end;

end.
