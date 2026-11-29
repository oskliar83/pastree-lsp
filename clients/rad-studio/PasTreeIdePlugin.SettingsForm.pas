unit PasTreeIdePlugin.SettingsForm;

{
  The settings dialog. Laid out in the FORM DESIGNER - this is the one unit in
  the package with a .dfm, and that is on purpose: it is the only part of the
  plugin whose appearance is a matter of taste rather than of behaviour, so it
  should be adjustable by dragging things around rather than by editing
  coordinates in code.

  NO SWITCH FOR THE STRUCTURE PANE OUTLINE (0.76.3): it is part of PasTree
  being the Insight Provider - with PasTree selected nothing else fills the
  pane, with RAD Studio selected DelphiLSP does - so the Code Insight Manager
  choice is its switch (PasTreeIdePlugin.Outline).

  THREE TABS SINCE 0.33.0 - Navigation (what a click or a key resolves to),
  Editing (what changes code), Diagnostics (the log) - because seven switches
  in two group boxes had become a column that no longer fit the screen at the
  IDE's default DPI. A switch goes on the tab that answers "what does this
  turn off": a feature that EDITS the user's code is Editing regardless of
  how it is triggered. Code Insight holds what replaces one of the IDE's own
  insight features - Tooltip symbol insight and, since 0.63.4, Errors Insight
  (moved there from Highlighting: it is a choice between the IDE's Error
  Insight and ours, not a colour) - and, since 0.68.0, the Code Insight
  Manager choice (PasTree by default since 0.79.0) (PasTreeIdePlugin.CodeInsight),
  and since 0.83.0 whether a unit with a missing used unit reports its
  undeclared identifiers - a question of which errors are shown, beside
  Errors Insight rather than on Diagnostics, which is the log.
  Hints/Warnings (0.96.0) holds whether the analysis reports the compiler's
  hints and its warnings at all, both on by default; which of them is the
  project's own business (its options and directives). Highlighting came later, and IDE Fixes (0.59.0) holds
  what corrects the IDE's own behaviour rather than adding a feature - first
  the form designer's Explicit* properties (PasTreeIdePlugin.DfmExplicitFix),
  then the unchanged StyleElements of inherited forms (0.60.0,
  PasTreeIdePlugin.DfmStyleElementsFix). Performance (0.67.0) holds the
  analysis thread count and the Benchmark box - the one place the dialog
  talks to a server (LspBenchmark), because comparing thread counts is only
  useful with the figures next to the choice. Formatting (0.86.0) is the
  one tab NOT in the .dfm: it is built in code from the formatter's option
  table (BuildFormatTab), so an option the library adds needs one line in
  PasTreeIdePlugin.FormatText and no form edit.

  IF YOU ARE EDITING THE .dfm: the only names the code depends on are the ones
  bound below (the checkboxes, their hint labels, the readout labels and the
  link). Move them, resize them, restyle them freely; renaming or deleting one breaks the
  build, which is the intended tripwire.

  THEMED THE IDE'S OWN WAY, not styled by hand. IOTAIDEThemingServices does two
  things here that hand-picked colors cannot: RegisterFormClass makes the form
  participate in the IDE's style hooks at all, and ApplyTheme fixes up the
  controls that have no hook of their own (TLabel, TPanel, TBevel - the
  interface documents exactly that list). Without both, this dialog is a bright
  form in a dark IDE. Both calls are optional-by-Supports, so an IDE without
  the service - or with theming switched off - simply gets the unthemed form
  rather than no dialog.

  The version readout is the same pair PasLsp.ProductVersion exists to answer:
  the compiled-in version, and the BINARY's own timestamp, which is the thing
  that says whether the BPL currently loaded is the one just built. See that
  unit's header for why the stamp comes from the file rather than the compiler.
}

interface

uses
  System.Classes,
  System.UITypes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  PasTreeIdePlugin.FormatText;

