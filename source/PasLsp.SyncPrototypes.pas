unit PasLsp.SyncPrototypes;

{
  Prototype sync: a signature edited on ONE side, mirrored onto the other.

  The gesture is the one the IDE calls "Sync Prototypes" and has never made
  work here (user, 2026-09-01): change `procedure Foo(A: Integer);` in the
  class - or in the implementation - and the other half is rewritten to
  match. It is the natural companion to class completion (Ctrl+Shift+C
  declares the missing bodies; this keeps an existing pair in step), and it is
  reached the same way: a keyboard binding plus a local-menu item, both in the
  IDE package.

  THE SIDE UNDER THE CARET WINS. That is the whole conflict policy, and it
  needs no other: the caret is where the user just typed, and the other side
  is by definition the stale copy. There is no attempt to guess which of two
  differing signatures is "newer" - nothing in the buffer knows that, and a
  wrong guess silently reverts work.

  ONE PAIR PER PRESS, not the whole unit. Class completion answers about a
  file because "what did I declare and not implement" has one answer per file;
  "what did I just change" has exactly one answer per caret. Rewriting every
  mismatched pair in the unit would also rewrite the ones the user is midway
  through editing elsewhere, which is a way to lose work.

  A TEXT SPLICE, NOT A RE-EMISSION. The new header keeps the TARGET's own
  keyword line-up and its own name (`TFoo.Bar` in the implementation, `Bar` in
  the class) and takes everything after the name from the SOURCE, exactly as
  the source spells it: parameter names, attributes, `array of const`. A
  multi-line list is flattened to one line, with its `//` comments dropped
  first (kept, the first one would comment out the rest of the header - E2029),
  and a header longer than a line dcc reads is broken after a parameter's
  `;` again (WrapLongHeader). The line ends are the document's own.
  Re-deriving the text from the model instead would quietly reformat code the
  user did not ask to have reformatted.

  "IN STEP" MEANS WHAT DCC MEANS, NOT EQUAL TEXT. A pair is left alone - "X is
  already in step" - when dcc would accept it as it is: the same routine word,
  and parameter by parameter the same modifier, name and type, the types
  compared as keys (letter case, comments, unit qualifiers and the unit's own
  simple aliases `TInt = Integer` do not count), and the same result. The
  defaults of the declaration do not count either - the body cannot have them.
  A body that leaves its whole list out (`procedure TFoo.Bar;` over
  `procedure Bar(A: Integer);`, which dcc accepts) is in step with any
  declaration of its routine word; pressed on such a body that is NOT in step
  (the word changed), the answer asks for the list to be written, since the
  body holds nothing to mirror. Pressed on the declaration, the list is never
  copied onto such a body: it keeps leaving it out.

  WHAT IT DOES NOT MIRROR, deliberately:

  - THE NAME. The pair is FOUND by name, so a rename in one place has no
    counterpart to find - it reads as a new routine, and this feature declines
    rather than renaming the other half (that is what Rename is for). What
    IS mirrored is everything from the name onwards, plus the routine word
    itself: procedure -> function and back, `class` gained or lost.
  - DIRECTIVES AFTER THE HEADER'S SEMICOLON. `virtual`, `override`,
    `overload`, `stdcall` and the rest belong to the side that declares them -
    the declaration carries `virtual;`, the implementation must not - so the
    replacement ends AT the semicolon and everything past it is left exactly
    as it was.
  - DEFAULT VALUES INTO AN IMPLEMENTATION. E2226: they are legal in the
    declaration only, so a header copied into the implementation loses them
    (StripDefaults, shared with class completion). The other direction keeps
    whatever the declaration already had - a default the implementation cannot
    carry is not information the implementation can have destroyed
    (ListWithTargetDefaults): a parameter keeps its default when it keeps its
    name, or its place and type when renamed, and only while every parameter
    after it has one too (dcc refuses a default before a parameter without
    one). `var` / `out` parameters and grouped names `A, B: Integer`, which
    dcc gives no default either, get none.

  OVERLOADS ARE REFUSED, not guessed at. Two declarations of one name mean the
  pairing is ambiguous the moment a signature differs - which is precisely
  when this feature is used - and picking the "closest" one is how an edit
  lands on the wrong overload. The refusal names the count, and the user can
  still edit both sides by hand. (An overload set whose every member has its
  counterpart in step is not ambiguous in the way that matters: nothing needs
  mirroring, and the answer says so - "N overloads of X, all already in
  step".)

  Everything here is a pure function of the TREE - no project, no analysis, no
  I/O - for the same reason class completion is: the whole point is the
  signature typed a second ago, which no rebuild has seen.
}

interface

uses
  PasTree.Ast;

type
  { One replacement. Unlike class completion's insert-only edit this one has
    an END: the target's existing header is REPLACED, so the range is real and
    the client must honour it. All four coordinates are 1-based PasTree
    coordinates; the end is EXCLUSIVE (it is the position just past the last
    character to go). }
  TLspSyncEdit = record
    Line: Integer;
    Col: Integer;
    EndLine: Integer;
    EndCol: Integer;
    Text: string;
    Name: string;    // 'TFoo.Bar' - for the log and the IDE's message
  end;

  TLspSyncAnswer = record
    { At most one, today and by design - see the header. An array anyway,
      because that is what the client already knows how to apply and because
      "one" is a property of the gesture, not of the protocol. }
    Edits: TArray<TLspSyncEdit>;
    { Where to leave the caret once the edit is applied: ON the rewritten
      half's IDENTIFIER - `Bar`, past the `TFoo.` when the half is the
      implementation - the spot Go To Declaration lands on, and the rule class
      completion follows for an orphan's declaration (Alex, 2026-09-05: "the
      same scheme"). 1-based PasTree coordinates in the buffer AS IT WILL READ
      after the replacement; 0 = no edit, stay put. }
    CaretLine: Integer;
    CaretCol: Integer;
    { Names the outcome, and a refusal says WHY: "nothing happened" is the one
      answer a user cannot debug. }
    Provider: string;
  end;

{ The mirror edit for the routine at the 1-based (APasLine, APasCol) of the
  buffer ATree describes. Never raises; every refusal comes back as an empty
  edit list and a Provider that names the reason. }
function SyncPrototypeAt(const ATree: TPasTree;
  APasLine, APasCol: Integer): TLspSyncAnswer;

implementation

uses
  System.SysUtils,
  PasTree.Types,
  PasTree.Preprocessor,
  PasLsp.ClassComplete;

type
  { One side of a pair, located and sliced. }
  TRoutineSide = record
    Node: Integer;
    NameFirst: Integer;   // visible-token index of the name's first token
    NameLast: Integer;    // ... and its last, generic parameters included
    HeadFirst: Integer;   // where the replacement starts: the routine word,
                          // or the `class` in front of it when there is one
    TailEnd: Integer;     // last token of the header - the one before the `;`
    IsImpl: Boolean;      // has a body: this side is the implementation
    Chain: string;        // 'TFoo' / '' for a free routine
    Name: string;         // the last name segment
    IsClass: Boolean;     // `class procedure` - see the Aux note below
  end;

{ The `class` in `class procedure` is NOT inside the routine node's span - the
  parser consumes it before opening the node and records it as Aux=1 (the same
  trap class completion documents). Two consequences, both handled here: the
  word has to be re-emitted when the source has it, and the target's own
  `class` has to be swallowed by the replacement range, or turning a class
  method into an instance one would leave a stray `class` behind. }
function IsClassRoutine(const ATree: TPasTree; ARoutine: Integer): Boolean;
begin
  Result := ATree.Nodes[ARoutine].Aux = 1;
end;

{ The visible token holding `class` in front of ARoutine, -1 when there is
  none. Checked by TEXT rather than assumed from Aux: Aux=1 is also set for
  shapes where the word is somewhere else, and a range that starts one token
  too early eats whatever that token actually was. }
function ClassWordVis(const ATree: TPasTree; ARoutine: Integer): Integer;
var
  LFirst: Integer;
begin
  Result := -1;
  LFirst := ATree.NodeLeftmostVis(ARoutine);
  if LFirst <= 0 then
    Exit;
  if SameText(RawSpan(ATree, LFirst - 1, LFirst - 1), 'class') then
    Result := LFirst - 1;
end;

{ 1-based (line, col) of a visible token's first character. False when the
  token is outside the MAIN file - a declaration living in an $I include is
  not something this feature may rewrite: the text the client holds, and the
  coordinates it applies edits in, are the main file's. }
function TokenStart(const ATree: TPasTree; AVis: Integer;
  out ALine, ACol: Integer): Boolean;
var
  LVis: TPasVisibleToken;
begin
  Result := False;
  ALine := 0;
  ACol := 0;
  if (AVis < 0) or (AVis > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[AVis];
  if LVis.FileId <> 0 then
    Exit;
  with ATree.Source.Files[LVis.FileId] do
    OffsetToLineCol(Tokens[LVis.TokenIndex].Start, ALine, ACol);
  Result := True;
end;

{ ... and just PAST its last character, which is what an exclusive range end
  wants. }
function TokenEnd(const ATree: TPasTree; AVis: Integer;
  out ALine, ACol: Integer): Boolean;
var
  LVis: TPasVisibleToken;
begin
  Result := False;
  ALine := 0;
  ACol := 0;
  if (AVis < 0) or (AVis > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[AVis];
  if LVis.FileId <> 0 then
    Exit;
  with ATree.Source.Files[LVis.FileId] do
    OffsetToLineCol(Tokens[LVis.TokenIndex].EndPos, ALine, ACol);
  Result := True;
end;

{ Is (ALine, ACol) at or after (AStartLine, AStartCol) and before
  (AEndLine, AEndCol)? Plain lexicographic order on a pair - the only
  comparison this unit needs, and spelling it once keeps the three uses of it
  honest about which end is inclusive. }
function PosInRange(ALine, ACol, AStartLine, AStartCol,
  AEndLine, AEndCol: Integer): Boolean;
begin
  Result := False;
  if (ALine < AStartLine) or ((ALine = AStartLine) and (ACol < AStartCol)) then
    Exit;
  if (ALine > AEndLine) or ((ALine = AEndLine) and (ACol > AEndCol)) then
    Exit;
  Result := True;
end;

{ The end of the HEADER: the last token that is neither a directive nor the
  body - the parameter list, or the result type, or the name when there is
  neither. The token after it is the header's semicolon, which is where the
  replacement deliberately stops. }
function HeaderTailEnd(const ATree: TPasTree; ARoutine,
  ANameLast: Integer): Integer;
var
  LChild: Integer;
begin
  Result := ANameLast;
  LChild := ATree.Nodes[ARoutine].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkRoutineBody, nkDirective, nkAttrGroup: ;
    else
      if (ATree.NodeLeftmostVis(LChild) > ANameLast) and
         (ATree.Nodes[LChild].LastToken > Result) then
        Result := ATree.Nodes[LChild].LastToken;
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ Everything this unit needs to know about one routine node, or False if it is
  not a routine it can work with (an unnamed one, a name that crosses an
  include). }
function DescribeRoutine(const ATree: TPasTree; ARoutine: Integer;
  out ASide: TRoutineSide): Boolean;
var
  LSegments: TArray<string>;
  LSkip: Boolean;
  LClassVis: Integer;
begin
  Result := False;
  ASide := Default(TRoutineSide);
  if not RoutineName(ATree, ARoutine, ASide.NameFirst, ASide.NameLast,
    LSegments) then
    Exit;
  if Length(LSegments) = 0 then
    Exit;
  ASide.Node := ARoutine;
  ASide.IsImpl := ChildOfKind(ATree, ARoutine, nkRoutineBody) <> NIL_NODE;
  ASide.Name := LSegments[High(LSegments)];
  ASide.IsClass := IsClassRoutine(ATree, ARoutine);
  if ASide.IsImpl then
  begin
    // An implementation carries its own qualification: `TFoo.Bar` is one
    // routine at unit level, not a member of anything the tree nests it in.
    ASide.Chain := '';
    if Length(LSegments) > 1 then
      ASide.Chain := string.Join('.', LSegments, 0, Length(LSegments) - 1);
  end
  else
  begin
    ASide.Chain := TypeChain(ATree, ARoutine, LSkip);
    if LSkip then
      Exit;   // a method of an interface type: implemented elsewhere entirely
  end;
  ASide.HeadFirst := ATree.NodeLeftmostVis(ARoutine);
  LClassVis := ClassWordVis(ATree, ARoutine);
  if LClassVis >= 0 then
    ASide.HeadFirst := LClassVis;
  ASide.TailEnd := HeaderTailEnd(ATree, ARoutine, ASide.NameLast);
  Result := (ASide.HeadFirst >= 0) and (ASide.TailEnd >= ASide.NameLast);
end;

{ The two halves are paired by CHAIN + NAME, case-insensitively and with
  generic parameters ignored on the chain - `TStack<T>` in the class is
  `TStack<T>` on the implementation but the two spellings need not match
  character for character. Parameters are deliberately NOT part of this: they
  are the thing that just changed. A generic method's NAME is compared
  through NameKey: its declaration writes the constraints (`Get<T: TObject>`)
  and its body usually does not. }
function SameRoutineIdentity(const A, B: TRoutineSide): Boolean;
begin
  Result := (NameKey(A.Name) = NameKey(B.Name)) and SameText(A.Chain, B.Chain);
end;

{ ---- signatures, compared by meaning ---------------------------------------

  "In step" is what dcc thinks, not what the text looks like. Until the
  2026-12-11 audit the test was the flattened header text, and a caret in a
  body nobody had touched rewrote its declaration: a body spelling `string`
  as `String`, a declaration's defaults (which the body may not repeat), a
  body leaving its parameter list out - each read as a change, and the
  declaration lost its defaults, its parameters or its result type. Now two
  headers are in step when they have the same routine word, the same
  parameters - modifier, name, type, letter case aside, `System.Integer` and
  an alias of the unit resolved (NormTypeText) - and the same result. Default
  values are not compared: only the declaration has them.

  A body with nothing after its name - `procedure TFoo.Bar;` - is in step
  with ANY declaration of its name: dcc allows the list to be left out of a
  body. Only the routine word is compared then. }
type
  TSigParam = record
    Modifier: string;   // const / var / out / constref, '' for a value
    Name: string;       // lowercase, no `&`
    TypeKey: string;    // NormTypeText
    DefaultText: string;   // as written, '' for none
    Single: Boolean;    // its group declares this one name only
  end;

  TSignature = record
    Word: string;       // `class procedure`, lowercase
    Omitted: Boolean;   // a body with nothing after its name
    HasList: Boolean;
    Params: TArray<TSigParam>;
    Groups: TArray<string>;   // the list's groups as written, cleaned
    ResultText: string;       // as written, cleaned
    ResultKey: string;
  end;

{ The index just past a bracketed run starting at AFrom (`[` .. `]`), string
  literals aside. }
function SkipBrackets(const AText: string; AFrom: Integer): Integer;
var
  LDepth: Integer;
  LQuote: Boolean;
begin
  Result := AFrom;
  LDepth := 0;
  LQuote := False;
  while Result <= Length(AText) do
  begin
    if LQuote then
    begin
      if AText[Result] = '''' then
        LQuote := False;
    end
    else
      case AText[Result] of
        '''': LQuote := True;
        '[': Inc(LDepth);
        ']':
          begin
            Dec(LDepth);
            if LDepth = 0 then
              Exit(Result + 1);
          end;
      end;
    Inc(Result);
  end;
end;

{ The top-level position of AChar in AText, 0 if none - outside brackets,
  parentheses, angle brackets and string literals. }
function TopLevelPos(AChar: Char; const AText: string): Integer;
var
  LIdx, LDepth: Integer;
  LQuote: Boolean;
begin
  Result := 0;
  LDepth := 0;
  LQuote := False;
  for LIdx := 1 to Length(AText) do
  begin
    if LQuote then
    begin
      if AText[LIdx] = '''' then
        LQuote := False;
      Continue;
    end;
    case AText[LIdx] of
      '''': LQuote := True;
      '(', '[', '<': Inc(LDepth);
      ')', ']', '>': Dec(LDepth);
    else
      if (AText[LIdx] = AChar) and (LDepth = 0) then
        Exit(LIdx);
    end;
  end;
end;

{ One parameter group - `[Ref] const A, B: string = ''` - as its parameters. }
function ParseGroup(const AGroup: string;
  AAliases: TTypeAliases): TArray<TSigParam>;
var
  LText, LWord, LNames, LType, LDefault: string;
  LAt, LEnd: Integer;
  LParam: TSigParam;
  LName: string;
  LNameList: TArray<string>;
begin
  Result := nil;
  LText := Trim(AGroup);
  // Attributes, then the modifier, then perhaps attributes again.
  while LText.StartsWith('[') do
    LText := Trim(Copy(LText, SkipBrackets(LText, 1), MaxInt));
  LEnd := 1;
  while (LEnd <= Length(LText)) and CharInSet(LText[LEnd],
        ['A'..'Z', 'a'..'z']) do
    Inc(LEnd);
  LWord := LowerCase(Copy(LText, 1, LEnd - 1));
  LParam := Default(TSigParam);
  if ((LWord = 'const') or (LWord = 'var') or (LWord = 'out') or
      (LWord = 'constref')) and (LEnd <= Length(LText)) and
     CharInSet(LText[LEnd], [' ', #9, '[']) then
  begin
    LParam.Modifier := LWord;
    LText := Trim(Copy(LText, LEnd, MaxInt));
    while LText.StartsWith('[') do
      LText := Trim(Copy(LText, SkipBrackets(LText, 1), MaxInt));
  end;
  LAt := TopLevelPos(':', LText);
  if LAt > 0 then
  begin
    LNames := Copy(LText, 1, LAt - 1);
    LType := Copy(LText, LAt + 1, MaxInt);
  end
  else
  begin
    LNames := LText;   // an untyped `var X`
    LType := '';
  end;
  LDefault := '';
  LAt := TopLevelPos('=', LType);
  if LAt > 0 then
  begin
    LDefault := Trim(Copy(LType, LAt + 1, MaxInt));
    LType := Copy(LType, 1, LAt - 1);
  end
  else
  begin
    LAt := TopLevelPos('=', LNames);   // `var X = ...` cannot be; be safe
    if LAt > 0 then
      LNames := Copy(LNames, 1, LAt - 1);
  end;
  LParam.TypeKey := NormTypeText(LType, AAliases);
  LParam.DefaultText := LDefault;
  LNameList := LNames.Split([',']);
  LParam.Single := Length(LNameList) = 1;
  for LName in LNameList do
  begin
    LParam.Name := LowerCase(Trim(LName)).Replace('&', '');
    Result := Result + [LParam];
  end;
end;

function SignatureOf(const ATree: TPasTree; const ASide: TRoutineSide;
  AAliases: TTypeAliases): TSignature;
var
  LParts: TArray<string>;
  LParams, LResult, LGroup: string;
begin
  Result := Default(TSignature);
  LParts := LowerCase(Flatten(StripComments(RawSpan(ATree,
    ATree.NodeLeftmostVis(ASide.Node), ASide.NameFirst - 1)))).Split([' ']);
  if Length(LParts) > 0 then
    Result.Word := LParts[High(LParts)];
  if ASide.IsClass then
    Result.Word := 'class ' + Result.Word;
  SplitHeaderTail(StripComments(HeaderTailText(ATree, ASide.Node,
    ASide.NameLast)), LParams, LResult, Result.HasList);
  // Nothing after the name at all. `function TFoo.Bar: Integer;` is not
  // this: over a declaration with parameters dcc reads it as another
  // routine (E2037).
  Result.Omitted := ASide.IsImpl and not Result.HasList and (LResult = '');
  for LGroup in SplitParamGroups(LParams) do
  begin
    Result.Groups := Result.Groups + [CleanHeaderText(LGroup)];
    Result.Params := Result.Params + ParseGroup(LGroup, AAliases);
  end;
  Result.ResultText := CleanHeaderText(LResult);
  Result.ResultKey := NormTypeText(LResult, AAliases);
end;

function InStep(const A, B: TSignature): Boolean;
var
  LIdx: Integer;
begin
  Result := False;
  if A.Word <> B.Word then
    Exit;
  if A.Omitted or B.Omitted then
    Exit(True);
  if (Length(A.Params) <> Length(B.Params)) or (A.ResultKey <> B.ResultKey) then
    Exit;
  for LIdx := 0 to High(A.Params) do
    if (A.Params[LIdx].Modifier <> B.Params[LIdx].Modifier) or
       (A.Params[LIdx].Name <> B.Params[LIdx].Name) or
       (A.Params[LIdx].TypeKey <> B.Params[LIdx].TypeKey) then
      Exit;
  Result := True;
end;

{ The source's parameter list for a DECLARATION target that has defaults:
  each of the source's single-name groups without a default of its own
  takes the target's default for the same parameter - by name, else at the
  same position when the type is the same there and that name is gone (a
  rename). Mirroring a body onto its declaration lost every default until
  the 2026-12-11 audit: the body cannot carry them (E2226), so it is not
  where they can have been removed. A default only stays if every parameter
  after it keeps one too - dcc wants them last - and never on a `var` or
  `out` parameter. '' when nothing would change: the source's own text is
  used as it is. }
function ListWithTargetDefaults(const ASource, ATarget: TSignature): string;
var
  LDefaults: TArray<string>;
  LGroupIdx, LParamIdx, LIdx, LJdx, LGroupFirst: Integer;
  LCount: Integer;
  LFound, LAny: Boolean;
  LParams: TArray<TSigParam>;
begin
  Result := '';
  LParams := ASource.Params;
  SetLength(LDefaults, Length(LParams));
  LAny := False;
  for LIdx := 0 to High(LParams) do
  begin
    LDefaults[LIdx] := LParams[LIdx].DefaultText;
    if (LDefaults[LIdx] <> '') or not LParams[LIdx].Single or
       (LParams[LIdx].Modifier = 'var') or (LParams[LIdx].Modifier = 'out') then
      Continue;
    LFound := False;
    for LJdx := 0 to High(ATarget.Params) do
      if ATarget.Params[LJdx].Name = LParams[LIdx].Name then
      begin
        LFound := True;
        if (ATarget.Params[LJdx].DefaultText <> '') and
           (ATarget.Params[LJdx].TypeKey = LParams[LIdx].TypeKey) then
          LDefaults[LIdx] := ATarget.Params[LJdx].DefaultText;
        Break;
      end;
    if not LFound and (LIdx <= High(ATarget.Params)) and
       (ATarget.Params[LIdx].DefaultText <> '') and
       (ATarget.Params[LIdx].TypeKey = LParams[LIdx].TypeKey) then
    begin
      // The same position: a rename, unless the target's name there is
      // still somewhere in the source.
      LFound := False;
      for LJdx := 0 to High(LParams) do
        if LParams[LJdx].Name = ATarget.Params[LIdx].Name then
          LFound := True;
      if not LFound then
        LDefaults[LIdx] := ATarget.Params[LIdx].DefaultText;
    end;
    if LDefaults[LIdx] <> '' then
      LAny := True;
  end;
  if not LAny then
    Exit;
  // Trailing only: a parameter without a default ends every one before it.
  for LIdx := High(LParams) downto 0 do
    if LDefaults[LIdx] = '' then
    begin
      for LJdx := 0 to LIdx - 1 do
        if LParams[LJdx].DefaultText = '' then
          LDefaults[LJdx] := '';
      Break;
    end;
  // The groups as written, a ` = default` after each one that gained it.
  LParamIdx := 0;
  for LGroupIdx := 0 to High(ASource.Groups) do
  begin
    if LGroupIdx > 0 then
      Result := Result + '; ';
    Result := Result + ASource.Groups[LGroupIdx];
    LGroupFirst := LParamIdx;
    // How many parameters this group declares - its stretch of LParams,
    // which ParseGroup produced in order.
    LCount := Length(ParseGroup(ASource.Groups[LGroupIdx], nil));
    if (LCount = 1) and (LParams[LGroupFirst].DefaultText = '') and
       (LDefaults[LGroupFirst] <> '') then
      Result := Result + ' = ' + LDefaults[LGroupFirst];
    Inc(LParamIdx, LCount);
  end;
  Result := '(' + Result + ')';
end;

{ The header text the TARGET should now read, built from the SOURCE's tail and
  the target's own head. ANameOffset is where the target's NAME starts in the
  result, 0-based - the caret's column, from the same code that wrote the
  text so the two cannot drift (class completion's BuildHeader makes the same
  promise for the same reason). }
function MirroredHeader(const ATree: TPasTree; const ASource,
  ATarget: TRoutineSide; const ASourceSig, ATargetSig: TSignature;
  const AEol: string; out ANameOffset: Integer): string;
var
  LWord, LName, LTail, LList: string;
  LWordFirst, LIdx, LDepth: Integer;
begin
  Result := '';
  ANameOffset := 0;
  // The routine word as the SOURCE spells it - this is what mirrors a
  // procedure that became a function. Sliced from the source's node start
  // (which excludes `class`, see IsClassRoutine) up to its name.
  LWordFirst := ATree.NodeLeftmostVis(ASource.Node);
  LWord := CleanHeaderText(RawSpan(ATree, LWordFirst, ASource.NameFirst - 1));
  if LWord = '' then
    Exit;
  if ASource.IsClass then
    LWord := 'class ' + LWord;
  // The target's OWN name, untouched: the qualification differs between the
  // two sides and is not the source's to dictate.
  LName := Flatten(RawSpan(ATree, ATarget.NameFirst, ATarget.NameLast));
  if LName = '' then
    Exit;
  LTail := '';
  // A target body that leaves its list out keeps leaving it out: only its
  // routine word was out of step.
  if not ATargetSig.Omitted and (ASource.TailEnd > ASource.NameLast) then
  begin
    // Comments stripped: the list is joined onto one line, and a `//`
    // comment inside it would swallow the rest of the header (E2029).
    LTail := CleanHeaderText(RawSpan(ATree, ASource.NameLast + 1,
      ASource.TailEnd));
    if ATarget.IsImpl then
      LTail := StripDefaults(LTail)
    else
    begin
      LList := ListWithTargetDefaults(ASourceSig, ATargetSig);
      if LList <> '' then
      begin
        LTail := LList;
        if ASourceSig.ResultText <> '' then
          LTail := LTail + ': ' + ASourceSig.ResultText;
      end;
    end;
  end;
  // The IDENTIFIER, not the qualification: in `procedure TStack<T>.Push(...)`
  // the caret belongs on `Push`, so skip past the last dot that is not inside
  // the chain's generic parameters.
  ANameOffset := Length(LWord) + 1;
  LDepth := 0;
  for LIdx := 1 to Length(LName) do
    case LName[LIdx] of
      '<': Inc(LDepth);
      '>': Dec(LDepth);
      '.': if LDepth = 0 then
             ANameOffset := Length(LWord) + 1 + LIdx;
    end;
  // The header's own `;` is outside the replacement; WrapLongHeader breaks
  // after the semicolons inside the list only.
  Result := WrapLongHeader(LWord + ' ' + LName + LTail, AEol);
end;

function SyncWith(const ATree: TPasTree; APasLine, APasCol: Integer;
  AAliases: TTypeAliases): TLspSyncAnswer;
var
  LIdx, LStartLine, LStartCol, LEndLine, LEndCol: Integer;
  LBestSpan, LSpan: Integer;
  LSide, LSource, LTarget, LMatch: TRoutineSide;
  LFound, LHaveSource, LAllPaired, LPaired: Boolean;
  LCandidates, LInSync, LJdx: Integer;
  LNewText: string;
  LNameOffset: Integer;
  LEdit: TLspSyncEdit;
  LSourceSig, LSig, LMatchSig: TSignature;
  // Every routine of the source's identity, both halves - for the overload
  // answer.
  LSet: TArray<TRoutineSide>;
  LSetSigs: TArray<TSignature>;
begin
  Result := Default(TLspSyncAnswer);
  Result.Provider := 'pastree/syncPrototypes';

  { THE ROUTINE UNDER THE CARET, innermost first. "Innermost" is not a detail:
    a nested routine sits inside another one's span, and the outer routine
    would otherwise win every caret inside it. }
  LHaveSource := False;
  LBestSpan := MaxInt;
  for LIdx := 0 to High(ATree.Nodes) do
  begin
    if ATree.Nodes[LIdx].Kind <> nkRoutine then
      Continue;
    if not DescribeRoutine(ATree, LIdx, LSide) then
      Continue;
    if not TokenStart(ATree, LSide.HeadFirst, LStartLine, LStartCol) then
      Continue;
    if not TokenEnd(ATree, ATree.Nodes[LIdx].LastToken, LEndLine, LEndCol) then
      Continue;
    if not PosInRange(APasLine, APasCol, LStartLine, LStartCol,
      LEndLine, LEndCol) then
      Continue;
    LSpan := LEndLine - LStartLine;
    if LSpan < LBestSpan then
    begin
      LBestSpan := LSpan;
      LSource := LSide;
      LHaveSource := True;
    end;
  end;
  if not LHaveSource then
  begin
    Result.Provider := 'pastree/syncPrototypes: the caret is not in a '
      + 'routine';
    Exit;
  end;

  { ITS COUNTERPART. A declaration looks for the body, a body for the
    declaration - never for another of its own kind, which is what keeps two
    implementations of one name (a legal thing across a conditional-compilation
    directive) from pairing with each other. }
  LCandidates := 0;
  LInSync := 0;
  LFound := False;
  LSourceSig := SignatureOf(ATree, LSource, AAliases);
  LSet := [LSource];
  LSetSigs := [LSourceSig];
  for LIdx := 0 to High(ATree.Nodes) do
  begin
    if ATree.Nodes[LIdx].Kind <> nkRoutine then
      Continue;
    if LIdx = LSource.Node then
      Continue;
    if not DescribeRoutine(ATree, LIdx, LSide) then
      Continue;
    if not SameRoutineIdentity(LSide, LSource) then
      Continue;
    LSig := SignatureOf(ATree, LSide, AAliases);
    LSet := LSet + [LSide];
    LSetSigs := LSetSigs + [LSig];
    if LSide.IsImpl = LSource.IsImpl then
      Continue;
    Inc(LCandidates);
    if InStep(LSig, LSourceSig) then
      Inc(LInSync);
    if not LFound then
    begin
      LMatch := LSide;
      LMatchSig := LSig;
      LFound := True;
    end;
  end;

  if LCandidates = 0 then
  begin
    // Not a failure to report as a bug: this is what an unimplemented
    // declaration looks like, and class completion is the feature for it.
    if LSource.IsImpl then
      Result.Provider := Format('pastree/syncPrototypes: no declaration of '
        + '%s to update', [LSource.Name])
    else
      Result.Provider := Format('pastree/syncPrototypes: %s has no '
        + 'implementation yet - Ctrl+Shift+C writes one', [LSource.Name]);
    Exit;
  end;
  if LCandidates > 1 then
  begin
    { The source in step with one of the other half's overloads: nothing to
      mirror. "All" when every routine of the set pairs with one of the
      other half - the answer the unit header always promised and the old
      test (all of the other half equal to the source, which two overloads
      never are) could not give. }
    if LInSync > 0 then
    begin
      LAllPaired := True;
      for LIdx := 0 to High(LSet) do
      begin
        LPaired := False;
        for LJdx := 0 to High(LSet) do
          if (LSet[LJdx].IsImpl <> LSet[LIdx].IsImpl) and
             InStep(LSetSigs[LIdx], LSetSigs[LJdx]) then
            LPaired := True;
        if not LPaired then
          LAllPaired := False;
      end;
      if LAllPaired then
        Result.Provider := Format('pastree/syncPrototypes: %d overloads of '
          + '%s, all already in step', [LCandidates, LSource.Name])
      else
        Result.Provider := Format('pastree/syncPrototypes: %s is already in '
          + 'step', [LSource.Name]);
      Exit;
    end;
    Result.Provider := Format('pastree/syncPrototypes: %d overloads named %s '
      + '- which one to update is ambiguous, so nothing was changed',
      [LCandidates, LSource.Name]);
    Exit;
  end;

  // ALREADY IN STEP, by meaning (see the signature note): a key that changed
  // nothing changes nothing.
  if LInSync = 1 then
  begin
    Result.Provider := Format('pastree/syncPrototypes: %s is already in step',
      [LSource.Name]);
    Exit;
  end;
  // A body that leaves its list out says nothing about the parameters, so
  // there is nothing in it to mirror but its routine word - and a word alone
  // cannot turn a procedure into a function (which result type?).
  if LSourceSig.Omitted then
  begin
    Result.Provider := Format('pastree/syncPrototypes: the body of %s leaves '
      + 'its parameter list out - write it to sync the declaration',
      [LSource.Name]);
    Exit;
  end;

  LTarget := LMatch;
  if not TokenStart(ATree, LTarget.HeadFirst, LStartLine, LStartCol) then
  begin
    Result.Provider := 'pastree/syncPrototypes: the other half is in an '
      + 'include file - not rewritten from here';
    Exit;
  end;
  if not TokenEnd(ATree, LTarget.TailEnd, LEndLine, LEndCol) then
  begin
    Result.Provider := 'pastree/syncPrototypes: the other half is in an '
      + 'include file - not rewritten from here';
    Exit;
  end;

  LNewText := MirroredHeader(ATree, LSource, LTarget, LSourceSig, LMatchSig,
    DocumentEol(ATree), LNameOffset);
  if LNewText = '' then
  begin
    Result.Provider := 'pastree/syncPrototypes: could not read the signature '
      + 'under the caret';
    Exit;
  end;

  LEdit := Default(TLspSyncEdit);
  LEdit.Line := LStartLine;
  LEdit.Col := LStartCol;
  LEdit.EndLine := LEndLine;
  LEdit.EndCol := LEndCol;
  LEdit.Text := LNewText;
  if LTarget.Chain <> '' then
    LEdit.Name := LTarget.Chain + '.' + LTarget.Name
  else
    LEdit.Name := LTarget.Name;
  Result.Edits := [LEdit];
  // The replacement starts at the head and is ONE line (Flatten), so the
  // name's line is the head's line and its column is the head's plus the
  // offset - no other edit exists to shift either.
  Result.CaretLine := LStartLine;
  Result.CaretCol := LStartCol + LNameOffset;
  if LTarget.IsImpl then
    Result.Provider := Format('pastree/syncPrototypes: %s implementation '
      + 'updated from its declaration', [LEdit.Name])
  else
    Result.Provider := Format('pastree/syncPrototypes: %s declaration '
      + 'updated from its implementation', [LEdit.Name]);
end;

function SyncPrototypeAt(const ATree: TPasTree;
  APasLine, APasCol: Integer): TLspSyncAnswer;
var
  LAliases: TTypeAliases;
begin
  LAliases := TypeAliasesOf(ATree);
  try
    Result := SyncWith(ATree, APasLine, APasCol, LAliases);
  finally
    LAliases.Free;
  end;
end;

end.
