program LspAuditSmoke;

{
  Runs the audit scenarios of tests\audit: for every *.audit.json one server,
  started on the scenario's own small project, the requests the file lists at
  the marked positions of its sources, and the answers held against what the
  file says they must and must not contain. The format is tests\audit\README.md.

  WHY A HARNESS OF ITS OWN and not more sections of LspClientSmoke: a scenario
  is data. A new situation is a marker in a fixture and six lines of JSON, not
  forty lines of Pascal - which is what makes covering a few hundred of them
  practical - and the same file runs through local\audit\run.js while it is
  being written, where the answer can be looked at.

  WHAT IT IS FOR: an expectation here is written from what the compiler does
  with the fixture, not from what the server answered. A case the server gets
  wrong stays in the file with the truthful expectation and an "xfail" key
  saying what it answers instead: it is counted as a KNOWN LIE and does not
  fail the run - and it FAILS the run once it starts passing, so the key is
  removed and the truth is pinned from then on.

  Usage: LspAuditSmoke.exe [path\to\pastree-server.exe] [-v] [name-part ...]
    -v          print every case's view, as run.js -v does
    name-part   only the scenario files whose path contains one of these
}

{$APPTYPE CONSOLE}

uses
  Winapi.Windows,
  System.SysUtils,
  System.StrUtils,
  System.Classes,
  System.IOUtils,
  System.JSON,
  System.RegularExpressions,
  System.Generics.Collections,
  System.Generics.Defaults,
  PasTreeIdePlugin.LspClient;

const
  cDefaultExeRel = '..\..\..\..\out\pastree-server.exe';
  cAnswerTimeoutMs = 60000;
  // How long the server must have said nothing before the diagnostics held
  // are taken as the ones it means - run.js waits the same.
  cQuietMs = 1500;
  // The RAD Studio whose RTL the "rtl": true scenarios were written against;
  // "studio" in a scenario names another. Under any other compiler's sources
  // a member list or a size may honestly differ, so the scenario is skipped
  // rather than left to fail for a reason that is not a defect.
  cDefaultStudio = '37.0';
  // The server's semantic tokens legend (SEMANTIC_TOKENS_LEGEND in
  // PasLsp.Server). TLspClient does not keep the initialize result, so the
  // `tokens` view names the types from this copy.
  cTokenTypes: array[0..13] of string = ('namespace', 'type', 'class', 'enum',
    'interface', 'struct', 'typeParameter', 'parameter', 'variable',
    'property', 'enumMember', 'function', 'method', 'comment');
  cTokenModifiers: array[0..2] of string = ('declaration', 'readonly',
    'defaultLibrary');

var
  GClient: TLspClient;
  GExe: string;
  GVerbose: Boolean;
  GPassed, GKnown, GFailed, GSkipped: Integer;
  // The last publishDiagnostics per lower-cased path, as JSON text.
  GDiagnostics: TDictionary<string, string>;
  GLastActivity: UInt64;
  // Something was sent since the diagnostics were last waited for.
  GDirty: Boolean;
  GVersion: Integer;

function PumpUntil(const ACondition: TFunc<Boolean>;
  ATimeoutMs: Cardinal): Boolean;
var
  LDeadline: UInt64;
begin
  LDeadline := GetTickCount64 + ATimeoutMs;
  repeat
    CheckSynchronize(20);
    if ACondition then
      Exit(True);
  until GetTickCount64 >= LDeadline;
  Result := False;
end;

{ A fixture is UTF-8, with or without a BOM - TFile.ReadAllText would take a
  BOM-less one for ANSI. The BOM is never content. }
function ReadText(const AFile: string): string;
var
  LBytes: TBytes;
  LFrom: Integer;
begin
  LBytes := TFile.ReadAllBytes(AFile);
  LFrom := 0;
  if (Length(LBytes) >= 3) and (LBytes[0] = $EF) and (LBytes[1] = $BB) and
     (LBytes[2] = $BF) then
    LFrom := 3;
  Result := TEncoding.UTF8.GetString(LBytes, LFrom, Length(LBytes) - LFrom);
end;

function Compact(AValue: TJSONValue): string;
begin
  if not Assigned(AValue) then
    Exit('null');
  // Non-ASCII left as it is, the way JSON.stringify writes it in run.js.
  Result := AValue.ToJSON([TJSONAncestor.TJSONOutputOption.EncodeBelow32])
    .Replace('\/', '/');
end;

function IsNull(AValue: TJSONValue): Boolean;
begin
  Result := not Assigned(AValue) or (AValue is TJSONNull);
end;

procedure PosOfOffset(const AText: string; AOffset: Integer;
  out ALine, AChar: Integer);
var
  I, LLast: Integer;
begin
  ALine := 0;
  LLast := 0;
  for I := 1 to AOffset do
    if AText[I] = #10 then
    begin
      Inc(ALine);
      LLast := I;
    end;
  AChar := AOffset - LLast;
end;

