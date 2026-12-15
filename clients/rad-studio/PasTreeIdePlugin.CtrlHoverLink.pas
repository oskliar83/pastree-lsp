unit PasTreeIdePlugin.CtrlHoverLink;

{
  THE CTRL+HOVER LINK THE IDE DOES NOT DRAW - on a conditional symbol and on
  the `inherited` keyword, with PasTree as the Insight Provider.

  With PasTree selected, the IDE draws its Ctrl+hover underline (the "Hot
  Link" element of the editor colours) only where it would ask the provider
  to browse - an identifier. A name inside a directive is a comment to its
  tokenizer and `inherited` a reserved word: traced on 37.0 (2026-11-06), a
  Ctrl+Click on either reached neither GetCodeInsightType nor
  AsyncGotoDefinitionEx, and no underline appeared. The click on them is
  claimed by PasTreeIdePlugin.GotoDeclaration (PointOnUnaskedLink); this
  unit draws the underline that says the click will go somewhere. With
  DelphiLSP selected the IDE draws its own there, and this unit stands down.

  WHERE: the span under the pointer is found by the same text test the click
  uses (PasTreeIdePlugin.DirectiveText.UnaskedLinkAt), on the pointer's
  logical line - so the underline and the click can never disagree.

  WHEN: on every mouse move, and on Ctrl going down or up with the pointer
  still (the keyboard events, 37.0). A change of the span repaints the
  editor; a paint run crossing the span is repainted over its columns in the
  editor's own Hot Link colour and style, underlined - the after-event
  overpaint SemanticPaint uses (a run is not a token, see that unit). The
  pointer turns into the hand over the span, as over the IDE's own link.

  RAD Studio 12 and newer: the mouse-move event of 11 is not `of object`,
  and 11's provider is never asked about a click anyway.

  MAIN THREAD throughout, as editor events are.
}

interface

procedure InitializeCtrlHoverLink;
procedure FinalizeCtrlHoverLink;

/// <summary>
/// The answer to the IDE's own question "is there a link under the pointer"
/// (IOTACodeInsightUIOverride.EnableGotoDefinition, asked on every mouse move
/// with Ctrl down). False = no opinion, the IDE's answer stands. An opinion
/// is held only at or right of a non-ASCII character of the pointer's line,
/// where the IDE tests the wrong place: it reads the pointer's CELL column as
/// a UTF-8 byte column (coreide370, TCustomEditControl.MouseMove), so over a
/// name right of an ideograph it found a keyword or a blank, set the I-beam
/// on every move against this unit's hand - the pointer flickered - and over
/// a blank it found a name and lit a link on it (Alex, 2026-12-14). AEnabled
/// is whether this unit has a link there, so the IDE's hand and ours agree.
/// </summary>
function CtrlHoverLinkVerdict(out AEnabled: Boolean): Boolean;

implementation

{$IF CompilerVersion >= 36}
uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Types,
  System.Classes,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  ToolsAPI,
  ToolsAPI.Editor,
  PasTreeIdePlugin.CodeInsight,
  PasTreeIdePlugin.DirectiveText,
  PasTreeIdePlugin.PaintLines,
  PasTreeIdePlugin.ResultRows,
  PasTreeIdePlugin.LspSession,   // LspLogToServer
  PasTreeIdePlugin.Settings;

type
  TCtrlHoverLinkNotifier = class(TNTACodeEditorNotifier)
  protected
    function AllowedEvents: TCodeEditorEvents; override;
  public
    constructor Create;
    procedure DoMouseMove(const Editor: TWinControl; Shift: TShiftState;
      X, Y: Integer);
{$IF Declared(TEditorKeyboardEvent)}
    procedure DoKey(const Editor: TWinControl; Key: Word;
      Shift: TShiftState; var Handled: Boolean);
{$IFEND}
    procedure DoPaintText(const ARect: TRect; const AColNum: SmallInt;
      const AText: string; const ASyntaxCode: TOTASyntaxCode;
      const AHilight, ABeforeEvent: Boolean;
      var AAllowDefaultPainting: Boolean;
      const AContext: INTACodeEditorPaintContext);
  end;

var
  GNotifier: INTACodeEditorEvents;
  GNotifierIndex: Integer = -1;
  // The pointer's last position, for a Ctrl press with the mouse still.
  GMouseEditor: TWinControl;
  GMouseX, GMouseY: Integer;
  // The span underlined now: logical row, columns [GFrom, GTo). GEditor nil
  // = none.
  GEditor: TWinControl;
  GRow, GFrom, GTo: Integer;
  // The pointer's logical row and character column, 0 = not over text.
  GMouseRow, GMouseCol: Integer;
  // The editor whose Cursor property shows the hand now, and what it was.
  GCursorEditor: TWinControl;
  GSavedCursor: TCursor;

function CtrlOnlyDown: Boolean;
begin
  Result := (GetKeyState(VK_CONTROL) < 0) and (GetKeyState(VK_SHIFT) >= 0)
    and (GetKeyState(VK_MENU) >= 0);
end;

{ The unasked link under the pointer: logical row and columns, False when
  the pointer is on none. }
function LinkAtPoint(const AEditor: TWinControl; X, Y: Integer;
  out ARow, AFrom, ATo: Integer; out AMouseCol: Integer): Boolean;
var
  LServices: INTACodeEditorServices;
  LState: INTACodeEditorState;
  LLine: INTACodeEditorLineState;
  LColumn, LVisible: Integer;
begin
  Result := False;
  ARow := 0;
  AMouseCol := 0;
  if not Supports(BorlandIDEServices, INTACodeEditorServices, LServices) then
    Exit;
  LState := LServices.EditorState[AEditor];
  if not Assigned(LState) then
    Exit;
  if not PointToTextPos(LState, Point(X, Y), LColumn, LVisible) then
    Exit;
  // A mouse position maps correctly through LineState, folds or not
  // (PasTreeIdePlugin.PaintLines).
  LLine := LState.LineState[LVisible];
  if not Assigned(LLine) or (LLine.LogicalLineNum < 1) then
    Exit;
  ARow := LLine.LogicalLineNum;
  AMouseCol := LColumn;
  Result := UnaskedLinkAt(LLine.Text, LColumn, AFrom, ATo);
end;

{ Whether ALine holds a non-ASCII character at or left of column ACol. }
function NonAsciiUpTo(const ALine: string; ACol: Integer): Boolean;
var
  LIdx: Integer;
begin
  for LIdx := 1 to Length(ALine) do
  begin
    if LIdx > ACol then
      Break;
    if Ord(ALine[LIdx]) > $7F then
      Exit(True);
  end;
  Result := False;
end;

{ Whether AEditor is still one of the IDE's code editors. The two editor
  references above are kept between events, and a tab closed with Ctrl
  held would otherwise leave a freed control to be repainted or asked. }
function IsKnownEditor(const AEditor: TWinControl): Boolean;
var
  LServices: INTACodeEditorServices;
  LEditors: TList<TWinControl>;
begin
  Result := False;
  if not Assigned(AEditor) or
     not Supports(BorlandIDEServices, INTACodeEditorServices, LServices) then
    Exit;
  LEditors := LServices.GetKnownEditors;
  if LEditors = nil then
    Exit;
  try
    Result := LEditors.IndexOf(AEditor) >= 0;
  finally
    LEditors.Free;
  end;
end;

procedure Repaint(const AEditor: TWinControl);
var
  LServices: INTACodeEditorServices;
begin
  if IsKnownEditor(AEditor) and
     Supports(BorlandIDEServices, INTACodeEditorServices, LServices) then
    LServices.InvalidateEditor(AEditor);
end;

{ Whether the mouse pointer is over AEditor's own window right now. }
function PointerOver(const AEditor: TWinControl): Boolean;
var
  LPos: TPoint;
begin
  Result := GetCursorPos(LPos) and (WindowFromPoint(LPos) = AEditor.Handle);
end;

{ THE HAND, through the editor's own Cursor property while a link is under
  the pointer. Setting the cursor on each move alone flickered (Alex,
  2026-12-14): the editor answers the WM_SETCURSOR before every move with
  the cursor its property names, the I-beam, and the hand came back only
  after the move. }
procedure RestoreLinkCursor;
begin
  if Assigned(GCursorEditor) and IsKnownEditor(GCursorEditor) and
     (GCursorEditor.Cursor = crHandPoint) then
    GCursorEditor.Cursor := GSavedCursor;
  GCursorEditor := nil;
end;

procedure SetLinkCursor(const AEditor: TWinControl);
begin
  if AEditor = GCursorEditor then
    Exit;
  RestoreLinkCursor;
  GSavedCursor := AEditor.Cursor;
  // The IDE may have set its own hand first (CtrlHoverLinkVerdict): what is
  // restored when the link goes is the editor's I-beam, never the hand.
  if GSavedCursor = crHandPoint then
    GSavedCursor := crIBeam;
  GCursorEditor := AEditor;
  AEditor.Cursor := crHandPoint;
end;

{ Recomputes the span for the pointer's last position and repaints what
  changed. }
procedure UpdateLink;
var
  LEditor: TWinControl;
  LRow, LFrom, LTo, LMouseRow, LMouseCol: Integer;
begin
  if Assigned(GMouseEditor) and not IsKnownEditor(GMouseEditor) then
    GMouseEditor := nil;
  LEditor := nil;
  LRow := 0;
  LFrom := 0;
  LTo := 0;
  LMouseRow := 0;
  LMouseCol := 0;
  // Only where the IDE does not draw one itself: PasTree selected. With
  // DelphiLSP the IDE underlines these too, and the switch off means the
  // click is not ours either.
  if Assigned(GMouseEditor) and CtrlOnlyDown and CtrlClickNavigation
     and PasTreeIsActiveInsightProvider
     and LinkAtPoint(GMouseEditor, GMouseX, GMouseY, LRow, LFrom, LTo,
       LMouseCol) then
    LEditor := GMouseEditor;
  if Assigned(LEditor) then
    LMouseRow := LRow
  else if Assigned(GMouseEditor) and CtrlOnlyDown then
    // No link of ours, but the IDE may draw one where the pointer is not
    // (DoPaintText): the pointer's place is still wanted.
    LinkAtPoint(GMouseEditor, GMouseX, GMouseY, LMouseRow, LFrom, LTo,
      LMouseCol);
  if (LMouseRow <> GMouseRow) or (LMouseCol <> GMouseCol) then
  begin
    GMouseRow := LMouseRow;
    GMouseCol := LMouseCol;
  end;
  if not Assigned(LEditor) then
  begin
    LFrom := 0;
    LTo := 0;
  end;
  // THE POINTER, as the IDE's own link shows it: the hand. Set on every
  // move, not only on a change - the editor answers each move's
  // WM_SETCURSOR, which comes before the move, with its I-beam again. When
  // the link goes, the editor is asked to set its own cursor back.
  if Assigned(LEditor) then
  begin
    SetLinkCursor(LEditor);
    Winapi.Windows.SetCursor(Screen.Cursors[crHandPoint]);
    // And once more after the IDE has finished with this move: over a wide
    // character its own link test, which misreads the pointer there, sets
    // the I-beam AFTER this event, and the two alternated on every move
    // (Alex, 2026-12-14 - Cyrillic was not affected).
    TThread.ForceQueue(nil,
      procedure
      begin
        if Assigned(GCursorEditor) and (GCursorEditor = GEditor) and
           CtrlOnlyDown and IsKnownEditor(GCursorEditor) and
           GCursorEditor.HandleAllocated and PointerOver(GCursorEditor) then
          Winapi.Windows.SetCursor(Screen.Cursors[crHandPoint]);
      end);
  end
  else
    RestoreLinkCursor;
  if not Assigned(LEditor) and Assigned(GEditor) and IsKnownEditor(GEditor)
    and GEditor.HandleAllocated and PointerOver(GEditor) then
    GEditor.Perform(WM_SETCURSOR, GEditor.Handle,
      MakeLParam(HTCLIENT, WM_MOUSEMOVE));
  if (LEditor = GEditor) and (LRow = GRow) and (LFrom = GFrom)
     and (LTo = GTo) then
    Exit;
  if Assigned(GEditor) and (GEditor <> LEditor) then
    Repaint(GEditor);
  GEditor := LEditor;
  GRow := LRow;
  GFrom := LFrom;
  GTo := LTo;
  if Assigned(LEditor) then
    Repaint(LEditor)
  else
    Repaint(GMouseEditor);
end;

function CtrlHoverLinkVerdict(out AEnabled: Boolean): Boolean;
var
  LServices: INTACodeEditorServices;
  LState: INTACodeEditorState;
  LLine: INTACodeEditorLineState;
  LPos: TPoint;
  LCol, LVisible, LFrom, LTo: Integer;
  LText: string;
begin
  Result := False;
  AEnabled := False;
  if not CtrlClickNavigation then
    Exit;   // the click is not ours: neither is the answer
  if not Assigned(GMouseEditor) or not IsKnownEditor(GMouseEditor) or
     not GMouseEditor.HandleAllocated or not PointerOver(GMouseEditor) then
    Exit;
  // The pointer as it is now, not as the last mouse event of ours left it:
  // which of the two - that event and this question - comes first is the
  // IDE's business.
  if not GetCursorPos(LPos) then
    Exit;
  LPos := GMouseEditor.ScreenToClient(LPos);
  if not Supports(BorlandIDEServices, INTACodeEditorServices, LServices) then
    Exit;
  LState := LServices.EditorState[GMouseEditor];
  if not Assigned(LState) or
     not PointToTextPos(LState, LPos, LCol, LVisible) then
    Exit;
  LLine := LState.LineState[LVisible];
  if not Assigned(LLine) or (LLine.LogicalLineNum < 1) then
    Exit;
  LText := LLine.Text;
  if not NonAsciiUpTo(LText, LCol) then
    Exit;   // the IDE tests the right place here
  Result := True;
  AEnabled := UnaskedLinkAt(LText, LCol, LFrom, LTo);
end;

constructor TCtrlHoverLinkNotifier.Create;
begin
  inherited Create;
  OnEditorMouseMove := DoMouseMove;
{$IF Declared(TEditorKeyboardEvent)}
  OnEditorKeyDown := DoKey;
  OnEditorKeyUp := DoKey;
{$IFEND}
  OnEditorPaintText := DoPaintText;
end;

function TCtrlHoverLinkNotifier.AllowedEvents: TCodeEditorEvents;
begin
  Result := [cevMouseEvents, cevPaintTextEvents];
{$IF Declared(TEditorKeyboardEvent)}
  Include(Result, cevKeyboardEvents);
{$IFEND}
end;

procedure TCtrlHoverLinkNotifier.DoMouseMove(const Editor: TWinControl;
  Shift: TShiftState; X, Y: Integer);
begin
  GMouseEditor := Editor;
  GMouseX := X;
  GMouseY := Y;
  // Cheap when nothing is held and nothing is drawn: no position lookup.
  if not (ssCtrl in Shift) and not Assigned(GEditor) then
    Exit;
  UpdateLink;
end;

{$IF Declared(TEditorKeyboardEvent)}
procedure TCtrlHoverLinkNotifier.DoKey(const Editor: TWinControl; Key: Word;
  Shift: TShiftState; var Handled: Boolean);
begin
  // Ctrl itself, or Shift/Alt joining it (which is no longer the chord the
  // click claims). Never Handled: the key is the editor's.
  if (Key = VK_CONTROL) or (Key = VK_SHIFT) or (Key = VK_MENU) then
    UpdateLink;
end;
{$IFEND}

{ TWO THINGS ON ONE RUN, after the IDE painted it.

  OURS: the span under the pointer, in the editor's Hot Link colour and
  style, underlined.

  THE IDE'S OWN LINK, ERASED where it cannot be trusted. Its link is the
  token at the pointer's CELL column read as a byte column (see
  CtrlHoverLinkVerdict), so at or right of a non-ASCII character it sits on
  another token, or on a part of one - the digit of a name that starts with
  an ideograph, the characters either side of a bracket (Alex, 2026-12-14;
  with Cyrillic, a name to the left lit up as well). Any Hot Link run of the
  pointer's row that reaches such a character is painted back as the plain
  identifier it is; ours is then drawn where the pointer really is. A link
  left of every non-ASCII character is the IDE's and correct, and stays. }
procedure TCtrlHoverLinkNotifier.DoPaintText(const ARect: TRect;
  const AColNum: SmallInt; const AText: string;
  const ASyntaxCode: TOTASyntaxCode; const AHilight, ABeforeEvent: Boolean;
  var AAllowDefaultPainting: Boolean;
  const AContext: INTACodeEditorPaintContext);
var
  LLine: INTACodeEditorLineState;
  LRow, LFrom, LTo, LCol, LIdx: Integer;
  LCanvas: TCanvas;
  LPiece: TRect;
  LOldColor, LColor, LBaseColor: TColor;
  LOldStyle, LBaseStyle, LLinkStyle: TFontStyles;
  LColors: TArray<TColor>;
  LStyles: TArray<TFontStyles>;
  LOurs, LErase: Boolean;
begin
  if ABeforeEvent or (AContext = nil) or (AText = '') then
    Exit;
  // Ctrl let go where no key event of the editor saw it: draw nothing.
  if not CtrlOnlyDown then
    Exit;
  LCanvas := AContext.Canvas;
  LOurs := Assigned(GEditor) and (AContext.EditControl = GEditor);
  LErase := not AHilight and (GMouseRow >= 1) and
    (AContext.EditControl = GMouseEditor) and
    ((ASyntaxCode = atHotLink) or (fsUnderline in LCanvas.Font.Style));
  if not LOurs and not LErase then
    Exit;
  // The run's column in CHARACTERS, which GFrom/GTo are (the mouse's): right
  // of a non-ASCII letter the IDE's own AColNum may count bytes, and the
  // underline sat left of the name by the difference. A run the line text
  // does not confirm is not drawn on.
  LRow := PaintedRow(AContext, AColNum, AText, LLine, LCol);
  if (LCol = 0) or not Assigned(LLine) then
    Exit;
  LErase := LErase and (LRow = GMouseRow) and
    NonAsciiUpTo(LLine.Text, LCol + Length(AText) - 1);
  LFrom := 0;
  LTo := 0;
  if LOurs and (LRow = GRow) then
  begin
    LFrom := GFrom;
    LTo := GTo;
    if LCol > LFrom then
      LFrom := LCol;
    if LCol + Length(AText) < LTo then
      LTo := LCol + Length(AText);
  end;
  LOurs := LTo > LFrom;
  if not LOurs and not LErase then
    Exit;
  LOldColor := LCanvas.Font.Color;
  LOldStyle := LCanvas.Font.Style;
  // What the run is under the link: its own font, or - the IDE's link being
  // erased - the identifier it was before the IDE lit it.
  LBaseColor := LOldColor;
  LBaseStyle := LOldStyle;
  if LErase then
  begin
    LBaseColor := EditorSyntaxColor(atIdentifier, LOldColor);
    if (LBaseColor = clNone) or (LBaseColor = clDefault) then
      LBaseColor := LOldColor;
    LBaseStyle := EditorSyntaxStyle(atIdentifier) - [fsUnderline];
  end;
  // The editor's own Hot Link element; a selected run keeps the selection's
  // text colour, the one readable on that background.
  if AHilight then
    LColor := LOldColor
  else
    LColor := EditorSyntaxColor(atHotLink, LOldColor);
  if (LColor = clNone) or (LColor = clDefault) then
    LColor := LOldColor;
  LLinkStyle := LBaseStyle + EditorSyntaxStyle(atHotLink) + [fsUnderline];
  // A run with a wide character is repainted whole, the type colours the
  // colouring gave it kept (PasTreeIdePlugin.PaintLines.RepaintWideRun):
  // a token overpainted alone left the IDE's glyph edges beside it and the
  // underlined name a few pixels off, left or right (Alex, 2026-12-14).
  if IsWideRun(AText) then
  begin
    if RecallWideRun(ARect, AText, LColors, LStyles) then
    begin
      if LErase then
        // The colouring saw the IDE's link font: what it left in that font
        // is plain text, what it coloured keeps its colour.
        for LIdx := 0 to High(LColors) do
          if LColors[LIdx] = LOldColor then
          begin
            LColors[LIdx] := LBaseColor;
            LStyles[LIdx] := LBaseStyle;
          end
          else
            LStyles[LIdx] := LStyles[LIdx] - [fsUnderline];
    end
    else
    begin
      SetLength(LColors, Length(AText));
      SetLength(LStyles, Length(AText));
      for LIdx := 0 to High(LColors) do
      begin
        LColors[LIdx] := LBaseColor;
        LStyles[LIdx] := LBaseStyle;
      end;
    end;
    if LOurs then
      for LIdx := LFrom - LCol to LTo - LCol - 1 do
      begin
        LColors[LIdx] := LColor;
        LStyles[LIdx] := LLinkStyle;
      end;
    RepaintWideRun(LCanvas, ARect, AText, LColors, LStyles, LOldStyle);
    LCanvas.Font.Color := LOldColor;
    Exit;
  end;
  if LErase then
  begin
    LCanvas.Font.Color := LBaseColor;
    LCanvas.Font.Style := LBaseStyle;
    LCanvas.FillRect(ARect);
    LCanvas.TextRect(ARect, ARect.Left, ARect.Top, AText);
  end;
  if LOurs then
  begin
    // Columns -> pixels within the run's own rect, as SemanticPaint does;
    // the brush is the run's background.
    LPiece := Rect(
      RunPixelX(AContext, ARect, AText, LFrom - LCol),
      ARect.Top,
      RunPixelX(AContext, ARect, AText, LTo - LCol),
      ARect.Bottom);
    LCanvas.Font.Color := LColor;
    LCanvas.Font.Style := LLinkStyle;
    LCanvas.FillRect(LPiece);
    LCanvas.TextRect(LPiece, LPiece.Left, LPiece.Top,
      Copy(AText, LFrom - LCol + 1, LTo - LFrom));
  end;
  LCanvas.Font.Color := LOldColor;
  LCanvas.Font.Style := LOldStyle;
end;

procedure InitializeCtrlHoverLink;
var
  LServices: INTACodeEditorServices;
begin
  if GNotifierIndex >= 0 then
    Exit;
  if not Supports(BorlandIDEServices, INTACodeEditorServices, LServices) then
    Exit;
  GNotifier := TCtrlHoverLinkNotifier.Create;
  GNotifierIndex := LServices.AddEditorEventsNotifier(GNotifier);
  if GNotifierIndex < 0 then
    GNotifier := nil;   // refcount frees it
end;

procedure FinalizeCtrlHoverLink;
var
  LServices: INTACodeEditorServices;
begin
  RestoreLinkCursor;
  GEditor := nil;
  GMouseEditor := nil;
  if GNotifierIndex < 0 then
    Exit;
  if Supports(BorlandIDEServices, INTACodeEditorServices, LServices) then
    LServices.RemoveEditorEventsNotifier(GNotifierIndex);
  GNotifierIndex := -1;
  GNotifier := nil;
end;

{$ELSE}

function CtrlHoverLinkVerdict(out AEnabled: Boolean): Boolean;
begin
  AEnabled := False;
  Result := False;
end;

procedure InitializeCtrlHoverLink;
begin
end;

procedure FinalizeCtrlHoverLink;
begin
end;

{$IFEND}

end.