type
  TPasTreeSettingsForm = class(TForm)
    pnlHeader: TPanel;
    imgLogo: TImage;
    lblProduct: TLabel;
    lblVersion: TLabel;
    lbPasTreeVersion: TLabel;
    lblBuilt: TLabel;
    lnkHome: TLinkLabel;
    lnkHomePasTree: TLinkLabel;
    lnkHomeObjPasSpec: TLinkLabel;
    bvlHeader: TBevel;
    pgcSettings: TPageControl;
    tsNavigation: TTabSheet;
    tsEditing: TTabSheet;
    tsCodeInsight: TTabSheet;
    tsDiagnostics: TTabSheet;
    chkCtrlClick: TCheckBox;
    lblCtrlClickHint: TLabel;
    chkDeclImplToggle: TCheckBox;
    lblDeclImplToggleHint: TLabel;
    chkFindAll: TCheckBox;
    lblFindAllHint: TLabel;
    chkFindRefsImplHeaders: TCheckBox;
    chkGoTo: TCheckBox;
    lblGoToHint: TLabel;
    chkUnitDialogs: TCheckBox;
    lblUnitDialogsHint: TLabel;
    chkRename: TCheckBox;
    lblRenameHint: TLabel;
    chkBlockCompletion: TCheckBox;
    lblBlockCompletionHint: TLabel;
    chkTooltipSymbolInsight: TCheckBox;
    lblTooltipSymbolInsightHint: TLabel;
    lblErrorSquiggles: TLabel;
    cbxErrorSquiggles: TComboBox;
    lblErrorSquigglesHint: TLabel;
    chkNativeErrorInsight: TCheckBox;
    chkErrorMarks: TCheckBox;
    chkUndeclaredBehindMissing: TCheckBox;
    lblUndeclaredBehindMissingHint: TLabel;
    lblInsightManager: TLabel;
    cbxInsightManager: TComboBox;
    lblInsightManagerHint: TLabel;
    chkCompletionBoldNames: TCheckBox;
    chkClassComplete: TCheckBox;
    lblClassCompleteHint: TLabel;
    lblClassCompleteOrder: TLabel;
    cbxClassCompleteOrder: TComboBox;
    chkLogging: TCheckBox;
    lblLoggingHint: TLabel;
    chkAdvancedLogging: TCheckBox;
    lblAdvancedLoggingHint: TLabel;
    chkClearLogOnOpen: TCheckBox;
    lblClearLogOnOpenHint: TLabel;
    chkLogAllIdeCrashes: TCheckBox;
    lblLogAllIdeCrashesHint: TLabel;
    tsHighlighting: TTabSheet;
    chkHighlightTypes: TCheckBox;
    lblTypeColor: TLabel;
    cbxTypeColor: TColorBox;
    chkTypeBold: TCheckBox;
    chkTypeItalic: TCheckBox;
    chkTypeUnderline: TCheckBox;
    lblPreview: TLabel;
    pbxPreview: TPaintBox;
    chkHighlightInactive: TCheckBox;
    lblHighlightInactiveHint: TLabel;
    tsIdeFixes: TTabSheet;
    chkNoExplicitProps: TCheckBox;
    lblNoExplicitPropsHint: TLabel;
    chkNoDefaultStyleElements: TCheckBox;
    lblNoDefaultStyleElementsHint: TLabel;
    tsPerformance: TTabSheet;
    lblThreads: TLabel;
    cbxThreads: TComboBox;
    lblThreadsHint: TLabel;
    lblParseMode: TLabel;
    cbxParseMode: TComboBox;
    lblLightHint: TLabel;
    grpBenchmark: TGroupBox;
    lblBenchmarkHint: TLabel;
    btnAnalyze: TButton;
    lblBenchmarkStatus: TLabel;
    tmrBenchmark: TTimer;
    tsHintsWarnings: TTabSheet;
    chkCompilerHints: TCheckBox;
    lblCompilerHintsHint: TLabel;
    chkCompilerWarnings: TCheckBox;
    lblCompilerWarningsHint: TLabel;
    btnOK: TButton;
    btnCancel: TButton;
    procedure btnAnalyzeClick(Sender: TObject);
    procedure tmrBenchmarkTimer(Sender: TObject);
    procedure lnkHomeLinkClick(Sender: TObject; const Link: string; LinkType: TSysLinkType);
    procedure chkLoggingClick(Sender: TObject);
    procedure chkClassCompleteClick(Sender: TObject);
    procedure chkFindAllClick(Sender: TObject);
    procedure chkHighlightTypesClick(Sender: TObject);
    procedure TypeStyleChanged(Sender: TObject);
    procedure pbxPreviewPaint(Sender: TObject);
    procedure cbxInsightManagerChange(Sender: TObject);
  private
    // The Errors Insight choice the user made, kept while PasTree as the
    // Code Insight Manager forces it - see cbxInsightManagerChange.
    FErrorSquigglesOwn: Boolean;
    FErrorSquigglesHint: string;
    // cbxThreads' values, parallel to its items: 0 = Auto, else a count.
    FThreadChoices: TArray<Integer>;
    FBenchmarkStart: UInt64;
    // The Formatting tab, built in code from cFormatOptions (BuildFormatTab).
    FFormatSwitch: TCheckBox;
    FFormatControls: TArray<TControl>;
    FFormatDerive: TButton;
    FFormatStatus: TLabel;
    procedure FormatDeriveClick(Sender: TObject);
    procedure FormatDerived(const AResult: TFormatInference);
    function TypeStyles: TFontStyles;
    procedure FillThreads(ACurrent: Integer);
    function SelectedThreads: Integer;
    procedure BenchmarkFinished(AOk: Boolean; const AText: string);
    procedure FormatDefaultsClick(Sender: TObject);
    procedure FormatSwitchClick(Sender: TObject);
    function ReflowContainer(AParent: TWinControl; AClientWidth: Integer): Integer;
    procedure DpiChanged(Sender: TObject; OldDPI, NewDPI: Integer);
  public
    destructor Destroy; override;
    procedure BuildFormatTab;
    procedure ReflowHints;
    procedure ShowFormatValues(const AValues: TFormatValues);
    function FormatValues: TFormatValues;
  end;

var
  // FOR THE FORM DESIGNER ONLY, and DELIBERATELY NEVER ASSIGNED. The designer
  // expects the variable the New Form wizard would have written, and opening
  // the .dfm is the whole reason this unit has one. Nothing creates into it:
  // ExecuteSettingsDialog owns its instance and frees it, which is what a
  // modal dialog in a designtime package must do - a global form left alive
  // is the flavour of dangling this package unregisters everything else to
  // avoid.
  PasTreeSettingsForm: TPasTreeSettingsForm = nil;

/// <summary>
/// Shows the dialog modally and, on OK, writes the settings back. Returns
/// True if anything was saved - the caller uses that to decide whether to act
/// on a change, so "the user pressed Cancel" and "the user pressed OK" are
/// distinguishable without inspecting the values.
/// </summary>
function ExecuteSettingsDialog: Boolean;

implementation

{$R *.dfm}

uses
  System.SysUtils,
  System.Math,
  Winapi.Windows,
  Winapi.ShellAPI,
  Vcl.Graphics,
  Vcl.Themes,
  Vcl.Dialogs,
  ToolsAPI,
  PasLsp.ProductVersion,
  PasTreeIdePlugin.LspSession,
  PasTreeIdePlugin.Settings;

const
  cHomeUrl = 'https://github.com/oskliar83/pastree-lsp';

procedure TPasTreeSettingsForm.lnkHomeLinkClick(Sender: TObject;
  const Link: string; LinkType: TSysLinkType);
begin
  // The URL comes from the .dfm's own markup, so restyling the link cannot
  // silently change where it goes - and a link with no href does nothing
  // rather than opening a blank browser.
  if Link <> '' then
    ShellExecute(0, 'open', PChar(Link), nil, nil, SW_SHOWNORMAL);
end;

{ "Advanced logging" is meaningless with nothing to write it to, and a tickable
  box that does nothing is worse than a greyed one - it reads as a setting that
  was ignored. Its VALUE is deliberately left alone while it is greyed: turning
  the log off and on again gets the detail choice back rather than silently
  resetting it. }
procedure TPasTreeSettingsForm.chkLoggingClick(Sender: TObject);
begin
  chkAdvancedLogging.Enabled := chkLogging.Checked;
  lblAdvancedLoggingHint.Enabled := chkLogging.Checked;
  chkClearLogOnOpen.Enabled := chkLogging.Checked;
  lblClearLogOnOpenHint.Enabled := chkLogging.Checked;