{ 0-based offset of the marker's first character. }
function MarkerOffset(const AText, AName, AFile: string): Integer;
begin
  Result := Pos('{@' + AName + '}', AText) - 1;
  if Result < 0 then
    raise Exception.CreateFmt('marker {@%s} not in %s', [AName, AFile]);
end;

function PositionJson(ALine, AChar: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('line', TJSONNumber.Create(ALine));
  Result.AddPair('character', TJSONNumber.Create(AChar));
end;

function Ask(const AMethod: string; AParams: TJSONObject;
  out AAnswer: TJSONValue; out AError: string): Boolean;
var
  LDone, LOk: Boolean;
  LValue: TJSONValue;
  LError: string;
begin
  LDone := False;
  LOk := False;
  LValue := nil;
  LError := '';
  GClient.Request(AMethod, AParams,
    procedure(ASuccess: Boolean; AResult: TJSONValue; const AFailure: string)
    begin
      LDone := True;
      LOk := ASuccess;
      LError := AFailure;
      // The client frees the answer when this returns.
      if Assigned(AResult) then
        LValue := AResult.Clone as TJSONValue;
      GLastActivity := GetTickCount64;
    end);
  if not PumpUntil(function: Boolean begin Result := LDone end,
       cAnswerTimeoutMs) then
    raise Exception.Create('no answer to ' + AMethod + ' within the timeout');
  AAnswer := LValue;
  AError := LError;
  Result := LOk;
end;

procedure SendOpen(const AFile, AText: string);
var
  LParams, LDoc: TJSONObject;
begin
  LDoc := TJSONObject.Create;
  LDoc.AddPair('uri', PathToLspUri(AFile));
  LDoc.AddPair('languageId', 'pascal');
  LDoc.AddPair('version', TJSONNumber.Create(1));
  LDoc.AddPair('text', AText);
  LParams := TJSONObject.Create;
  LParams.AddPair('textDocument', LDoc);
  GClient.Notify('textDocument/didOpen', LParams);
  GDirty := True;
end;

procedure SendChange(const AFile, AText: string);
var
  LParams, LDoc, LChange: TJSONObject;
  LChanges: TJSONArray;
begin
  Inc(GVersion);
  LDoc := TJSONObject.Create;
  LDoc.AddPair('uri', PathToLspUri(AFile));
  LDoc.AddPair('version', TJSONNumber.Create(GVersion));
  LChange := TJSONObject.Create;
  LChange.AddPair('text', AText);
  LChanges := TJSONArray.Create;
  LChanges.Add(LChange);
  LParams := TJSONObject.Create;
  LParams.AddPair('textDocument', LDoc);
  LParams.AddPair('contentChanges', LChanges);
  GClient.Notify('textDocument/didChange', LParams);
  GDirty := True;
end;

{ The diagnostics the server means for the text it has now: a request goes
  round only after the analysis the last change asked for, and then the server
  has to fall silent. Nothing sent since the last wait = nothing to wait for. }
procedure Settle;
var
  LParams: TJSONObject;
  LAnswer: TJSONValue;
  LError: string;
begin
  if not GDirty then
    Exit;
  GDirty := False;
  LParams := TJSONObject.Create;
  LParams.AddPair('query', 'ZzzNoSuchNameZzz');
  Ask('workspace/symbol', LParams, LAnswer, LError);
  LAnswer.Free;
  PumpUntil(function: Boolean
    begin
      Result := GetTickCount64 - GLastActivity >= cQuietMs;
    end, cAnswerTimeoutMs);
end;

{ ---- views: an answer put into text, exactly as local\audit\run.js does ---- }

function RangeOf(AItem: TJSONValue; const AName: string): TJSONObject;
begin
  Result := AItem.GetValue<TJSONObject>(AName, nil);
end;

function ViewHover(AAnswer: TJSONValue): string;
var
  LContents, LValue: TJSONValue;
  LHover: TJSONObject;
  LPair: TJSONPair;
  LLines: TStringBuilder;
begin
  if IsNull(AAnswer) then
    Exit('(null)');
  LLines := TStringBuilder.Create;
  try
    LContents := AAnswer.FindValue('contents');
    if LContents is TJSONObject then
      LLines.Append(LContents.GetValue<string>('value', ''))
    else if LContents is TJSONString then
      LLines.Append(LContents.Value);
    LHover := AAnswer.GetValue<TJSONObject>('pastreeHover', nil);
    if Assigned(LHover) then
      for LPair in LHover do
      begin
        LValue := LPair.JsonValue;
        LLines.Append(#10).Append(LPair.JsonString.Value).Append('=');
        if (LValue is TJSONObject) or (LValue is TJSONArray) then
          LLines.Append(Compact(LValue))
        else if LValue is TJSONNumber then
          LLines.Append(LValue.ToString)
        else if LValue is TJSONString then
          LLines.Append(LValue.Value)
        else
          LLines.Append(LValue.ToString);   // true / false / null
      end;
    Result := LLines.ToString;
  finally
    LLines.Free;
  end;
end;

function ItemsOf(AAnswer: TJSONValue): TJSONArray;
begin
  if AAnswer is TJSONArray then
    Result := TJSONArray(AAnswer)
  else if AAnswer is TJSONObject then
    Result := AAnswer.GetValue<TJSONArray>('items', nil)
  else
    Result := nil;
end;

function ViewCompletion(AAnswer: TJSONValue): string;
var
  LItems: TJSONArray;
  LLines: TStringList;
  I: Integer;
begin
  LItems := ItemsOf(AAnswer);
  if not Assigned(LItems) then
    Exit('');
  LLines := TStringList.Create;
  try
    for I := 0 to LItems.Count - 1 do
      LLines.Add(Format('#%d %s | %s | %s', [I,
        LItems[I].GetValue<string>('label', ''),
        LItems[I].GetValue<string>('kind', ''),
        LItems[I].GetValue<string>('detail', '')]));
    Result := string.Join(#10, LLines.ToStringArray);
  finally
    LLines.Free;
  end;
end;

function ViewLocations(AAnswer: TJSONValue): string;
var
  LLines: TStringList;

  procedure Add(AItem: TJSONValue);
  var
    LUri: string;
    LRange: TJSONObject;
  begin
    LUri := AItem.GetValue<string>('uri', '');
    if LUri = '' then
      LUri := AItem.GetValue<string>('targetUri', '');
    LRange := RangeOf(AItem, 'range');
    if not Assigned(LRange) then
      LRange := RangeOf(AItem, 'targetSelectionRange');
    LLines.Add(Format('%s:%d:%d-%d:%d', [ExtractFileName(LspUriToPath(LUri)),
      LRange.GetValue<Integer>('start.line') + 1,
      LRange.GetValue<Integer>('start.character') + 1,
      LRange.GetValue<Integer>('end.line') + 1,
      LRange.GetValue<Integer>('end.character') + 1]));
  end;

var
  LItem: TJSONValue;
begin
  if IsNull(AAnswer) then
    Exit('(null)');
  LLines := TStringList.Create;
  try
    if AAnswer is TJSONArray then
      for LItem in TJSONArray(AAnswer) do
        Add(LItem)
    else
      Add(AAnswer);
    Result := string.Join(#10, LLines.ToStringArray);
  finally
    LLines.Free;
  end;
end;

type
  TPlacedEdit = record
    First, Last, Index: Integer;   // 0-based offsets, [First, Last)
    Text: string;
  end;

{ LSP text edits, in any order, every position against the text as it is. Two
  edits at one offset come out in the order they are listed. }
function ApplyEdits(const AText: string; AEdits: TJSONArray): string;
var
  LStarts: TList<Integer>;
  LPlaced: TArray<TPlacedEdit>;
  I: Integer;

  function OffsetOf(APos: TJSONObject): Integer;
  var
    LLine: Integer;
  begin
    LLine := APos.GetValue<Integer>('line');
    if LLine < LStarts.Count then
      Result := LStarts[LLine]
    else
      Result := Length(AText);
    Result := Result + APos.GetValue<Integer>('character');
  end;

begin
  LStarts := TList<Integer>.Create;
  try
    LStarts.Add(0);
    for I := 1 to Length(AText) do
      if AText[I] = #10 then
        LStarts.Add(I);
    SetLength(LPlaced, AEdits.Count);
    for I := 0 to AEdits.Count - 1 do
    begin
      LPlaced[I].First := OffsetOf(AEdits[I].GetValue<TJSONObject>('range.start'));
      LPlaced[I].Last := OffsetOf(AEdits[I].GetValue<TJSONObject>('range.end'));
      LPlaced[I].Text := AEdits[I].GetValue<string>('newText', '');
      LPlaced[I].Index := I;
    end;
  finally
    LStarts.Free;
  end;
  TArray.Sort<TPlacedEdit>(LPlaced, TComparer<TPlacedEdit>.Construct(
    function(const A, B: TPlacedEdit): Integer
    begin
      Result := B.First - A.First;
      if Result = 0 then
        Result := B.Index - A.Index;
    end));
  Result := AText;
  for I := 0 to High(LPlaced) do
    Result := Copy(Result, 1, LPlaced[I].First) + LPlaced[I].Text +
      Copy(Result, LPlaced[I].Last + 1, MaxInt);
end;

function ViewEdits(AAnswer: TJSONValue; const AText: string): string;
var
  LEdits: TJSONArray;
  LCaret: TJSONObject;
  LProvider: string;
begin
  if IsNull(AAnswer) then
    Exit('(null)');
  if AAnswer is TJSONArray then
    LEdits := TJSONArray(AAnswer)
  else
    LEdits := AAnswer.GetValue<TJSONArray>('edits', nil);
  if not Assigned(LEdits) then
    Exit('(no edits) ' + Compact(AAnswer));
  Result := ApplyEdits(AText, LEdits);
  if AAnswer is TJSONObject then
  begin
    LProvider := AAnswer.GetValue<string>('provider', '');
    if LProvider <> '' then
      Result := Result + #10'<<provider: ' + LProvider + '>>';
    LCaret := AAnswer.GetValue<TJSONObject>('caret', nil);
    if Assigned(LCaret) then
      Result := Result + Format(#10'<<caret: %d:%d>>', [
        LCaret.GetValue<Integer>('line') + 1,
        LCaret.GetValue<Integer>('character') + 1]);
  end;
end;

function ViewTokens(AAnswer: TJSONValue; const AText: string): string;
var
  LData: TJSONArray;
  LSource: TArray<string>;
  LLines: TStringList;
  I, K, LLine, LCol, LDelta, LLen, LBits: Integer;
  LMods, LRow, LType: string;
begin
  LData := nil;
  if AAnswer is TJSONObject then
    LData := AAnswer.GetValue<TJSONArray>('data', nil);
  if not Assigned(LData) then
    Exit('(null)');
  LSource := AText.Split([#10]);
  LLines := TStringList.Create;
  try
    LLine := 0;
    LCol := 0;
    I := 0;
    while I + 4 < LData.Count do
    begin
      LDelta := LData[I].GetValue<Integer>;
      Inc(LLine, LDelta);
      if LDelta <> 0 then
        LCol := LData[I + 1].GetValue<Integer>
      else
        Inc(LCol, LData[I + 1].GetValue<Integer>);
      LLen := LData[I + 2].GetValue<Integer>;
      K := LData[I + 3].GetValue<Integer>;
      if (K >= 0) and (K <= High(cTokenTypes)) then
        LType := cTokenTypes[K]
      else
        LType := 'undefined';
      LBits := LData[I + 4].GetValue<Integer>;
      LMods := '';
      for K := 0 to High(cTokenModifiers) do
        if LBits and (1 shl K) <> 0 then
          LMods := LMods + IfThen(LMods <> '', ',') + cTokenModifiers[K];
      LRow := '';
      if LLine < Length(LSource) then
        LRow := Copy(LSource[LLine], LCol + 1, LLen);
      LLines.Add(Format('%d:%d %s %s', [LLine + 1, LCol + 1, LRow, LType]) +
        IfThen(LMods <> '', ' [' + LMods + ']'));
      Inc(I, 5);
    end;
    Result := string.Join(#10, LLines.ToStringArray);
  finally
    LLines.Free;
  end;
end;

function ViewSymbols(AAnswer: TJSONValue): string;
var
  LLines: TStringList;

  procedure Walk(AItems: TJSONArray; ADepth: Integer);
  var
    LItem: TJSONValue;
    LSel, LRange: TJSONObject;
    LRow, LAt: string;
  begin
    if not Assigned(AItems) then
      Exit;
    for LItem in AItems do
    begin
      LSel := RangeOf(LItem, 'selectionRange');
      if not Assigned(LSel) then
        LSel := LItem.GetValue<TJSONObject>('location.range', nil);
      if Assigned(LSel) then
        LAt := IntToStr(LSel.GetValue<Integer>('start.line') + 1)
      else
        LAt := '?';
      LRow := StringOfChar(' ', ADepth * 2) + Format('%s | %s | %s | %s', [
        LItem.GetValue<string>('name', ''), LItem.GetValue<string>('kind', ''),
        LItem.GetValue<string>('detail', ''), LAt]);
      LRange := RangeOf(LItem, 'range');
      if Assigned(LRange) then
        LRow := LRow + Format(' | %d-%d', [
          LRange.GetValue<Integer>('start.line') + 1,
          LRange.GetValue<Integer>('end.line') + 1]);
      LLines.Add(LRow);
      Walk(LItem.GetValue<TJSONArray>('children', nil), ADepth + 1);
    end;
  end;

begin
  LLines := TStringList.Create;
  try
    Walk(ItemsOf(AAnswer), 0);
    Result := string.Join(#10, LLines.ToStringArray);
  finally
    LLines.Free;
  end;
end;

function ViewDiagnostics(const AFile: string): string;
var
  LJson: string;
  LParams, LItem: TJSONValue;
  LTags: TJSONArray;
  LLines: TStringList;
  LRow, LTagText: string;
  K: Integer;
begin
  Settle;
  if not GDiagnostics.TryGetValue(LowerCase(AFile), LJson) then
    Exit('');
  LParams := TJSONObject.ParseJSONValue(LJson);
  LLines := TStringList.Create;
  try
    for LItem in LParams.GetValue<TJSONArray>('diagnostics') do
    begin
      LRow := Format('%d:%d-%d:%d S%s %s', [
        LItem.GetValue<Integer>('range.start.line') + 1,
        LItem.GetValue<Integer>('range.start.character') + 1,
        LItem.GetValue<Integer>('range.end.line') + 1,
        LItem.GetValue<Integer>('range.end.character') + 1,
        LItem.GetValue<string>('severity', 'undefined'),
        LItem.GetValue<string>('message', '')]);
      LTags := LItem.GetValue<TJSONArray>('tags', nil);
      if Assigned(LTags) then
      begin
        LTagText := '';
        for K := 0 to LTags.Count - 1 do
          LTagText := LTagText + IfThen(K > 0, ',') + LTags[K].Value;
        LRow := LRow + ' tags=' + LTagText;
      end;
      LLines.Add(LRow);
    end;
    Result := string.Join(#10, LLines.ToStringArray);
  finally
    LLines.Free;
    LParams.Free;
  end;
end;

{ ---- one scenario ---- }

type
  TScenario = class
  private
    FDir: string;
    FTexts: TDictionary<string, string>;   // what the server holds, by path
    function Abs(const AName: string): string;
    function TextOf(const AFile: string): string;
    procedure EnsureOpen(const AFile: string);
    function Subst(const AText, ACaseFile, ACaseText: string): string;
    function DeepSubst(AValue: TJSONValue; const ACaseFile,
      ACaseText: string): TJSONValue;
    function RunCase(ACase: TJSONObject; out AView: string): string;
  public
    constructor Create(const ADir: string);
    destructor Destroy; override;
    procedure Run(AScenario: TJSONObject; const AName: string);
  end;

constructor TScenario.Create(const ADir: string);
begin
  inherited Create;
  FDir := ADir;
  FTexts := TDictionary<string, string>.Create;
end;

destructor TScenario.Destroy;
begin
  FTexts.Free;
  inherited;
end;

function TScenario.Abs(const AName: string): string;
begin
  Result := TPath.GetFullPath(TPath.Combine(FDir, AName));
end;

function TScenario.TextOf(const AFile: string): string;
begin
  if not FTexts.TryGetValue(LowerCase(AFile), Result) then
    Result := ReadText(AFile);
end;

procedure TScenario.EnsureOpen(const AFile: string);
var
  LText: string;
begin
  if FTexts.ContainsKey(LowerCase(AFile)) then
    Exit;
  LText := ReadText(AFile);
  FTexts.Add(LowerCase(AFile), LText);
  SendOpen(AFile, LText);
end;

// The line, line0, col and col0 keys - of the position right after a marker
// of the case's file, or of File.pas#marker - and the uri key, each written
// as a dollar sign and the key with its argument in braces (README.md).
function TScenario.Subst(const AText, ACaseFile, ACaseText: string): string;
var
  LMatch: TMatch;
  LKind, LArg, LFile, LName, LSource, LValue: string;
  LHash, LLine, LChar, LFrom: Integer;
begin
  Result := '';
  LFrom := 1;
  for LMatch in TRegEx.Matches(AText,
    '\$\{(line|line0|col|col0|uri):([^}]+)\}') do
  begin
    LKind := LMatch.Groups[1].Value;
    LArg := LMatch.Groups[2].Value;
    if LKind = 'uri' then
      LValue := PathToLspUri(Abs(LArg))
    else
    begin
      LHash := Pos('#', LArg);
      if LHash > 0 then
      begin
        LFile := Abs(Copy(LArg, 1, LHash - 1));
        LName := Copy(LArg, LHash + 1, MaxInt);
      end
      else
      begin
        LFile := ACaseFile;
        LName := LArg;
      end;
      if SameText(LFile, ACaseFile) then
        LSource := ACaseText
      else
        LSource := TextOf(LFile);
      PosOfOffset(LSource, MarkerOffset(LSource, LName, LFile) +
        Length(LName) + 3, LLine, LChar);
      if LKind = 'line' then
        LValue := IntToStr(LLine + 1)
      else if LKind = 'line0' then
        LValue := IntToStr(LLine)
      else if LKind = 'col' then
        LValue := IntToStr(LChar + 1)
      else
        LValue := IntToStr(LChar);
    end;
    Result := Result + Copy(AText, LFrom, LMatch.Index - LFrom) + LValue;
    LFrom := LMatch.Index + LMatch.Length;
  end;
  Result := Result + Copy(AText, LFrom, MaxInt);
end;

function TScenario.DeepSubst(AValue: TJSONValue; const ACaseFile,
  ACaseText: string): TJSONValue;
var
  LMatch: TMatch;
  LPair: TJSONPair;
  LItem: TJSONValue;
  LLine, LChar: Integer;
  LName: string;
begin
  if AValue is TJSONNumber then      // a TJSONString by descent - first
    Result := AValue.Clone as TJSONValue
  else if AValue is TJSONString then
  begin
    LMatch := TRegEx.Match(AValue.Value, '^\$\{pos:([^}]+)\}$');
    if LMatch.Success then
    begin
      LName := LMatch.Groups[1].Value;
      PosOfOffset(ACaseText, MarkerOffset(ACaseText, LName, ACaseFile) +
        Length(LName) + 3, LLine, LChar);
      Result := PositionJson(LLine, LChar);
    end
    else
      Result := TJSONString.Create(Subst(AValue.Value, ACaseFile, ACaseText));
  end
  else if AValue is TJSONObject then
  begin
    Result := TJSONObject.Create;
    for LPair in TJSONObject(AValue) do
      TJSONObject(Result).AddPair(LPair.JsonString.Value,
        DeepSubst(LPair.JsonValue, ACaseFile, ACaseText));
  end
  else if AValue is TJSONArray then
  begin
    Result := TJSONArray.Create;
    for LItem in TJSONArray(AValue) do
      TJSONArray(Result).AddElement(DeepSubst(LItem, ACaseFile, ACaseText));
  end
  else
    Result := AValue.Clone as TJSONValue;
end;

function LineCount(const AText: string): Integer;
var
  I: Integer;
begin
  if AText = '' then
    Exit(0);
  Result := 1;
  for I := 1 to Length(AText) do
    if AText[I] = #10 then
      Inc(Result);
end;

{ '' when every expectation holds, else what does not. }
function TScenario.RunCase(ACase: TJSONObject; out AView: string): string;
var
  LName, LFile, LOriginal, LText, LTyped, LMethod, LViewName, LError: string;
  LWant, LMarker: string;
  LOffset, LCaret, LLine, LChar, LAt, LFound: Integer;
  LHasPosition: Boolean;
  LParams, LDoc: TJSONObject;
  LExtra, LAnswer, LItem, LCount: TJSONValue;
  LPair: TJSONPair;
  LList: TJSONArray;
  LWhy: TStringList;

  function Norm(const AValue: string): string;
  begin
    Result := Subst(AValue, LFile, LText).Replace(#13#10, #10);
  end;

begin
  AView := '';
  LWhy := TStringList.Create;
  try
    try
      LName := ACase.GetValue<string>('file', '');
      if LName = '' then
        LName := ACase.GetValue<string>('diagnostics', '');
      LFile := Abs(LName);
      EnsureOpen(LFile);
      LOriginal := TextOf(LFile);
      LText := LOriginal;
      LHasPosition := False;
      LLine := 0;
      LChar := 0;
      if ACase.TryGetValue<string>('at', LMarker) then
      begin
        LOffset := MarkerOffset(LOriginal, LMarker, LName);
        if not ACase.GetValue<Boolean>('before', False) then
          Inc(LOffset, Length(LMarker) + 3);
        if ACase.TryGetValue<string>('type', LTyped) then
        begin
          LCaret := Pos('|', LTyped) - 1;
          if LCaret >= 0 then
            Delete(LTyped, LCaret + 1, 1)
          else
            LCaret := Length(LTyped);
          LText := Copy(LOriginal, 1, LOffset) + LTyped +
            Copy(LOriginal, LOffset + 1, MaxInt);
          Inc(LOffset, LCaret);
        end;
        PosOfOffset(LText, LOffset, LLine, LChar);
        LHasPosition := True;
      end;
      if LText <> LOriginal then
        SendChange(LFile, LText);
      try
        if ACase.GetValue<string>('diagnostics', '') <> '' then
          AView := ViewDiagnostics(LFile)
        else
        begin
          LMethod := ACase.GetValue<string>('method');
          LParams := TJSONObject.Create;
          LDoc := TJSONObject.Create;
          LDoc.AddPair('uri', PathToLspUri(LFile));
          LParams.AddPair('textDocument', LDoc);
          if LHasPosition then
            LParams.AddPair('position', PositionJson(LLine, LChar));
          LExtra := ACase.FindValue('params');
          if LExtra is TJSONObject then
            for LPair in TJSONObject(LExtra) do
            begin
              LParams.RemovePair(LPair.JsonString.Value).Free;
              LParams.AddPair(LPair.JsonString.Value,
                DeepSubst(LPair.JsonValue, LFile, LText));
            end;
          LAnswer := nil;
          try
            if not Ask(LMethod, LParams, LAnswer, LError) then
              AView := 'ERROR ' + LError
            else
            begin
              LViewName := ACase.GetValue<string>('view', 'raw');
              if LViewName = 'raw' then
                AView := Compact(LAnswer)
              else if LViewName = 'hover' then
                AView := ViewHover(LAnswer)
              else if LViewName = 'completion' then
                AView := ViewCompletion(LAnswer)
              else if LViewName = 'locations' then
                AView := ViewLocations(LAnswer)
              else if LViewName = 'edits' then
                AView := ViewEdits(LAnswer, LText)
              else if LViewName = 'tokens' then
                AView := ViewTokens(LAnswer, LText)
              else if LViewName = 'symbols' then
                AView := ViewSymbols(LAnswer)
              else
                raise Exception.Create('no such view: ' + LViewName);
            end;
          finally
            LAnswer.Free;
          end;
        end;
        AView := AView.Replace(#13#10, #10);

        if ACase.TryGetValue<TJSONArray>('has', LList) then
          for LItem in LList do
            if not AView.Contains(Norm(LItem.Value)) then
              LWhy.Add('missing: ' + Norm(LItem.Value));
        if ACase.TryGetValue<TJSONArray>('hasNot', LList) then
          for LItem in LList do
            if AView.Contains(Norm(LItem.Value)) then
              LWhy.Add('present: ' + Norm(LItem.Value));
        if ACase.TryGetValue<TJSONArray>('order', LList) then
        begin
          LAt := 1;
          for LItem in LList do
          begin
            LWant := Norm(LItem.Value);
            LFound := PosEx(LWant, AView, LAt);
            if LFound = 0 then
            begin
              LWhy.Add('out of order or missing: ' + LWant);
              Break;
            end;
            LAt := LFound + Length(LWant);
          end;
        end;
        LCount := ACase.FindValue('count');
        if Assigned(LCount) and
           (LineCount(AView) <> LCount.GetValue<Integer>) then
          LWhy.Add(Format('count %d, want %d', [LineCount(AView),
            LCount.GetValue<Integer>]));
        if ACase.TryGetValue<string>('equalsFile', LWant) and
           (AView <> ReadText(Abs(LWant)).Replace(#13#10, #10)) then
          LWhy.Add('differs from ' + LWant);
      finally
        if LText <> LOriginal then
          SendChange(LFile, LOriginal);
      end;
    except
      on E: Exception do
        LWhy.Add('exception: ' + E.Message);
    end;
    Result := string.Join('; ', LWhy.ToStringArray);
  finally
    LWhy.Free;
  end;
end;

procedure TScenario.Run(AScenario: TJSONObject; const AName: string);
var
  LOptions: TLspInitOptions;
  LInit: TJSONObject;
  LPair: TJSONPair;
  LCases, LOpen: TJSONArray;
  LItem: TJSONValue;
  LCase: TJSONObject;
  LKey, LSource, LSub, LWhy, LView, LId, LKnown, LStudio: string;
  LPassed, LKnownCount, LFailed: Integer;
  LLines: TStringList;
begin
  LOptions := Default(TLspInitOptions);
  LOptions.ProjectFile := Abs(AScenario.GetValue<string>('project'));
  LOptions.Platform := AScenario.GetValue<string>('platform', 'Win32');
  LOptions.LogFile := TPath.Combine(TPath.GetTempPath,
    'pastree-audit-' + AName.Replace('\', '-') + '.log');
  LOptions.SearchPaths := [FDir];
  LSource := TPath.Combine(GetEnvironmentVariable('BDS'), 'source');
  if AScenario.GetValue<Boolean>('rtl', False) then
  begin
    LStudio := AScenario.GetValue<string>('studio', cDefaultStudio);
    if (GetEnvironmentVariable('BDS') = '') or
       not TDirectory.Exists(TPath.Combine(LSource, 'rtl\sys')) or
       not SameText(ExtractFileName(ExcludeTrailingPathDelimiter(
         GetEnvironmentVariable('BDS'))), LStudio) then
    begin
      Writeln(Format('%s: SKIPPED - it reads the RTL sources of RAD Studio %s '
        + '($(BDS)\source), and this run is not under that one', [AName,
        LStudio]));
      Inc(GSkipped);
      Exit;
    end;
    for LSub in TArray<string>.Create('rtl\common', 'rtl\sys', 'rtl\win',
      'vcl') do
      LOptions.SearchPaths := LOptions.SearchPaths +
        [TPath.Combine(LSource, LSub)];
  end;
  if TDirectory.Exists(LSource) then
    LOptions.LibraryPaths := [LSource];
  // "init": the keys TLspInitOptions can say. Another one is a scenario this
  // harness would run differently from run.js without a word - refused.
  LInit := AScenario.GetValue<TJSONObject>('init', nil);
  if Assigned(LInit) then
    for LPair in LInit do
    begin
      LKey := LPair.JsonString.Value;
      if LKey = 'hints' then
        LOptions.NoHints := not LPair.JsonValue.GetValue<Boolean>
      else if LKey = 'warnings' then
        LOptions.NoWarnings := not LPair.JsonValue.GetValue<Boolean>
      else if LKey = 'lightLibraries' then
        LOptions.NoLightLibraries := not LPair.JsonValue.GetValue<Boolean>
      else if LKey = 'undeclaredBehindMissingUnits' then
        LOptions.UndeclaredBehindMissingUnits :=
          LPair.JsonValue.GetValue<Boolean>
      else if LKey = 'compilerVersion' then
        LOptions.CompilerVersion := LPair.JsonValue.GetValue<Double>
      else if LKey = 'config' then
        LOptions.Config := LPair.JsonValue.Value
      else if LKey = 'defines' then
        for LItem in LPair.JsonValue as TJSONArray do
          LOptions.Defines := LOptions.Defines + [LItem.Value]
      else
        raise Exception.CreateFmt('%s: "init" key "%s" is not one this '
          + 'harness can send', [AName, LKey]);
    end;

  GDiagnostics.Clear;
  GDirty := True;
  GVersion := 1;
  GLastActivity := GetTickCount64;
  LPassed := 0;
  LKnownCount := 0;
  LFailed := 0;
  LLines := TStringList.Create;
  GClient := TLspClient.Create(GExe, ExtractFilePath(GExe), nil);
  try
    GClient.OnNotification :=
      procedure(const AMethod: string; AParams: TJSONValue)
      begin
        GLastActivity := GetTickCount64;
        if (AMethod = 'textDocument/publishDiagnostics') and
           Assigned(AParams) then
          GDiagnostics.AddOrSetValue(LowerCase(LspUriToPath(
            AParams.GetValue<string>('uri', ''))), AParams.ToJSON);
      end;
    if not GClient.Start(LOptions) then
      raise Exception.Create(AName + ': the server did not start');
    if AScenario.TryGetValue<TJSONArray>('open', LOpen) then
      for LItem in LOpen do
        EnsureOpen(Abs(LItem.Value));
    LCases := AScenario.GetValue<TJSONArray>('cases');
    for LItem in LCases do
    begin
      LCase := LItem as TJSONObject;
      LId := LCase.GetValue<string>('id', '?');
      LWhy := RunCase(LCase, LView);
      LKnown := LCase.GetValue<string>('xfail', '');
      if LKnown <> '' then
      begin
        if LWhy = '' then
        begin
          Inc(LFailed);
          LLines.Add(Format('  XPASS %s: expected to fail (%s) but passed - '
            + 'drop the xfail', [LId, LKnown]));
        end
        else
        begin
          Inc(LKnownCount);
          if GVerbose then
            Writeln(Format('  xfail %s: %s', [LId, LKnown]));
        end;
      end
      else if LWhy = '' then
      begin
        Inc(LPassed);
        if GVerbose then
          Writeln('  ok    ' + LId);
      end
      else
      begin
        Inc(LFailed);
        LLines.Add(Format('  FAIL %s: %s', [LId, LWhy]));
        // What it answered, so the log of a failed build says why.
        LLines.Add('---- ' + LId + ' view ----');
        LLines.Add(Copy(LView, 1, 6000));
        LLines.Add('----');
      end;
      if GVerbose then
        Writeln('---- ' + LId + ' view ----'#13#10 + LView + #13#10'----');
    end;
  finally
    FreeAndNil(GClient);
  end;
  try
    Writeln(Format('%s: %d passed, %d known lies (xfail), %d failed', [AName,
      LPassed, LKnownCount, LFailed]));
    Write(LLines.Text);
  finally
    LLines.Free;
  end;
  Inc(GPassed, LPassed);
  Inc(GKnown, LKnownCount);
  Inc(GFailed, LFailed);
end;

procedure RunFile(const AFile: string);
var
  LJson: TJSONValue;
  LScenario: TScenario;
begin
  LJson := TJSONObject.ParseJSONValue(ReadText(AFile), False, True);
  try
    LScenario := TScenario.Create(ExtractFileDir(AFile));
    try
      // Named with its directory: two areas may each have a kinds.audit.json.
      LScenario.Run(LJson as TJSONObject, ExtractFileName(ExtractFileDir(
        AFile)) + '\' + ExtractFileName(AFile));
    finally
      LScenario.Free;
    end;
  finally
    LJson.Free;
  end;
end;

var
  GAuditDir, GFile, GArg: string;
  GFiles, GOnly: TArray<string>;
  GWanted: Boolean;
  I: Integer;
begin
  try
    for I := 1 to ParamCount do
      if ParamStr(I) = '-v' then
        GVerbose := True
      else if GExe = '' then
        GExe := ParamStr(I)
      else
        GOnly := GOnly + [ParamStr(I)];
    if GExe = '' then
      GExe := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)),
        cDefaultExeRel));
    GAuditDir := TPath.GetFullPath(TPath.Combine(
      TPath.GetDirectoryName(ParamStr(0)), '..\audit'));
    Writeln('server: ' + GExe);
    Writeln('audit:  ' + GAuditDir);
    if not TDirectory.Exists(GAuditDir) then
      raise Exception.Create('tests\audit not found next to the test exe');
    GFiles := TDirectory.GetFiles(GAuditDir, '*.audit.json',
      TSearchOption.soAllDirectories);
    TArray.Sort<string>(GFiles);
    // No scenario at all is a harness looking in the wrong place, and it
    // would report a pass.
    if Length(GFiles) = 0 then
      raise Exception.Create('no *.audit.json under ' + GAuditDir);
    GDiagnostics := TDictionary<string, string>.Create;
    try
      for GFile in GFiles do
      begin
        GWanted := Length(GOnly) = 0;
        for GArg in GOnly do
          if ContainsText(GFile, GArg) then
            GWanted := True;
        if not GWanted then
          Continue;
        try
          RunFile(GFile);
        except
          on E: Exception do
          begin
            Writeln(Format('%s: FAIL - %s: %s', [ExtractFileName(GFile),
              E.ClassName, E.Message]));
            Inc(GFailed);
          end;
        end;
      end;
    finally
      GDiagnostics.Free;
    end;
    Writeln;
    Writeln(Format('%d passed, %d known lies (xfail), %d failed, %d scenario '
      + 'file(s) skipped', [GPassed, GKnown, GFailed, GSkipped]));
    if GFailed = 0 then
      Writeln('RESULT: PASS')
    else
      Writeln(Format('RESULT: FAIL (%d cases failed)', [GFailed]));
    ExitCode := Ord(GFailed <> 0);
  except
    on E: Exception do
    begin
      Writeln(Format('RESULT: FAIL - %s: %s', [E.ClassName, E.Message]));
      ExitCode := 2;
    end;
  end;
end.