end;

{ The body order means nothing when Ctrl+Shift+C is the IDE's own - greyed
  for chkLoggingClick's reason, its value kept for the same one. }
procedure TPasTreeSettingsForm.chkClassCompleteClick(Sender: TObject);
begin
  lblClassCompleteOrder.Enabled := chkClassComplete.Checked;
  cbxClassCompleteOrder.Enabled := chkClassComplete.Checked;
end;

{ PASTREE AS THE CODE INSIGHT MANAGER FORCES PASTREE'S UNDERLINES: the IDE's
  Error Insight takes its errors from the selected provider alone (SPEC.md,
  the 2026-10-20 spike), so beside PasTree it underlines nothing. The Errors
  Insight choice then shows PasTree, greyed, with the reason in its hint
  line; the user's own choice is kept and comes back with RAD Studio. }
procedure TPasTreeSettingsForm.cbxInsightManagerChange(Sender: TObject);
var
  LForced: Boolean;
begin
  LForced := cbxInsightManager.ItemIndex = 1;
  if FErrorSquigglesHint = '' then
    FErrorSquigglesHint := lblErrorSquigglesHint.Caption;
  // Leaving the editable state: what it showed is the user's choice.
  if LForced and cbxErrorSquiggles.Enabled then
    FErrorSquigglesOwn := cbxErrorSquiggles.ItemIndex = 1;
  lblErrorSquiggles.Enabled := not LForced;
  cbxErrorSquiggles.Enabled := not LForced;
  if LForced then
  begin
    cbxErrorSquiggles.ItemIndex := 1;
    lblErrorSquigglesHint.Caption := 'PasTree draws them while it is the'
      + ' Code Insight Manager: the IDE''s Error Insight takes its errors'
      + ' from DelphiLSP alone, and beside PasTree it underlines nothing.';
  end
  else
  begin
    cbxErrorSquiggles.ItemIndex := Ord(FErrorSquigglesOwn);
    lblErrorSquigglesHint.Caption := FErrorSquigglesHint;
  end;
  // Our list's option, so greyed with RAD Studio's list - value kept.
  chkCompletionBoldNames.Enabled := LForced;
  // Fed only while PasTree is the provider - greyed otherwise, value kept.
  chkNativeErrorInsight.Enabled := LForced;
  // The two hint texts are not the same length.
  ReflowHints;
end;

{ THE WRAPPED HINT LABELS ARE LAID OUT AGAIN AT THE FORM'S REAL DPI. In the
  .dfm each is an AutoSize + WordWrap TLabel with the next row placed right
  under the height it has at 96 dpi. An auto-sized label shrinks its Width to
  its longest wrapped line, that width is then scaled, and at 225% the scaled
  font no longer breaks at the same words: the text takes a line more, the
  label grows downwards and lies over the next row (seen on a 4K laptop,
  2026-11-29). Scaling cannot fix what depends on where words break, so every
  wrapped label gets a width from its container, the height its text needs
  there, and whatever starts below it moves down by the difference. It only
  ever grows a label, so running it again (a DPI change, a caption swapped
  at run time) is harmless. Returns how far the container's content grew. }
function TPasTreeSettingsForm.ReflowContainer(AParent: TWinControl;
  AClientWidth: Integer): Integer;
var
  LItems: TArray<TControl>;
  LItem, LOther: TControl;
  LLabel: TLabel;
  LIdx, LSwap, LDelta, LWidth: Integer;
  LRect: TRect;
begin
  Result := 0;
  SetLength(LItems, AParent.ControlCount);
  for LIdx := 0 to AParent.ControlCount - 1 do
    LItems[LIdx] := AParent.Controls[LIdx];
  // Top to bottom: a label's growth moves the ones under it before their
  // turn. A handful of controls per page - insertion sort.
  for LIdx := 1 to High(LItems) do
  begin
    LItem := LItems[LIdx];
    LSwap := LIdx - 1;
    while (LSwap >= 0) and (LItems[LSwap].Top > LItem.Top) do
    begin
      LItems[LSwap + 1] := LItems[LSwap];
      Dec(LSwap);
    end;
    LItems[LSwap + 1] := LItem;
  end;

  for LIdx := 0 to High(LItems) do
  begin
    LItem := LItems[LIdx];
    LDelta := 0;
    if (LItem is TLabel) and TLabel(LItem).WordWrap then
    begin
      LLabel := TLabel(LItem);
      LLabel.AutoSize := False;
      // 36 at 96 dpi is the right margin the pages were drawn with.
      LWidth := Max(LLabel.Width,
        AClientWidth - LLabel.Left - MulDiv(36, CurrentPPI, 96));
      Canvas.Font := LLabel.Font;
      LRect := Rect(0, 0, LWidth, 0);
      DrawText(Canvas.Handle, PChar(LLabel.Caption), Length(LLabel.Caption),
        LRect, DT_CALCRECT or DT_WORDBREAK or DT_EXPANDTABS);
      LDelta := Max(0, LRect.Bottom - LLabel.Height);
      LLabel.SetBounds(LLabel.Left, LLabel.Top, LWidth,
        LLabel.Height + LDelta);
    end
    else if LItem is TGroupBox then
    begin
      LDelta := ReflowContainer(TGroupBox(LItem), LItem.ClientWidth);
      LItem.Height := LItem.Height + LDelta;
    end;
    if LDelta = 0 then
      Continue;
    Inc(Result, LDelta);
    for LSwap := LIdx + 1 to High(LItems) do
    begin
      LOther := LItems[LSwap];
      if LOther.Top <= LItem.Top then
        Continue;
      // Held to the bottom edge (the Formatting tab's scroll box): it gives
      // up the height instead of leaving the page.
      if [akTop, akBottom] <= LOther.Anchors then
        LOther.SetBounds(LOther.Left, LOther.Top + LDelta, LOther.Width,
          Max(0, LOther.Height - LDelta))
      else
        LOther.Top := LOther.Top + LDelta;
    end;
  end;
end;

{ Every page; a page whose content no longer fits makes the dialog taller by
  the worst overflow, the page control and the buttons with it. A hidden tab
  sheet is not aligned until it is shown, so the pages are measured by the
  page control's display rectangle rather than by their own. }
type
  // DisplayRect is protected.
  TPageControlAccess = class(TPageControl);

procedure TPasTreeSettingsForm.ReflowHints;
var
  LIdx, LCtl, LBottom, LOverflow: Integer;
  LPage: TTabSheet;
  LDisplay: TRect;
begin
  LDisplay := TPageControlAccess(pgcSettings).DisplayRect;
  LOverflow := 0;
  for LIdx := 0 to pgcSettings.PageCount - 1 do
  begin
    LPage := pgcSettings.Pages[LIdx];
    if ReflowContainer(LPage, LDisplay.Width) = 0 then
      Continue;
    LBottom := 0;
    for LCtl := 0 to LPage.ControlCount - 1 do
      if not (akBottom in LPage.Controls[LCtl].Anchors) then
        LBottom := Max(LBottom, LPage.Controls[LCtl].BoundsRect.Bottom);
    LOverflow := Max(LOverflow,
      LBottom + MulDiv(8, CurrentPPI, 96) - LDisplay.Height);
  end;
  if LOverflow > 0 then
  begin
    ClientHeight := ClientHeight + LOverflow;
    pgcSettings.Height := pgcSettings.Height + LOverflow;
    btnOK.Top := btnOK.Top + LOverflow;
    btnCancel.Top := btnCancel.Top + LOverflow;
  end;
end;

procedure TPasTreeSettingsForm.DpiChanged(Sender: TObject; OldDPI,
  NewDPI: Integer);
begin
  ReflowHints;
end;

{ Find References lives in the Find All submenu and nowhere else, so its
  option is greyed with it - for chkLoggingClick's reason, value kept. }
procedure TPasTreeSettingsForm.chkFindAllClick(Sender: TObject);
begin
  chkFindRefsImplHeaders.Enabled := chkFindAll.Checked;
end;

procedure TPasTreeSettingsForm.chkHighlightTypesClick(Sender: TObject);
begin
  lblTypeColor.Enabled := chkHighlightTypes.Checked;
  cbxTypeColor.Enabled := chkHighlightTypes.Checked;
  chkTypeBold.Enabled := chkHighlightTypes.Checked;
  chkTypeItalic.Enabled := chkHighlightTypes.Checked;
  chkTypeUnderline.Enabled := chkHighlightTypes.Checked;
  lblPreview.Enabled := chkHighlightTypes.Checked;
  pbxPreview.Invalidate;
end;

procedure TPasTreeSettingsForm.TypeStyleChanged(Sender: TObject);
begin
  pbxPreview.Invalidate;
end;

function TPasTreeSettingsForm.TypeStyles: TFontStyles;
begin
  Result := [];
  if chkTypeBold.Checked then
    Include(Result, fsBold);
  if chkTypeItalic.Checked then
    Include(Result, fsItalic);
  if chkTypeUnderline.Checked then
    Include(Result, fsUnderline);
end;

{ One declaration in the editor's font, the type names in the chosen colour
  and style, the rest in the window text colour - what the editor will show
  after OK. Themed through StyleServices, as the rest of the form is. }
procedure TPasTreeSettingsForm.pbxPreviewPaint(Sender: TObject);
var
  LCanvas: TCanvas;
  LX, LY: Integer;
  LPlain: TColor;

  procedure Put(const AText: string; AType: Boolean);
  begin
    if AType and chkHighlightTypes.Checked then
    begin
      LCanvas.Font.Color := cbxTypeColor.Selected;
      LCanvas.Font.Style := TypeStyles;
    end
    else
    begin
      LCanvas.Font.Color := LPlain;
      LCanvas.Font.Style := [];
    end;
    LCanvas.TextOut(LX, LY, AText);
    Inc(LX, LCanvas.TextWidth(AText));
  end;

begin
  LCanvas := pbxPreview.Canvas;
  LCanvas.Brush.Color := StyleServices.GetSystemColor(clWindow);
  LCanvas.FillRect(pbxPreview.ClientRect);
  LPlain := StyleServices.GetSystemColor(clWindowText);
  LCanvas.Font.Name := 'Consolas';
  LCanvas.Font.Size := 10;
  LCanvas.Brush.Style := bsClear;
  LX := 8;
  LY := (pbxPreview.Height - LCanvas.TextHeight('Tg')) div 2;
  Put('FItems: ', False);
  Put('TList', True);
  Put('<', False);
  Put('TItem', True);
  Put('>; Count: ', False);
  Put('Integer', True);
  Put(';', False);
  LCanvas.Brush.Style := bsSolid;
end;

{ Auto, then 1, 2, 4, 8 ... below the logical core count, then the count
  itself. 1 is not a pool width - PasTree's pool is never below 2 - but its
  SingleThreaded mode, every stage on one thread (the server's
  ApplyInitOptions). A stored value not in the list - set on a machine with
  more cores - is kept as its own item rather than lost. }
procedure TPasTreeSettingsForm.FillThreads(ACurrent: Integer);
var
  LCores, LCount, LIndex: Integer;

  procedure Add(AValue: Integer; const AText: string);
  begin
    cbxThreads.Items.Add(AText);
    FThreadChoices := FThreadChoices + [AValue];
  end;

begin
  LCores := CPUCount;
  cbxThreads.Items.Clear;
  FThreadChoices := nil;
  Add(0, Format('Auto (%d threads)', [Max(2, LCores)]));
  Add(1, '1 thread');
  LCount := 2;
  while LCount < LCores do
  begin
    Add(LCount, Format('%d threads', [LCount]));
    LCount := LCount * 2;
  end;
  if LCores >= 2 then
    Add(LCores, Format('%d threads (all cores)', [LCores]));
  cbxThreads.ItemIndex := -1;
  for LIndex := 0 to High(FThreadChoices) do
    if FThreadChoices[LIndex] = ACurrent then
      cbxThreads.ItemIndex := LIndex;
  if cbxThreads.ItemIndex < 0 then
  begin
    Add(ACurrent, Format('%d threads', [ACurrent]));
    cbxThreads.ItemIndex := High(FThreadChoices);
  end;
end;

function TPasTreeSettingsForm.SelectedThreads: Integer;
begin
  if (cbxThreads.ItemIndex >= 0) and
     (cbxThreads.ItemIndex <= High(FThreadChoices)) then
    Result := FThreadChoices[cbxThreads.ItemIndex]
  else
    Result := 0;
end;

{ The benchmark result's parsing mode: Fast with the number of library units
  it analyzed interface-only, or Full - which a Fast run with no library
  trees (no library paths) is as well. }
function ParseModeText(const AResult: TLspBenchmarkResult): string;
begin
  if AResult.LightUnits > 0 then
    Result := Format('Fast mode (%d library units interface-only)',
      [AResult.LightUnits])
  else
    Result := 'Full mode';
end;

{ A full analysis of the active project from nothing (pastree/benchmark), on
  the count and parsing mode selected NOW - saved or not, so they can be
  compared without closing the dialog; LspEndBenchmark, when the dialog
  closes, puts the settings back in charge. The timer shows the server's progress; the figures
  come from the server when the run finalizes. }
procedure TPasTreeSettingsForm.btnAnalyzeClick(Sender: TObject);
var
  LForm: TPasTreeSettingsForm;
begin
  LForm := Self;
  FBenchmarkStart := GetTickCount64;
  btnAnalyze.Enabled := False;
  cbxThreads.Enabled := False;
  cbxParseMode.Enabled := False;
  lblBenchmarkStatus.Caption := 'Starting...';
  if not LspBenchmark(SelectedThreads, cbxParseMode.ItemIndex <> 1,
    procedure(const AResult: TLspBenchmarkResult)
    begin
      if not AResult.Ok then
        LForm.BenchmarkFinished(False, 'Failed: ' + AResult.Error)
      else
        LForm.BenchmarkFinished(True, Format(
          '%d units in %s s on %s, %s.'#13#10
          + 'Memory: %d MB at peak, %d MB held after (server process;'
          + ' %d MB before the run).',
          [AResult.Units,
           FormatFloat('0.0', AResult.Ms / 1000),
           ThreadsText(AResult.Threads), ParseModeText(AResult),
           AResult.CommitPeakMB, AResult.CommitAfterMB,
           AResult.CommitBeforeMB]));
    end) then
  begin
    BenchmarkFinished(False,
      'No project to analyze - open one, or check the Messages window.');
    Exit;
  end;
  tmrBenchmark.Enabled := True;
end;

procedure TPasTreeSettingsForm.tmrBenchmarkTimer(Sender: TObject);
var
  LText: string;
  LRunningMs: UInt64;
  LElapsed: string;
begin
  LElapsed := FormatFloat('0.0', (GetTickCount64 - FBenchmarkStart) / 1000)
    + ' s';
  if not LspBenchmarkStatus(LText, LRunningMs) then
  begin
    // Starting is a phase; stopped or failed is the end - the server that
    // would have reported is gone.
    if LText = 'starting the server' then
      lblBenchmarkStatus.Caption := 'Starting the server... ' + LElapsed
    else
      BenchmarkFinished(False, 'Stopped: ' + LText);
    Exit;
  end;
  if LText = '' then
    LText := 'analyzing';
  lblBenchmarkStatus.Caption := Format('Analyzing: %s, %s', [LText, LElapsed]);
end;

procedure TPasTreeSettingsForm.BenchmarkFinished(AOk: Boolean;
  const AText: string);
begin
  tmrBenchmark.Enabled := False;
  btnAnalyze.Enabled := True;
  cbxThreads.Enabled := True;
  cbxParseMode.Enabled := True;
  lblBenchmarkStatus.Caption := AText;
end;

{ THE FORMATTING TAB IS BUILT IN CODE, not in the .dfm: one row of
  PasTreeIdePlugin.FormatText.cFormatOptions is one control here, so an
  option the library adds appears on this page with its one line in that
  table and nothing else. Grouped as the table groups them (indentation,
  line breaks, spaces, capitalization); a Boolean is a check box, a number
  an edit with an up-down, a choice a drop-down. Built before the theme is
  applied (ExecuteSettingsDialog), so the IDE themes these controls with
  the rest. Scaled from 96 dpi by the form's own PPI. }
procedure TPasTreeSettingsForm.BuildFormatTab;
var
  LTab: TTabSheet;
  LScroll: TScrollBox;
  LGroup: TGroupBox;
  LLabel: TLabel;
  LCheck: TCheckBox;
  LCombo: TComboBox;
  LEdit: TEdit;
  LUpDown: TUpDown;
  LButton: TButton;
  LIdx, LTop, LGroupTop, LRowTop: Integer;
  LGroupName, LChoice: string;
  LDef: TFormatOptionDef;

  function S(AValue: Integer): Integer;
  begin
    Result := MulDiv(AValue, CurrentPPI, 96);
  end;

begin
  SetLength(FFormatControls, Length(cFormatOptions));
  LTab := TTabSheet.Create(Self);
  LTab.PageControl := pgcSettings;
  LTab.Caption := 'Formatting';
  // Where Diagnostics stood in the .dfm, and Diagnostics last (Alex,
  // 0.88.3): the style is set far more often than what Diagnostics holds.
  LTab.PageIndex := tsDiagnostics.PageIndex;
  tsDiagnostics.PageIndex := pgcSettings.PageCount - 1;

  FFormatSwitch := TCheckBox.Create(Self);
  FFormatSwitch.Parent := LTab;
  FFormatSwitch.SetBounds(S(16), S(12), S(430), S(17));
  FFormatSwitch.Caption := 'Format (Ctrl+D: the line or the selection; Ctrl+Alt+D: the unit)';
  FFormatSwitch.OnClick := FormatSwitchClick;
  LLabel := TLabel.Create(Self);
  LLabel.Parent := LTab;
  LLabel.AutoSize := False;
  LLabel.WordWrap := True;
  LLabel.SetBounds(S(34), S(32), S(420), S(30));
  LLabel.Caption := 'The PasTree formatter instead of the IDE''s: indentation, '
    + 'line breaks, spacing and case; comments and directives untouched. '
    + 'Off: Ctrl+D is the IDE''s own formatter again.';

  LButton := TButton.Create(Self);
  LButton.Parent := LTab;
  LButton.SetBounds(S(16), S(66), S(120), S(25));
  LButton.Caption := 'Reset to defaults';
  LButton.OnClick := FormatDefaultsClick;

  FFormatDerive := TButton.Create(Self);
  FFormatDerive.Parent := LTab;
  FFormatDerive.SetBounds(S(144), S(66), S(140), S(25));
  FFormatDerive.Caption := 'Derive from project';
  FFormatDerive.Hint := 'Set every option to the style the active project''s '
    + 'own units are written in (library units aside); nothing is saved '
    + 'until OK.';
  FFormatDerive.ShowHint := True;
  FFormatDerive.OnClick := FormatDeriveClick;
  FFormatStatus := TLabel.Create(Self);
  FFormatStatus.Parent := LTab;
  FFormatStatus.AutoSize := False;
  FFormatStatus.EllipsisPosition := epEndEllipsis;
  FFormatStatus.SetBounds(S(292), S(71), S(168), S(15));
  FFormatStatus.Caption := '';

  LScroll := TScrollBox.Create(Self);
  LScroll.Parent := LTab;
  LScroll.BorderStyle := bsNone;
  LScroll.SetBounds(0, S(98), LTab.ClientWidth, LTab.ClientHeight - S(98));
  LScroll.Anchors := [akLeft, akTop, akRight, akBottom];
  LScroll.VertScrollBar.Tracking := True;

  LTop := S(4);
  LGroup := nil;
  LGroupName := '';
  LGroupTop := 0;
  LRowTop := 0;
  for LIdx := 0 to High(cFormatOptions) do
  begin
    LDef := cFormatOptions[LIdx];
    if (LGroup = nil) or (LDef.Group <> LGroupName) then
    begin
      if LGroup <> nil then
      begin
        LGroup.Height := LRowTop + S(8);
        LTop := LGroupTop + LGroup.Height + S(8);
      end;
      LGroup := TGroupBox.Create(Self);
      LGroup.Parent := LScroll;
      LGroup.Caption := LDef.Group;
      LGroup.SetBounds(S(12), LTop, S(440), S(40));
      LGroupName := LDef.Group;
      LGroupTop := LTop;
      LRowTop := S(22);
    end;
    case LDef.Kind of
      fokBoolean:
        begin
          LCheck := TCheckBox.Create(Self);
          LCheck.Parent := LGroup;
          LCheck.SetBounds(S(12), LRowTop, S(416), S(17));
          LCheck.Caption := LDef.Caption;
          FFormatControls[LIdx] := LCheck;
          Inc(LRowTop, S(24));
        end;
      fokInteger, fokChoice:
        begin
          LLabel := TLabel.Create(Self);
          LLabel.Parent := LGroup;
          LLabel.SetBounds(S(12), LRowTop + S(3), S(300), S(15));
          LLabel.Caption := LDef.Caption;
          if LDef.Kind = fokInteger then
          begin
            LEdit := TEdit.Create(Self);
            LEdit.Parent := LGroup;
            LEdit.SetBounds(S(330), LRowTop, S(60), S(23));
            LEdit.NumbersOnly := LDef.MinValue >= 0;
            LUpDown := TUpDown.Create(Self);
            LUpDown.Parent := LGroup;
            LUpDown.Min := LDef.MinValue;
            LUpDown.Max := LDef.MaxValue;
            LUpDown.Associate := LEdit;
            FFormatControls[LIdx] := LUpDown;
          end
          else
          begin
            LCombo := TComboBox.Create(Self);
            LCombo.Parent := LGroup;
            LCombo.Style := csDropDownList;
            LCombo.SetBounds(S(330), LRowTop, S(98), S(23));
            for LChoice in FormatChoices(LDef) do
              LCombo.Items.Add(LChoice);
            FFormatControls[LIdx] := LCombo;
          end;
          Inc(LRowTop, S(30));
        end;
    end;
  end;
  if LGroup <> nil then
    LGroup.Height := LRowTop + S(8);
end;

procedure TPasTreeSettingsForm.ShowFormatValues(const AValues: TFormatValues);
var
  LIdx, LValue: Integer;
begin
  for LIdx := 0 to High(FFormatControls) do
  begin
    if LIdx < Length(AValues) then
      LValue := AValues[LIdx]
    else
      LValue := cFormatOptions[LIdx].Default;
    if FFormatControls[LIdx] is TCheckBox then
      TCheckBox(FFormatControls[LIdx]).Checked := LValue <> 0
    else if FFormatControls[LIdx] is TUpDown then
      TUpDown(FFormatControls[LIdx]).Position := LValue
    else if FFormatControls[LIdx] is TComboBox then
    begin
      TComboBox(FFormatControls[LIdx]).ItemIndex := LValue;
      if TComboBox(FFormatControls[LIdx]).ItemIndex < 0 then
        TComboBox(FFormatControls[LIdx]).ItemIndex :=
          cFormatOptions[LIdx].Default;
    end;
  end;
end;

function TPasTreeSettingsForm.FormatValues: TFormatValues;
var
  LIdx: Integer;
begin
  Result := DefaultFormatValues;
  for LIdx := 0 to High(FFormatControls) do
    if FFormatControls[LIdx] is TCheckBox then
      Result[LIdx] := Ord(TCheckBox(FFormatControls[LIdx]).Checked)
    else if FFormatControls[LIdx] is TUpDown then
      Result[LIdx] := TUpDown(FFormatControls[LIdx]).Position
    else if (FFormatControls[LIdx] is TComboBox) and
       (TComboBox(FFormatControls[LIdx]).ItemIndex >= 0) then
      Result[LIdx] := TComboBox(FFormatControls[LIdx]).ItemIndex;
end;

procedure TPasTreeSettingsForm.FormatDefaultsClick(Sender: TObject);
begin
  ShowFormatValues(DefaultFormatValues);
end;

var
  // The dialog waiting for pastree/inferFormatOptions, nil when none: the
  // answer can come after the dialog closed (the server samples for up to
  // ten seconds), and a form freed by then must not be touched.
  GDeriveForm: TPasTreeSettingsForm = nil;

destructor TPasTreeSettingsForm.Destroy;
begin
  if GDeriveForm = Self then
    GDeriveForm := nil;
  inherited;
end;

{ Derive from project: the server reads the active project's own units and
  answers the options they are written in (pastree/inferFormatOptions,
  PasTree's PasInferFormatOptions); they replace the page's values, and a
  report says what each was decided from. Saved only by OK, like any other
  change on the page. }
procedure TPasTreeSettingsForm.FormatDeriveClick(Sender: TObject);
var
  LForm: TPasTreeSettingsForm;
begin
  LForm := Self;
  GDeriveForm := Self;
  FFormatDerive.Enabled := False;
  FFormatStatus.Caption := 'Reading the project''s units...';
  if not LspInferFormatOptions(FormatValues,
    procedure(const AResult: TFormatInference)
    begin
      if GDeriveForm = LForm then
      begin
        GDeriveForm := nil;
        LForm.FormatDerived(AResult);
      end;
    end) then
  begin
    GDeriveForm := nil;
    FFormatDerive.Enabled := True;
    FFormatStatus.Caption := 'No project - open one first.';
  end;
end;

procedure TPasTreeSettingsForm.FormatDerived(const AResult: TFormatInference);
begin
  FFormatDerive.Enabled := True;
  if not AResult.Ok then
  begin
    FFormatStatus.Caption := 'Failed: ' + AResult.Error;
    Exit;
  end;
  ShowFormatValues(AResult.Values);
  FFormatStatus.Caption := Format('%d option(s) changed', [AResult.Changed]);
  MessageDlg('The project''s style' + sLineBreak + sLineBreak +
    AResult.Report + sLineBreak +
    'The page now shows these values; OK saves them, Cancel keeps the old.',
    mtInformation, [mbOK], 0);
end;

{ The style means nothing while Ctrl+D is the IDE's formatter - greyed for
  chkLoggingClick's reason, its values kept for the same one. }
procedure TPasTreeSettingsForm.FormatSwitchClick(Sender: TObject);
var
  LControl: TControl;
begin
  for LControl in FFormatControls do
    if LControl <> nil then
    begin
      LControl.Enabled := FFormatSwitch.Checked;
      if (LControl is TUpDown) and (TUpDown(LControl).Associate <> nil) then
        TUpDown(LControl).Associate.Enabled := FFormatSwitch.Checked;
    end;
end;

function ExecuteSettingsDialog: Boolean;
var
  LForm: TPasTreeSettingsForm;
  LTheming: IOTAIDEThemingServices;
  LSettings: TPasTreeSettings;
  LThemed: Boolean;
  LPasTreeVersion: string;
begin
  Result := False;

  LThemed := Supports(BorlandIDEServices, IOTAIDEThemingServices, LTheming)
    and LTheming.IDEThemingEnabled;
  // BEFORE the form is constructed: RegisterFormClass installs the style hook
  // on the CLASS, and a form created before its class was registered does not
  // pick one up retroactively. Idempotent, so calling it per invocation is
  // fine and saves a "have we registered yet" flag.
  if LThemed then
    LTheming.RegisterFormClass(TPasTreeSettingsForm);

  // Owned by the IDE's own main form rather than by Application: this is a
  // designtime package, and a top-level VCL form owned by nothing is exactly
  // the thing left dangling at unload.
  LForm := TPasTreeSettingsForm.Create(Application.MainForm);
  try
    LForm.BuildFormatTab;
    if LThemed then
      LTheming.ApplyTheme(LForm);

    // LOADED FROM THE RESOURCE RATHER THAN STORED IN THE .dfm, which is what
    // dropping a TImage in the Form Designer would have done: the same bitmap
    // is already linked for the splash screen, and a second copy inside the
    // .dfm is a copy that can be updated on its own and then disagree. This
    // way there is one image in the package and no way to change only half of
    // it. Transparent uses the bitmap's bottom-left pixel, the same convention
    // the splash screen reads - see PasTreeIdePlugin.Logo.rc.
    try
      LForm.imgLogo.Picture.Bitmap.LoadFromResourceName(HInstance, 'PASTREE_LOGO');
      LForm.imgLogo.Transparent := True;
    except
      // Decoration. A dialog that refuses to open because its logo is missing
      // would be a worse bug than the missing logo.
      LForm.imgLogo.Visible := False;
    end;

    LForm.lblVersion.Caption := 'Version ' + PasTreeLspVersion;
    // ThisBinaryPath inside a package is the BPL, which is the binary this
    // dialog can honestly report on - the server's own stamp belongs to the
    // server and is in its log.
    LForm.lblBuilt.Caption := 'Built ' + BinaryBuiltOn(ThisBinaryPath);
    // PasTree is linked into the server, not into this package, so the
    // server says which one - a running one, else the exe on disk.
    LPasTreeVersion := LspPasTreeVersion;
    if LPasTreeVersion <> '' then
      LForm.lbPasTreeVersion.Caption := 'PasTree ' + LPasTreeVersion
    else
      LForm.lbPasTreeVersion.Caption := 'PasTree - server not found';

    LSettings := LoadSettings;
    LForm.chkCtrlClick.Checked := LSettings.CtrlClickNavigation;
    LForm.chkDeclImplToggle.Checked := LSettings.OverrideDeclImplToggle;
    LForm.chkFindAll.Checked := LSettings.EnableFindAll;
    LForm.chkFindRefsImplHeaders.Checked := LSettings.FindRefsImplHeaders;
    LForm.chkRename.Checked := LSettings.EnableRename;
    LForm.chkBlockCompletion.Checked := LSettings.EnableBlockCompletion;
    LForm.chkTooltipSymbolInsight.Checked := LSettings.EnableTooltipSymbolInsight;
    LForm.chkClassComplete.Checked := LSettings.EnableClassComplete;
    LForm.cbxClassCompleteOrder.ItemIndex :=
      Ord(LSettings.ClassCompleteDeclOrder);
    LForm.chkGoTo.Checked := LSettings.EnableGoTo;
    LForm.chkUnitDialogs.Checked := LSettings.EnableUnitDialogs;
    LForm.chkLogging.Checked := LSettings.EnableLogging;
    LForm.chkAdvancedLogging.Checked := LSettings.AdvancedLogging;
    LForm.chkClearLogOnOpen.Checked := LSettings.ClearLogOnOpen;
    LForm.chkLogAllIdeCrashes.Checked := LSettings.LogAllIdeCrashes;
    LForm.chkHighlightTypes.Checked := LSettings.HighlightTypes;
    LForm.cbxTypeColor.Selected := LSettings.TypeColor;
    LForm.chkTypeBold.Checked := fsBold in LSettings.TypeFontStyle;
    LForm.chkTypeItalic.Checked := fsItalic in LSettings.TypeFontStyle;
    LForm.chkTypeUnderline.Checked := fsUnderline in LSettings.TypeFontStyle;
    LForm.chkHighlightInactive.Checked := LSettings.HighlightInactive;
    LForm.cbxErrorSquiggles.ItemIndex := Ord(LSettings.PasTreeErrorSquiggles);
    LForm.FErrorSquigglesOwn := LSettings.PasTreeErrorSquiggles;
    LForm.chkNativeErrorInsight.Checked := LSettings.NativeErrorInsight;
    LForm.chkErrorMarks.Checked := LSettings.ErrorMarks;
    LForm.chkUndeclaredBehindMissing.Checked :=
      LSettings.UndeclaredBehindMissing;
    LForm.cbxInsightManager.ItemIndex := Ord(LSettings.PasTreeInsightManager);
    LForm.chkCompletionBoldNames.Checked := LSettings.CompletionBoldNames;
    LForm.chkNoExplicitProps.Checked := LSettings.DfmNoExplicitProps;
    LForm.chkNoDefaultStyleElements.Checked := LSettings.DfmNoDefaultStyleElems;
    LForm.chkCompilerHints.Checked := LSettings.CompilerHints;
    LForm.chkCompilerWarnings.Checked := LSettings.CompilerWarnings;
    LForm.FillThreads(LSettings.AnalysisThreads);
    LForm.cbxParseMode.ItemIndex := Ord(not LSettings.LightLibraries);
    LForm.FFormatSwitch.Checked := LSettings.EnableFormat;
    LForm.ShowFormatValues(LSettings.FormatValues);
    LForm.FormatSwitchClick(nil);
    // Assigning Checked only fires OnClick when the value CHANGES, so the
    // dependent state is set here rather than relied upon above.
    LForm.chkLoggingClick(nil);
    LForm.cbxInsightManagerChange(nil);
    LForm.chkClassCompleteClick(nil);
    LForm.chkFindAllClick(nil);
    LForm.chkHighlightTypesClick(nil);
    // Last, with every caption in place; again if the dialog lands on a
    // monitor of another DPI.
    LForm.ReflowHints;
    LForm.OnAfterMonitorDpiChanged := LForm.DpiChanged;

    if LForm.ShowModal <> mrOk then
      Exit;

    LSettings.CtrlClickNavigation := LForm.chkCtrlClick.Checked;
    LSettings.OverrideDeclImplToggle := LForm.chkDeclImplToggle.Checked;
    LSettings.EnableFindAll := LForm.chkFindAll.Checked;
    LSettings.FindRefsImplHeaders := LForm.chkFindRefsImplHeaders.Checked;
    LSettings.EnableRename := LForm.chkRename.Checked;
    LSettings.EnableBlockCompletion := LForm.chkBlockCompletion.Checked;
    LSettings.EnableTooltipSymbolInsight := LForm.chkTooltipSymbolInsight.Checked;
    LSettings.EnableClassComplete := LForm.chkClassComplete.Checked;
    LSettings.ClassCompleteDeclOrder :=
      LForm.cbxClassCompleteOrder.ItemIndex = 1;
    LSettings.EnableGoTo := LForm.chkGoTo.Checked;
    LSettings.EnableUnitDialogs := LForm.chkUnitDialogs.Checked;
    LSettings.EnableLogging := LForm.chkLogging.Checked;
    LSettings.AdvancedLogging := LForm.chkAdvancedLogging.Checked;
    LSettings.ClearLogOnOpen := LForm.chkClearLogOnOpen.Checked;
    LSettings.LogAllIdeCrashes := LForm.chkLogAllIdeCrashes.Checked;
    LSettings.HighlightTypes := LForm.chkHighlightTypes.Checked;
    LSettings.TypeColor := LForm.cbxTypeColor.Selected;
    LSettings.TypeFontStyle := LForm.TypeStyles;
    LSettings.HighlightInactive := LForm.chkHighlightInactive.Checked;
    // Forced, the combo shows PasTree; what is stored is the user's own.
    if LForm.cbxErrorSquiggles.Enabled then
      LSettings.PasTreeErrorSquiggles := LForm.cbxErrorSquiggles.ItemIndex = 1
    else
      LSettings.PasTreeErrorSquiggles := LForm.FErrorSquigglesOwn;
    LSettings.PasTreeInsightManager := LForm.cbxInsightManager.ItemIndex = 1;
    LSettings.NativeErrorInsight := LForm.chkNativeErrorInsight.Checked;
    LSettings.ErrorMarks := LForm.chkErrorMarks.Checked;
    LSettings.UndeclaredBehindMissing :=
      LForm.chkUndeclaredBehindMissing.Checked;
    LSettings.CompletionBoldNames := LForm.chkCompletionBoldNames.Checked;
    LSettings.DfmNoExplicitProps := LForm.chkNoExplicitProps.Checked;
    LSettings.DfmNoDefaultStyleElems := LForm.chkNoDefaultStyleElements.Checked;
    LSettings.CompilerHints := LForm.chkCompilerHints.Checked;
    LSettings.CompilerWarnings := LForm.chkCompilerWarnings.Checked;
    LSettings.AnalysisThreads := LForm.SelectedThreads;
    LSettings.LightLibraries := LForm.cbxParseMode.ItemIndex <> 1;
    LSettings.EnableFormat := LForm.FFormatSwitch.Checked;
    LSettings.FormatValues := LForm.FormatValues;
    SaveSettings(LSettings);
    Result := True;
  finally
    // Before the form goes: a benchmark still running must not call back
    // into a freed form, and its thread count stops overriding the setting.
    LspEndBenchmark;
    LForm.Free;
  end;
end;

end.
