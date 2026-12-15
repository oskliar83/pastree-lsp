unit PasLsp.ClassComplete;

{
  Class completion: the missing implementations of a unit, as text to insert.

  This is the OWN replacement for Ctrl+Shift+C (clients/rad-studio/SPEC.md's
  live queue, item 3): the native one is not gated by the Insight Provider
  selection and works badly (user, 2026-08-22), so we do not extend it, we
  replace it by keyboard binding.

  THREE DIFFERENCES FROM THE NATIVE ONE - the first two asked for, the third
  parity with it:

  1. **Free routines count.** A `procedure Foo;` declared in the unit's
     INTERFACE SECTION - not a method of anything - has its body in the
     implementation section exactly like a method does, and the native class
     completion ignores those. Here a declaration is a declaration: methods of
     a class/record/helper, free routines of the interface section, and
     `forward`-declared ones are all the same question, "is there a body for
     this key".

     (An `interface` TYPE - IFoo - has nothing to IMPLEMENT here: its methods
     are implemented by whatever class implements it. Its PROPERTIES still get
     their accessor methods declared, though - see the property pass.)

  2. **Free routines have a scope of their own.** The type at the caret is
     completed whole - every member, whichever of them the caret is on, in the
     declaration or in a body - which is what the native command does. A free
     routine belongs to no type, so the caret in one completes that one
     routine. (Until 2026-09-05 this was the WHOLE UNIT at once, on the
     argument that "what did I declare and not implement" has one answer per
     file. It does; but one press on an empty line of a 13000-line unit then
     rewrote eight classes the user had not looked at, with no way to review
     what it had decided about each. One type per press is reviewable.)

  3. **The mirror question too: what did I IMPLEMENT and not declare.**
     `procedure TFoo.Bar;` typed straight into the implementation section,
     correctly qualified to a class this unit declares, with no matching
     member in `TFoo` - the declaration goes back into the class. Native
     Delphi's Ctrl+Shift+C does this; a replacement that only fills in bodies
     is not a replacement. The same for a FREE routine whose body the caret
     is in, declared nowhere in the unit: the declaration goes into the
     interface section, after its last routine declaration (FreeDeclAnchor).
     See ClassCompleteFor's orphan pass, and
     MemberAnchorsOf for where the declaration lands - the SAME rule a
     property's synthesized accessor method follows: end of `private` if
     there is one, a new `private` ahead of any other section if there is
     not, else right before the type's `end`. With one limit: a field or a
     method declared after a property is E2168 in a class, so nothing goes
     below the first property that asked for members (the DEADLINE). A
     `private` section that starts below it is not used, a new one opens
     above it; a property in the leading part of the type, before any section
     keyword, gets its members in that leading part (fields after its fields,
     methods right above the property) and no section at all. The
     strict-private members of an ANCESTOR are not names the type can reach,
     so a field of that name is declared again here (dcc accepts it).

  WHEN A BODY "IS THERE" - the key, and what dcc means by the same routine.
  The key of a routine is its routine word (`class constructor` is not a
  `constructor`), its name, and its parameters modifier by modifier and type
  by type, the types compared as dcc compares them: letter case, comments and
  unit qualifiers (`System.Integer`) do not count, and neither do the unit's
  own simple aliases (`TInt = Integer`, TypeAliasesOf). An operator adds its
  result - `Implicit` overloads differ by it alone. A generic type counts by
  its arity, so `TPair` and `TPair<T>` are two types. A body that leaves its
  parameter list out (`procedure TFoo.Bar;` over `Bar(A: Integer)`) is legal
  and implements its name - unless the type also declares a `Bar` with no
  parameters, which the bare body then is. A routine NESTED in a body is
  never an implementation of a unit-level declaration.

  THE TEXT is what dcc accepts back: `//` comments of a multi-line
  declaration are dropped before it is flattened into the body header (kept,
  the first would comment out the rest - E2029), a header longer than dcc's
  line limit is broken after a parameter's `;` (WrapLongHeader, F2069), a
  property's `index N` gives its accessors their `Index: Integer` parameter,
  an escaped name `&Type` loses its `&` where it is prefixed (`FType`,
  `GetType`), a dispinterface property (`dispid`) gets no accessors, a
  declaration made from an orphan body keeps that body's defaults, and every
  line ends as the document's lines do (DocumentEol): an LF-only unit gets LF.

  THE CARET finds its type from inside a nested routine of a method (the
  outermost routine counts) and from the type's own name (`TFoo = class`).

  WHERE A BODY GOES - next to its type's other bodies, by a policy the user
  picks (TLspBodyOrder, 2026-09-23; until then every body went to the END of
  the implementation section, which is where nobody keeps a class's methods).
  Alphabetical, the default and what the native command does: after the
  type's existing body with the greatest name not above the new one's. In
  declaration order: after the body of the nearest EARLIER declaration that
  has one, else before the nearest later one's. A type with no bodies at all
  yet gets a new block at the end of the section, opened by the comment the
  native command writes there - the type's name between braces - one blank
  line above its first body. See PlaceBodies.

  WHAT IT DOES NOT DO. Nested routines (a `forward` inside another routine's
  body) are skipped: their body must go inside that same body, which is a
  different insertion point and a rare shape. A unit with no implementation
  section yields nothing, and says so; a program or a library takes the bodies
  of its own types ahead of its main block (ImplInsertPos). A bare property
  whose F-field or Set-method the type already declares with another type or
  other parameters is refused with the reason (AccessorMisfit). A body is
  never placed inside a conditional block its declaration is not in
  (CondStep).

  Everything here is a function of the TREE - no project, no I/O - because the
  whole point is to answer about the buffer the user is typing in, whose
  declarations the last analysis has never seen. The caller parses the live
  overlay text and hands the tree over. The ONE question the tree cannot
  answer - is a name the property points at inherited from a type in another
  unit - goes through TLspClassCompleteOptions.Probe, which the caller backs
  with the last analysis when it has one.
}

interface

uses
  System.Generics.Collections,
  PasTree.Ast;

type
  { The unit's own type aliases, `TInt = Integer` -> `tint` -> `integer`:
    lowercase, unqualified. See TypeAliasesOf. }
  TTypeAliases = TDictionary<string, string>;

  { One insertion. `Line`/`Col` are 1-based PasTree coordinates of the point
    to insert AT (nothing is ever replaced or deleted - class completion only
    ever adds), and the caller inserts `Text` there verbatim, CRLF and all.

    Edits come back ASCENDING by position, because that is the only order an
    IDE edit writer can apply them in - it cannot move backward. A client
    walking them forward with one writer gets one undo step and no
    auto-indent; a client that inserts them one at a time through the editor
    instead has to go BACKWARD, or every position after the first is stale. }
  TLspClassEdit = record
    Line: Integer;
    Col: Integer;
    Text: string;
    { All FIVE the emitter produces, and the list has to be complete because a
      consumer can key off it (the RAD spec documents the sort order by these
      names): 'body' (into the implementation section), 'member' (a method
      declaration into the type), 'field' (a field declaration into the type -
      its own kind because it has its own place, see MemberAnchorsOf), 'spec'
      (the read/write written into a property line) and 'semi' (the semicolon
      that closes that property line once the specifiers are in). See
      EditKindRank. }
    Kind: string;
    Name: string;   // 'TFoo.Bar' / 'Foo' - for the log and the IDE's message
  end;

  TLspClassCompleteAnswer = record
    Edits: TArray<TLspClassEdit>;
    { Where to leave the caret once every edit is applied: the empty body line
      of the FIRST generated routine, already corrected for the lines the
      earlier edits insert above it. 0 = nothing was generated. }
    CaretLine: Integer;
    CaretCol: Integer;
    { Names the outcome in the server's log and in the IDE's message - a
      refusal says WHY here, because "nothing happened" is the one answer a
      user cannot debug. }
    Provider: string;
  end;

  { Where a new body goes among its type's existing ones - see the unit
    header. Alphabetical is the default because it is what the native command
    does. }
  TLspBodyOrder = (boAlphabetical, boDeclaration);

  { Is AName already a member the property specifier ending at the 1-based
    (ALine, ACol) of the tree can point at - declared by the type or by any
    ancestor, visible from here? Asked only when the tree alone cannot tell,
    which is when an ancestor lives in another unit. }
  TLspAccessorProbe = reference to function(ALine, ACol: Integer;
    const AName: string): Boolean;

  TLspClassCompleteOptions = record
    BodyOrder: TLspBodyOrder;
    { nil = no analysis to ask: an ancestor in another unit is then unknown,
      and the conservative rule in the property pass applies. }
    Probe: TLspAccessorProbe;
  end;

{ The missing implementations (and missing declarations) around the caret at
  the 1-based (APasLine, APasCol) of the buffer ATree describes: the TYPE the
  caret is in - inside its declaration, or inside the body of one of its
  methods - and every one of that type's members; or the ONE free routine the
  caret is in, declaration or body. A caret in neither answers with no edits
  and a Provider that says so. (0, 0) means the whole unit, the shape the
  request had before 2026-09-05 and the one an ordinary LSP client with no
  caret to offer still gets. Never raises; a file with nothing to do answers
  with no edits and a Provider that says so. }
function ClassCompleteFor(const ATree: TPasTree;
  APasLine, APasCol: Integer;
  const AOptions: TLspClassCompleteOptions): TLspClassCompleteAnswer;

{ ---- shared with PasLsp.SyncPrototypes ------------------------------------

  Exported rather than copied. Prototype sync asks the same questions this
  unit already answers - which node is a routine, what is its name, which type
  is it a member of, what does its parameter list amount to - and each of
  these has a hard-won detail in it (the dot walk in RoutineName, the text-not-
  kinds reading in ParamsKey, E2226 in StripDefaults). A second copy is a
  second place for those to be got wrong, and they would drift silently: both
  features would keep answering, just differently. }

/// <summary>First child of ANode with kind AKind, NIL_NODE if none.</summary>
function ChildOfKind(const ATree: TPasTree; ANode: Integer;
  AKind: TPasNodeKind): Integer;

/// <summary>
/// Raw source text between two VISIBLE token indices, inclusive - what the
/// user actually wrote, comments and line breaks included. '' when the span
/// is degenerate or crosses a file boundary (an $I include).
/// </summary>
function RawSpan(const ATree: TPasTree; AFromVis, AToVis: Integer): string;

/// <summary>Whitespace runs collapsed to one space.</summary>
function Flatten(const AText: string): string;

/// <summary>
/// A parameter list as the IMPLEMENTATION must write it: every default value
/// removed, because Delphi allows them in the declaration only (E2226).
/// </summary>
function StripDefaults(const AText: string): string;

/// <summary>
/// A routine's own name as an identity: lowercase, no blanks, and its type
/// parameters without their constraints - `Get&lt;T: TObject&gt;` declared is
/// `Get&lt;T&gt;` implemented.
/// </summary>
function NameKey(const AName: string): string;

/// <summary>
/// The routine's name as the parser builds it - a chain of segments
/// (`TFoo` `.` `Bar`), generic parameters included. AFirstVis/ALastVis span
/// the whole name, so a caller can slice both it and everything after it.
/// </summary>
function RoutineName(const ATree: TPasTree; ARoutine: Integer;
  out AFirstVis, ALastVis: Integer;
  out ASegments: TArray<string>): Boolean;

/// <summary>
/// The enclosing type's name as an implementation must qualify it
/// (`TDemoStack&lt;T&gt;`), '' for a free routine. ASkip marks the one
/// container with nothing to implement - an interface type.
/// </summary>
function TypeChain(const ATree: TPasTree; ARoutine: Integer;
  out ASkip: Boolean): string;

/// <summary>
/// The parameter list as an IDENTITY: the argument TYPES, normalized (see
/// NormTypeText), one entry per declared name. Parameter names are
/// deliberately not in it.
/// </summary>
function ParamsKey(const ATree: TPasTree; ARoutine: Integer;
  AAliases: TTypeAliases = nil): string;

/// <summary>
/// The line break the document itself uses - CRLF or LF, read from its
/// first line end; sLineBreak for a one-line text. Generated text is
/// written with it, so an LF buffer is not handed CRLF edits.
/// </summary>
function DocumentEol(const ATree: TPasTree): string;

/// <summary>
/// Every comment removed - `//` to the line end, `{ }` and `(* *)` - except
/// compiler directives (`{$...}`); string literals are left alone. A header
/// joined onto one line must not carry a `//` comment into the middle of it
/// (E2029). ALineOnly: the `//` ones only - a brace comment is harmless on
/// one line, and generated text keeps what the user wrote.
/// </summary>
function StripComments(const AText: string;
  ALineOnly: Boolean = False): string;

/// <summary>
/// A header's text as generated code writes it: `//` comments stripped,
/// whitespace runs to one space, no blank before a separator.
/// </summary>
function CleanHeaderText(const AText: string): string;

/// <summary>
/// A header longer than dcc accepts on one line (1023 characters, F2069) -
/// or near it - broken after every parameter's `;`, continuation lines
/// indented by two. Any other header comes back unchanged.
/// </summary>
function WrapLongHeader(const AHeader, AEol: string): string;

/// <summary>
/// Every simple alias the unit declares - `TInt = Integer`, not `type
/// Integer` (a distinct type) and not a class or a generic - mapped to what
/// it names. The caller frees the dictionary.
/// </summary>
function TypeAliasesOf(const ATree: TPasTree): TTypeAliases;

/// <summary>
/// A type's text as an identity: comments and unit qualifiers dropped
/// (`System.Integer` is `integer`), lowercased, aliases resolved, blanks only
/// between two identifiers.
/// </summary>
function NormTypeText(const AText: string; AAliases: TTypeAliases): string;

/// <summary>
/// The raw text after a routine's name up to the end of its header: the
/// parameter list and the result type, no directives, no body.
/// </summary>
function HeaderTailText(const ATree: TPasTree; ARoutine,
  ANameLast: Integer): string;

/// <summary>
/// A header tail (comments already stripped) split into the text inside its
/// parentheses and its result type. AHasList is False when it has no
/// parameter list at all.
/// </summary>
procedure SplitHeaderTail(const ATail: string; out AParams, AResult: string;
  out AHasList: Boolean);

/// <summary>
/// A parameter list's inside split at its top-level semicolons, one entry
/// per group as written (`const A, B: string = ''`), trimmed.
/// </summary>
function SplitParamGroups(const AParams: string): TArray<string>;

{ THE ONE REPAIR THIS FEATURE MAKES to a buffer it cannot parse: a missing
  semicolon. `property XX: Integer` with the `;` not yet typed is the shape
  the key gets pressed on, and refusing it would be refusing the common case -
  but generating from the broken tree is worse than refusing, because an
  unterminated declaration swallows the rest of the class and every
  implementation in the unit stops being one (measured 2026-08-23: 1339 lines
  of bodies for methods that all had them, two insertions landing inside an
  unrelated routine).

  ONE `;` per call, at AVisIndex - the position of the parser's FIRST
  diagnostic - inserted after the token BEFORE it, which is where it was
  missing from. The caller then PARSES AGAIN and only proceeds on a clean
  tree, which is what makes this safe: the repair is a guess, and a guess that
  did not work does not produce a clean parse. Not keyed on the diagnostic's
  message, because the parser does not blame the semicolon for its absence -
  `property XX: Integer` followed by `end` reads to it as a missing property
  specifier.

  ALine/ACol are in ATEXT's coordinates (which, after the first repair, is no
  longer the buffer's - see MapColToOriginal). False when the token before is
  in an $I include: the text we hold is the main file's, and rewriting a
  different file from here is not this feature's business. }
function TrySemicolonRepair(const ATree: TPasTree; AVisIndex: Integer;
  const AText: string; out ARepaired: string;
  out ALine, ACol: Integer): Boolean;

{ A column in the repaired text, back in the original buffer's coordinates:
  every `;` inserted earlier on that line shifted it right by one. }
function MapColToOriginal(ALine, ACol: Integer;
  const ARepairs: TArray<TLspClassEdit>): Integer;

{ Folds the repairs into an answer computed from the REPAIRED text: every
  position the answer carries is in repaired coordinates, and the client
  applies everything to the ORIGINAL buffer, so each column has to lose the
  semicolons inserted before it on its own line. The repairs then join the
  list, and CompareClassEdits fixes the order where several land at ONE
  position - which a bare property's three edits all do. }
procedure MergeSemicolonRepairs(var AAnswer: TLspClassCompleteAnswer;
  const ARepairs: TArray<TLspClassEdit>);

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Defaults,
  PasTree.Types,
  PasTree.Preprocessor;

type
  TDeclCandidate = record
    Key: string;        // chain.name(types) - see RoutineKey
    NameOnly: string;   // chain.name - what a body with no parameter list
                        // is matched by
    TypeKey: string;    // TypeKeyOf(chain) - '' for a free
                        // routine; what the caret's scope is matched against
    Name: string;       // display name, qualified for a method
    Header: string;     // 'procedure TFoo.Bar(const A: string): string;'
    OrderTok: Integer;  // the declaration's first visible token
    // Tie-break for the sort below. Two generated accessors of ONE property
    // share its token, and the sort is not stable - without this the setter
    // could be emitted before the getter, which is not the order anyone
    // writes them in.
    Seq: Integer;
    Chain: string;      // the type as the body qualifies it, `TStack<T>`;
                        // '' for a free routine - the `{ TFoo }` comment
    NameLower: string;  // the routine's own name, what alphabetical sorts by
    // The body's one line, '' = the indented empty line the caret goes to.
    // A generated setter of a field-backed property writes the field, as the
    // native command does.
    BodyLine: string;
  end;

  { An EXISTING body, as the two points a new one can be inserted at. Main
    file only: a body in an $I include is not in the buffer being edited. }
  TImplSite = record
    Key: string;
    TypeKey: string;     // '' = a free routine
    NameLower: string;
    OrderVis: Integer;   // file order
    // Column 1 of its first line - the comment lines directly above it
    // included, since a doc comment belongs to the routine it sits on.
    BeforeLine: Integer;
    // Just past its closing `end;`.
    AfterLine, AfterCol: Integer;
    // The raw tokens of the main file the two points stand at: the first one
    // of BeforeLine, and the one AfterLine/AfterCol is the end of. What the
    // conditional blocks around a point are counted from (CondDepthAt).
    BeforeTok, AfterTok: Integer;
  end;

  { An ORPHAN implementation: `procedure TFoo.Bar;` written in the
    implementation section with no matching declaration in TFoo - the mirror
    image of TDeclCandidate, computed while walking the SAME implementations
    that feed LImpls and filtered once every declaration in the unit has been
    seen (arena order is allocation order, not source order, so the real
    declaration can sit after this implementation in ATree.Nodes). Native
    Delphi's Ctrl+Shift+C writes the declaration back in this case; ours must
    too, for parity. }
  TOrphanCandidate = record
    Key: string;      // RoutineKey - a real declaration with this key cancels
                       // the candidate
    NameOnly: string; // ... and with this one, when the body is Bare
    Bare: Boolean;    // the body has no parameter list at all
    TypeKey: string;  // TypeKeyOf(chain) - which type to add to
    Header: string;   // the member declaration line, semicolon-terminated
    // 0-based offset of the routine NAME within Header - where the caret
    // goes, the same spot Go To Definition / Go To Implementation land on
    // (the identifier, not the `procedure` in front of it; live check,
    // 2026-09-05). Once several orphans of one type are joined into one
    // Header, this stays the FIRST one's.
    NameOffset: Integer;
  end;

{ ---- small tree helpers (all read-only over the arena) -------------------- }

function ChildOfKind(const ATree: TPasTree; ANode: Integer;
  AKind: TPasNodeKind): Integer;
begin
  Result := NIL_NODE;
  if (ANode < 0) or (ANode > High(ATree.Nodes)) then
    Exit;
  Result := ATree.Nodes[ANode].FirstChild;
  while Result <> NIL_NODE do
  begin
    if ATree.Nodes[Result].Kind = AKind then
      Exit;
    Result := ATree.Nodes[Result].NextSibling;
  end;
end;

{ The routine's NAME, as the parser actually builds it: a chain of nkIdent
  SEGMENTS (`TFoo` `.` `Bar`), each optionally followed by its own
  nkGenericParams. There is no single "name node" to point at - reading only
  the first child is what made `procedure TBase.Done;` key as `TBase`, so
  every implemented method looked unimplemented (first live run, 2026-08-23).

  A DOT is what continues the chain, and that test matters: the result type of
  `function Foo: Integer` is an nkIdent child too, adjacent in kind and
  indistinguishable from a name segment by anything except the ':' in front of
  it. So the walk only takes another segment when the token right after the
  current one is a dot.

  AFirstVis/ALastVis span the whole name including generic parameters, so the
  caller can slice both the name and everything after it. }
function RoutineName(const ATree: TPasTree; ARoutine: Integer;
  out AFirstVis, ALastVis: Integer;
  out ASegments: TArray<string>): Boolean;
var
  LChild: Integer;
begin
  Result := False;
  ASegments := nil;
  AFirstVis := -1;
  ALastVis := -1;
  LChild := ATree.Nodes[ARoutine].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkAttrGroup:
        ;   // attributes precede the name and are not part of it
      nkIdent:
        begin
          // A second or later segment only continues the name if a dot got us
          // here; otherwise this nkIdent is the result type and the name ended.
          if (ALastVis >= 0) and (RawSpan(ATree, ALastVis + 1,
            ALastVis + 1) <> '.') then
            Break;
          if AFirstVis < 0 then
            AFirstVis := ATree.NodeLeftmostVis(LChild);
          ALastVis := ATree.Nodes[LChild].LastToken;
          ASegments := ASegments + [ATree.NodeSpanText(LChild)];
          Result := True;
        end;
      nkGenericParams:
        begin
          // The name's own type parameters - `TStack<T>.Push` or
          // `procedure Map<U>` - but only when they sit right against it.
          if (ALastVis < 0) or
             (ATree.NodeLeftmostVis(LChild) <> ALastVis + 1) then
            Break;
          ALastVis := ATree.Nodes[LChild].LastToken;
          if Length(ASegments) > 0 then
            ASegments[High(ASegments)] := ASegments[High(ASegments)] +
              ATree.NodeSpanText(LChild);
        end;
    else
      Break;   // parameters, result type, directives, body
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ Raw source text between two VISIBLE token indices, inclusive. '' when the
  span is degenerate or crosses files (a declaration split over an $I include
  - not worth reconstructing, same call the AST's own NodeSpanText makes). }
function RawSpan(const ATree: TPasTree; AFromVis, AToVis: Integer): string;
var
  LFrom, LTo: TPasVisibleToken;
begin
  Result := '';
  if (AFromVis < 0) or (AToVis < AFromVis) or
     (AToVis > High(ATree.Source.Visible)) then
    Exit;
  LFrom := ATree.Source.Visible[AFromVis];
  LTo := ATree.Source.Visible[AToVis];
  if LFrom.FileId <> LTo.FileId then
    Exit;
  with ATree.Source.Files[LFrom.FileId] do
    Result := Copy(Source, Tokens[LFrom.TokenIndex].Start + 1,
      Tokens[LTo.TokenIndex].EndPos - Tokens[LFrom.TokenIndex].Start);
end;

{ Whitespace runs to one space, so a parameter list written across three lines
  becomes one line in the generated header - which is what a reader of the
  implementation section expects, and what the native completion does. }
function Flatten(const AText: string): string;
var
  LIdx: Integer;
  LSpace: Boolean;
begin
  Result := '';
  LSpace := False;
  for LIdx := 1 to Length(AText) do
    if CharInSet(AText[LIdx], [#9, #10, #13, ' ']) then
      LSpace := Result <> ''
    else
    begin
      if LSpace then
        Result := Result + ' ';
      LSpace := False;
      Result := Result + AText[LIdx];
    end;
end;

{ `TDemoStack<T>` -> `tdemostack`: a key must not care about the type
  parameters, because the declaration writes `<T>` on the class and the
  implementation writes it again on the qualified name. }
function StripGenerics(const AText: string): string;
var
  LIdx, LDepth: Integer;
begin
  Result := '';
  LDepth := 0;
  for LIdx := 1 to Length(AText) do
    if AText[LIdx] = '<' then
      Inc(LDepth)
    else if AText[LIdx] = '>' then
    begin
      if LDepth > 0 then
        Dec(LDepth);
    end
    else if LDepth = 0 then
      Result := Result + AText[LIdx];
end;

{ `Get<T: TStripeObject; U>` -> `Get<T, U>`: type parameters without their
  constraints. A generic METHOD's declaration carries them and its body
  usually does not (`function TStripeService.RetrieveStripeObject<T>(...)`),
  so a key built from the text as written made every such method look
  unimplemented AND its body look undeclared - one press added a second
  declaration and a second body (the client group, 2026-10-09). Constraints are not
  part of the identity, and they are not written in an implementation's
  header, so a generated one drops them too. The parameters themselves stay:
  `Foo<T>` and `Foo<T, U>` are different overloads.

  Inside the brackets a `:` starts a constraint, which runs to the `;` that
  separates the next parameter group or to the closing `>` - its own commas
  (`class, constructor`) and nested brackets (`IComparer<T>`) included. }
function StripConstraints(const AText: string): string;
var
  LIdx, LDepth: Integer;
  LSkip: Boolean;
begin
  Result := '';
  LDepth := 0;
  LSkip := False;
  for LIdx := 1 to Length(AText) do
  begin
    case AText[LIdx] of
      '<':
        begin
          Inc(LDepth);
          if LSkip then
            Continue;
        end;
      '>':
        begin
          Dec(LDepth);
          if LSkip and (LDepth >= 1) then
            Continue;
          if LSkip then
            Result := Result.TrimRight;
          LSkip := False;
        end;
      ':':
        if LDepth = 1 then
        begin
          LSkip := True;
          Continue;
        end;
      ';':
        if LDepth = 1 then
        begin
          LSkip := False;
          Result := Result.TrimRight + ', ';
          Continue;
        end;
    end;
    if not LSkip then
      Result := Result + AText[LIdx];
  end;
end;

{ A routine's own name as a key: no constraints, no case, no blanks. }
function NameKey(const AName: string): string;
begin
  Result := LowerCase(StripConstraints(AName)).Replace(' ', '', [rfReplaceAll]);
end;

{ The parameter list as an IDENTITY: one entry per declared argument (a
  `const A, B: string` is two), each the argument's TYPE text, lowercased and
  space-free. Names are deliberately NOT in the key - a user mid-edit may have
  renamed a parameter in one of the two places, and the honest reading of that
  is still "this routine is implemented". }
{ One parameter's contribution to the key, from its SOURCE TEXT: the type,
  once per name it declares. `const A, B: string = ''` -> `string;string;`.

  Text, not node kinds, and that is the whole point. A parameter's children are
  [attrs] name+ [type] [default], and the TYPE of `A: Integer` is an nkIdent
  exactly like the name is - so "the first child that is not a name" reads
  `Integer` as a second name and the DEFAULT VALUE as the type. That is not a
  hypothetical: it made `function Bar(A: Integer; const S: string = '')` key
  differently from its own implementation (which may not repeat the default),
  and the first live run generated a duplicate body for a routine that had one
  (2026-08-23). The colon is what separates names from type, and the `=` is
  where the default starts; both are in the text and neither is in the kinds. }
function ParamEntry(const ARawText: string; AAliases: TTypeAliases): string;
var
  LIdx, LDepth, LColon, LEq, LNames: Integer;
  LNamesText, LTypeText, AText: string;
begin
  Result := '';
  AText := StripComments(ARawText);
  // Cut the default off first: it belongs to the declaration alone.
  LDepth := 0;
  LEq := 0;
  LColon := 0;
  for LIdx := 1 to Length(AText) do
  begin
    case AText[LIdx] of
      '(', '[', '<': Inc(LDepth);
      ')', ']', '>': Dec(LDepth);
      ':':
        if (LDepth = 0) and (LEq = 0) then
          LColon := LIdx;   // the LAST top-level colon is the type separator
      '=':
        if (LDepth = 0) and (LEq = 0) then
          LEq := LIdx;
    end;
  end;
  if LEq > 0 then
    LNamesText := Copy(AText, 1, LEq - 1)
  else
    LNamesText := AText;
  if (LColon > 0) and (LColon <= Length(LNamesText)) then
  begin
    LTypeText := Copy(LNamesText, LColon + 1, MaxInt);
    LNamesText := Copy(LNamesText, 1, LColon - 1);
  end
  else
    LTypeText := '';   // an untyped `var X` - legal, and its own type
  // `System.Integer` and `Integer`, `TInt` and `Integer` when the unit says
  // `TInt = Integer`: one type, and dcc takes either spelling in the body.
  // Compared as text they made a body unrecognized - a second body and a
  // second declaration, E2004 (the 2026-12-11 audit).
  LTypeText := NormTypeText(LTypeText, AAliases);
  // One entry per NAME: `const A, B: string` is two arguments.
  LNames := 1;
  for LIdx := 1 to Length(LNamesText) do
    if LNamesText[LIdx] = ',' then
      Inc(LNames);
  while LNames > 0 do
  begin
    Result := Result + LTypeText + ';';
    Dec(LNames);
  end;
end;

function ParamsKey(const ATree: TPasTree; ARoutine: Integer;
  AAliases: TTypeAliases): string;
var
  LParams, LParam: Integer;
begin
  Result := '';
  LParams := ChildOfKind(ATree, ARoutine, nkParams);
  if LParams = NIL_NODE then
    Exit;
  LParam := ATree.Nodes[LParams].FirstChild;
  while LParam <> NIL_NODE do
  begin
    if ATree.Nodes[LParam].Kind = nkParam then
      Result := Result + ParamEntry(ATree.NodeSpanText(LParam), AAliases);
    LParam := ATree.Nodes[LParam].NextSibling;
  end;
end;

{ The same key from a parameter list's TEXT - for an accessor this unit
  generates, which has no node yet. }
function ParamsKeyOfText(const AParams: string; AAliases: TTypeAliases): string;
var
  LGroup: string;
begin
  Result := '';
  for LGroup in SplitParamGroups(AParams) do
    Result := Result + ParamEntry(LGroup, AAliases);
end;

{ ---- text of generated headers -------------------------------------------- }

function DocumentEol(const ATree: TPasTree): string;
var
  LSource: string;
  LAt: Integer;
begin
  Result := sLineBreak;
  if Length(ATree.Source.Files) = 0 then
    Exit;
  LSource := ATree.Source.Files[0].Source;
  LAt := Pos(#10, LSource);
  if LAt = 0 then
    Exit;
  if (LAt > 1) and (LSource[LAt - 1] = #13) then
    Result := #13#10
  else
    Result := #10;
end;

function StripComments(const AText: string; ALineOnly: Boolean): string;
var
  LIdx, LLen: Integer;
  LChar: Char;
begin
  Result := '';
  LIdx := 1;
  LLen := Length(AText);
  while LIdx <= LLen do
  begin
    LChar := AText[LIdx];
    if LChar = '''' then
    begin
      // A literal through its closing quote; `''` inside reads as two
      // literals back to back, which copies it just the same.
      Result := Result + LChar;
      Inc(LIdx);
      while LIdx <= LLen do
      begin
        Result := Result + AText[LIdx];
        Inc(LIdx);
        if AText[LIdx - 1] = '''' then
          Break;
      end;
      Continue;
    end;
    if (LChar = '/') and (LIdx < LLen) and (AText[LIdx + 1] = '/') then
    begin
      while (LIdx <= LLen) and not CharInSet(AText[LIdx], [#10, #13]) do
        Inc(LIdx);
      Result := Result + ' ';
      Continue;
    end;
    if (LChar = '{') and not ALineOnly and
       not ((LIdx < LLen) and (AText[LIdx + 1] = '$')) then
    begin
      while (LIdx <= LLen) and (AText[LIdx] <> '}') do
        Inc(LIdx);
      Inc(LIdx);
      Result := Result + ' ';
      Continue;
    end;
    if (LChar = '(') and not ALineOnly and (LIdx < LLen) and
       (AText[LIdx + 1] = '*') and
       not ((LIdx + 1 < LLen) and (AText[LIdx + 2] = '$')) then
    begin
      Inc(LIdx, 2);
      while (LIdx < LLen) and
            not ((AText[LIdx] = '*') and (AText[LIdx + 1] = ')')) do
        Inc(LIdx);
      Inc(LIdx, 2);
      Result := Result + ' ';
      Continue;
    end;
    Result := Result + LChar;
    Inc(LIdx);
  end;
end;

{ No blank in front of a separator or a closing bracket, none after an
  opening one - the blanks a stripped comment leaves behind (a brace comment
  between `A: Integer` and its `;` leaves `A: Integer ;`). Outside string
  literals only. }
function TidySeparators(const AText: string): string;
var
  LIdx: Integer;
  LQuote: Boolean;
begin
  Result := '';
  LQuote := False;
  for LIdx := 1 to Length(AText) do
  begin
    if LQuote then
    begin
      Result := Result + AText[LIdx];
      if AText[LIdx] = '''' then
        LQuote := False;
      Continue;
    end;
    case AText[LIdx] of
      '''':
        LQuote := True;
      ' ':
        if ((LIdx < Length(AText)) and
            CharInSet(AText[LIdx + 1], [';', ',', ')', ']'])) or
           Result.EndsWith('(') or Result.EndsWith('[') then
          Continue;
    end;
    Result := Result + AText[LIdx];
  end;
end;

function CleanHeaderText(const AText: string): string;
var
  LStripped: string;
begin
  LStripped := StripComments(AText, {ALineOnly} True);
  Result := Flatten(LStripped);
  // Only where a comment went: a header the user spaced their own way is
  // copied as they spaced it.
  if LStripped <> AText then
    Result := TidySeparators(Result);
end;

const
  { dcc stops at 1023 characters a line (F2069); a header that long is broken
    after each parameter instead. Short of the limit, because the line the
    header lands on also carries an indent. }
  cMaxHeaderLine = 1000;

function WrapLongHeader(const AHeader, AEol: string): string;
var
  LIdx, LDepth: Integer;
  LQuote: Boolean;
begin
  if Length(AHeader) <= cMaxHeaderLine then
    Exit(AHeader);
  Result := '';
  LDepth := 0;
  LQuote := False;
  LIdx := 1;
  while LIdx <= Length(AHeader) do
  begin
    Result := Result + AHeader[LIdx];
    if LQuote then
    begin
      if AHeader[LIdx] = '''' then
        LQuote := False;
    end
    else
      case AHeader[LIdx] of
        '''':
          LQuote := True;
        '(', '[':
          Inc(LDepth);
        ')', ']':
          Dec(LDepth);
        ';':
          if LDepth = 1 then
          begin
            Result := Result + AEol + '  ';
            while (LIdx < Length(AHeader)) and (AHeader[LIdx + 1] = ' ') do
              Inc(LIdx);
          end;
      end;
    Inc(LIdx);
  end;
end;

function IsIdentStart(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['A'..'Z', 'a'..'z', '_', '&']) or
    (Ord(AChar) >= 128);
end;

function IsIdentChar(AChar: Char): Boolean;
begin
  Result := IsIdentStart(AChar) or CharInSet(AChar, ['0'..'9']);
end;

function NormTypeText(const AText: string; AAliases: TTypeAliases): string;
var
  LText, LIdent, LTarget: string;
  LIdx, LEnd, LNext, LHops: Integer;
  LPrevIdent: Boolean;
begin
  LText := StripComments(AText);
  Result := '';
  LPrevIdent := False;
  LIdx := 1;
  while LIdx <= Length(LText) do
  begin
    if IsIdentStart(LText[LIdx]) then
    begin
      LEnd := LIdx;
      while (LEnd <= Length(LText)) and IsIdentChar(LText[LEnd]) do
        Inc(LEnd);
      LIdent := LowerCase(Copy(LText, LIdx, LEnd - LIdx)).Replace('&', '');
      LNext := LEnd;
      while (LNext <= Length(LText)) and
            CharInSet(LText[LNext], [' ', #9, #10, #13]) do
        Inc(LNext);
      // A qualifier - `System.` in `System.Integer` - is dropped with its
      // dot: the identity is the type's own name.
      if (LNext <= Length(LText)) and (LText[LNext] = '.') then
      begin
        LIdx := LNext + 1;
        Continue;
      end;
      if Assigned(AAliases) then
      begin
        LHops := 0;
        while (LHops < 8) and AAliases.TryGetValue(LIdent, LTarget) do
        begin
          LIdent := LTarget;
          Inc(LHops);
        end;
      end;
      if LPrevIdent then
        Result := Result + ' ';
      Result := Result + LIdent;
      LPrevIdent := True;
      LIdx := LEnd;
      Continue;
    end;
    if not CharInSet(LText[LIdx], [' ', #9, #10, #13]) then
    begin
      Result := Result + LowerCase(LText[LIdx]);
      LPrevIdent := False;
    end;
    Inc(LIdx);
  end;
end;

function IsDottedIdent(const AText: string): Boolean;
var
  LIdx: Integer;
  LAtStart: Boolean;
begin
  Result := False;
  LAtStart := True;
  for LIdx := 1 to Length(AText) do
    if LAtStart then
    begin
      if not IsIdentStart(AText[LIdx]) then
        Exit;
      LAtStart := False;
    end
    else if AText[LIdx] = '.' then
      LAtStart := True
    else if not IsIdentChar(AText[LIdx]) then
      Exit;
  Result := (AText <> '') and not LAtStart;
end;

function TypeAliasesOf(const ATree: TPasTree): TTypeAliases;
const
  // `TFoo = class;` and friends: a forward declaration, not an alias.
  cNotAliases: array[0..11] of string = ('class', 'interface',
    'dispinterface', 'record', 'object', 'packed', 'set', 'array', 'file',
    'type', 'procedure', 'function');
var
  LIdx, LEq: Integer;
  LText, LLeft, LRight, LTarget: string;
begin
  Result := TTypeAliases.Create;
  for LIdx := 0 to High(ATree.Nodes) do
  begin
    if ATree.Nodes[LIdx].Kind <> nkTypeDecl then
      Continue;
    if ChildOfKind(ATree, LIdx, nkGenericParams) <> NIL_NODE then
      Continue;
    LText := Trim(StripComments(ATree.NodeSpanText(LIdx)));
    LEq := Pos('=', LText);
    if LEq = 0 then
      Continue;
    LLeft := Trim(Copy(LText, 1, LEq - 1));
    LRight := Trim(Copy(LText, LEq + 1, MaxInt));
    if LRight.EndsWith(';') then
      LRight := Trim(Copy(LRight, 1, Length(LRight) - 1));
    if (Pos('.', LLeft) > 0) or not IsDottedIdent(LLeft) or
       not IsDottedIdent(LRight) then
      Continue;
    LTarget := NormTypeText(LRight, nil);
    if MatchText(LTarget, cNotAliases) then
      Continue;
    LLeft := LowerCase(LLeft).Replace('&', '');
    if LLeft <> LTarget then
      Result.AddOrSetValue(LLeft, LTarget);
  end;
end;

function HeaderTailText(const ATree: TPasTree; ARoutine,
  ANameLast: Integer): string;
var
  LChild, LTailEnd: Integer;
begin
  Result := '';
  LTailEnd := ANameLast;
  LChild := ATree.Nodes[ARoutine].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkRoutineBody, nkDirective, nkAttrGroup: ;
    else
      if (ATree.NodeLeftmostVis(LChild) > ANameLast) and
         (ATree.Nodes[LChild].LastToken > LTailEnd) then
        LTailEnd := ATree.Nodes[LChild].LastToken;
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
  if LTailEnd > ANameLast then
    Result := RawSpan(ATree, ANameLast + 1, LTailEnd);
end;

procedure SplitHeaderTail(const ATail: string; out AParams, AResult: string;
  out AHasList: Boolean);
var
  LText: string;
  LIdx, LDepth: Integer;
  LQuote: Boolean;
begin
  AParams := '';
  AResult := '';
  AHasList := False;
  LText := Trim(ATail);
  if LText.StartsWith('(') then
  begin
    AHasList := True;
    LDepth := 0;
    LQuote := False;
    for LIdx := 1 to Length(LText) do
    begin
      if LQuote then
      begin
        if LText[LIdx] = '''' then
          LQuote := False;
        Continue;
      end;
      case LText[LIdx] of
        '''':
          LQuote := True;
        '(', '[':
          Inc(LDepth);
        ')', ']':
          begin
            Dec(LDepth);
            if LDepth = 0 then
            begin
              AParams := Trim(Copy(LText, 2, LIdx - 2));
              LText := Trim(Copy(LText, LIdx + 1, MaxInt));
              Break;
            end;
          end;
      end;
    end;
  end;
  if LText.StartsWith(':') then
    AResult := Trim(Copy(LText, 2, MaxInt));
end;

function SplitParamGroups(const AParams: string): TArray<string>;
var
  LIdx, LDepth, LStart: Integer;
  LQuote: Boolean;
  LPiece: string;
begin
  Result := nil;
  LDepth := 0;
  LQuote := False;
  LStart := 1;
  for LIdx := 1 to Length(AParams) + 1 do
  begin
    if LIdx <= Length(AParams) then
    begin
      if LQuote then
      begin
        if AParams[LIdx] = '''' then
          LQuote := False;
        Continue;
      end;
      case AParams[LIdx] of
        '''':
          begin
            LQuote := True;
            Continue;
          end;
        '(', '[':
          begin
            Inc(LDepth);
            Continue;
          end;
        ')', ']':
          begin
            Dec(LDepth);
            Continue;
          end;
        ';':
          if LDepth <> 0 then
            Continue;
      else
        Continue;
      end;
    end;
    LPiece := Trim(Copy(AParams, LStart, LIdx - LStart));
    if LPiece <> '' then
      Result := Result + [LPiece];
    LStart := LIdx + 1;
  end;
end;

{ A type chain as an identity: lowercase, no blanks, and each type
  parameter list reduced to its COUNT - `TMap<K, V>.TNode<N>` ->
  `tmap<2>.tnode<1>`. The count and not nothing: `TSameName` and
  `TSameName<T>` are two types, and keyed alike the body of one was taken
  for the other's (the 2026-12-11 audit). The count and not the names: the
  declaration and the body may name the parameters differently. }
function TypeKeyOf(const AChain: string): string;
var
  LIdx, LDepth, LArgs: Integer;
begin
  Result := '';
  LDepth := 0;
  LArgs := 0;
  for LIdx := 1 to Length(AChain) do
    case AChain[LIdx] of
      '<':
        begin
          if LDepth = 0 then
            LArgs := 1;
          Inc(LDepth);
        end;
      '>':
        begin
          Dec(LDepth);
          if LDepth = 0 then
            Result := Result + '<' + IntToStr(LArgs) + '>';
        end;
      ',', ';':
        if LDepth = 1 then
          Inc(LArgs);
      ' ', #9, #10, #13:
        ;
    else
      if LDepth = 0 then
        Result := Result + LowerCase(AChain[LIdx]);
    end;
end;

{ The parameter list as the IMPLEMENTATION must write it: the declaration's
  own text with every default value removed. Delphi requires the defaults to
  appear in the interface ONLY (E2226), so copying the declaration verbatim -
  as the first version did - produces a header that does not compile.

  A default ends only at the depth it started at. A set or open-array default
  has brackets and commas of its own - `const A: TArray<string> = []` - and
  ending the skip at ANY `]` wrote `const A: TArray<string>]` (the client group's
  TStripeService, 2026-10-09); `= [1, 2]` would have resumed at its comma. }
function StripDefaults(const AText: string): string;
var
  LIdx, LDepth, LSkipDepth: Integer;
  LSkipping: Boolean;
  LQuote: Boolean;
begin
  Result := '';
  LDepth := 0;
  LSkipDepth := 0;
  LSkipping := False;
  LQuote := False;
  for LIdx := 1 to Length(AText) do
  begin
    if LQuote then
    begin
      // Inside a string literal nothing is punctuation - a default of ');'
      // must not be read as the end of the parameter list.
      if not LSkipping then
        Result := Result + AText[LIdx];
      if AText[LIdx] = '''' then
        LQuote := False;
      Continue;
    end;
    case AText[LIdx] of
      '''':
        begin
          LQuote := True;
          if not LSkipping then
            Result := Result + AText[LIdx];
          Continue;
        end;
      '(', '[':
        Inc(LDepth);
      ')', ']':
        begin
          Dec(LDepth);
          // The parameter ended with its list - a bracket of the default's
          // own closes deeper and is skipped with the rest of it.
          if LSkipping and (LDepth < LSkipDepth) then
            LSkipping := False;
        end;
      ';', ',':
        if LSkipping and (LDepth = LSkipDepth) then
          LSkipping := False;   // the next parameter starts
      '=':
        if (LDepth > 0) and not LSkipping then
        begin
          LSkipping := True;
          LSkipDepth := LDepth;
          Continue;
        end;
    end;
    if not LSkipping then
    begin
      // `A: Integer = 7` loses its default and would keep the space in front
      // of it: `(A: Integer )`. Nothing in a signature ever wants a space
      // before a separator, so drop it as the separator goes in.
      if CharInSet(AText[LIdx], [')', ']', ';', ',']) and
         Result.EndsWith(' ') then
        Result := Result.TrimRight;
      Result := Result + AText[LIdx];
    end;
  end;
end;

function MakeKey(const AChain, AName, AParams: string): string;
begin
  Result := TypeKeyOf(AChain) + '.' + NameKey(AName) + '(' + AParams + ')';
end;

{ A body that leaves its parameter list out: nothing after the name, not
  even a result type - `function TFoo.Bar: Integer;` over a declaration with
  parameters is E2037, a different routine, while `function TFoo.Bar;` is its
  body (dcc 37.0). }
function IsBareBody(const ATree: TPasTree; ARoutine,
  ANameLast: Integer): Boolean;
begin
  Result := Trim(StripComments(HeaderTailText(ATree, ARoutine,
    ANameLast))) = '';
end;

{ The routine word - `procedure`, `function`, `constructor`, `operator` -
  lowercased; what is in front of it (attributes) is not. }
function RoutineWord(const ATree: TPasTree; ARoutine,
  ANameFirst: Integer): string;
var
  LParts: TArray<string>;
begin
  Result := '';
  LParts := LowerCase(Flatten(StripComments(RawSpan(ATree,
    ATree.NodeLeftmostVis(ARoutine), ANameFirst - 1)))).Split([' ']);
  if Length(LParts) > 0 then
    Result := LParts[High(LParts)];
end;

{ A routine's full identity, and in ANameOnly the part of it without the
  parameters - what a body that leaves its parameter list out (`procedure
  TFoo.Bar;`, legal for a routine that is not overloaded) is matched by.

  Two additions to chain + name + parameter types, each a pair dcc keeps
  apart and the key did not (the 2026-12-11 audit, E2065 each): `class
  constructor Create` and `constructor Create` are two routines, so a class
  constructor or destructor carries `class` in its name; and a conversion
  operator may be overloaded by its result alone (`Implicit(const A: TRec):
  Integer` and `...: string`), so an operator carries its result type. }
function RoutineKey(const ATree: TPasTree; ARoutine, ANameFirst,
  ANameLast: Integer; const AChain, AName: string; AAliases: TTypeAliases;
  out ANameOnly: string): string;
var
  LWord, LParams, LResult: string;
  LHasList: Boolean;
begin
  LWord := RoutineWord(ATree, ARoutine, ANameFirst);
  ANameOnly := TypeKeyOf(AChain) + '.';
  if (ATree.Nodes[ARoutine].Aux = 1) and
     ((LWord = 'constructor') or (LWord = 'destructor')) then
    ANameOnly := ANameOnly + 'class ';
  ANameOnly := ANameOnly + NameKey(AName);
  Result := ANameOnly + '(' + ParamsKey(ATree, ARoutine, AAliases) + ')';
  if LWord = 'operator' then
  begin
    SplitHeaderTail(StripComments(HeaderTailText(ATree, ARoutine, ANameLast)),
      LParams, LResult, LHasList);
    Result := Result + ':' + NormTypeText(LResult, AAliases);
  end;
end;

{ The enclosing type's name as the implementation must qualify it, generic
  parameters included: `TDemoStack<T>`. '' when the routine is not a member of
  a type. ASkip is set for the one container that has nothing to implement. }
function TypeChain(const ATree: TPasTree; ARoutine: Integer;
  out ASkip: Boolean): string;
var
  LNode, LDecl, LName, LGeneric: Integer;
  LSegment: string;
begin
  Result := '';
  ASkip := False;
  LNode := ATree.Nodes[ARoutine].Parent;
  while LNode <> NIL_NODE do
  begin
    case ATree.Nodes[LNode].Kind of
      nkInterfaceType:
        begin
          // An interface's methods are implemented by implementors, elsewhere.
          ASkip := True;
          Exit;
        end;
      nkRoutineBody:
        begin
          // A nested declaration - its body belongs inside this body, not at
          // the end of the unit (see the unit header).
          ASkip := True;
          Exit;
        end;
      nkClassType, nkRecordType, nkObjectType, nkHelperType:
        begin
          LDecl := ATree.Nodes[LNode].Parent;
          if (LDecl <> NIL_NODE) and
             (ATree.Nodes[LDecl].Kind = nkTypeDecl) then
          begin
            LName := ChildOfKind(ATree, LDecl, nkIdent);
            if LName <> NIL_NODE then
            begin
              LSegment := ATree.NodeSpanText(LName);
              LGeneric := ChildOfKind(ATree, LDecl, nkGenericParams);
              if LGeneric <> NIL_NODE then
                LSegment := LSegment +
                  Flatten(StripConstraints(ATree.NodeSpanText(LGeneric)));
              // PREPENDED, so a method of a nested type comes out as the
              // implementation must write it: TOuter.TInner.Method.
              if Result = '' then
                Result := LSegment
              else
                Result := LSegment + '.' + Result;
            end;
          end;
        end;
    end;
    LNode := ATree.Nodes[LNode].Parent;
  end;
end;

{ True when the declaration has a directive that means "there is no body
  here": an abstract method, or one implemented outside Pascal. }
function HasNoBodyDirective(const ATree: TPasTree; ARoutine: Integer): Boolean;
var
  LChild: Integer;
  LWord: string;
begin
  Result := False;
  LChild := ATree.Nodes[ARoutine].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if ATree.Nodes[LChild].Kind = nkDirective then
    begin
      LWord := ATree.NodeText(LChild);
      if SameText(LWord, 'abstract') or SameText(LWord, 'external') then
        Exit(True);
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ One half's header, written as the OTHER half must read it: the routine's own
  text with the type name spliced in or taken out.

  Built from the SOURCE SPAN rather than reassembled from the model, for the
  same reason the completion seam reads ItemParamsText instead of rebuilding
  it: whatever the user wrote - default values, `array of const`, an
  attributed parameter, a multiline list - comes back out as they wrote it.

  AKEEPDIRECTIVES IS THE DIRECTION, and the two directions are not symmetric.

  Writing an IMPLEMENTATION (False): NO directives at all. Not one of them is
  required on a body, several are an outright error there (`virtual`,
  `override`, `abstract`, `reintroduce`, `dynamic`, `message`), and the rest -
  `static`, `overload`, `inline`, a calling convention - are at best a
  duplicate of what the declaration already governs. An earlier version
  repeated a "safe" subset and in particular re-emitted `static`, on the
  reasoning that a class static method's body must say so again; it does not
  (Alex, 2026-09-07, and Embarcadero's own class-property example writes
  `class function TMyClass.GetX: Integer;` bare). Native class completion
  writes a bare header too. The declaration is where these words live.

  Writing a DECLARATION from a body (True, the orphan pass): keep every
  directive the body carries. A body may legally carry a calling convention -
  `procedure TFoo.Bar; stdcall;` - and a declaration that omits it does not
  merely lose a word, it declares a different convention to every caller. What
  the body could carry, the declaration must. The same for DEFAULT VALUES:
  a body with no declaration may carry them, and a declaration written
  without them is E2037 against that body (the 2026-12-11 audit); only the
  implementation direction removes them (E2226).

  COMMENTS GO, and a header too long for one line stays on several. The
  parameter list is joined onto one line, and a `//` comment inside it would
  then swallow the rest of the header (E2029); a 24-parameter declaration
  joined is a line dcc refuses (F2069) - WrapLongHeader. }
function BuildHeader(const ATree: TPasTree; ARoutine, ANameFirst,
  ANameLast: Integer; const AChain, AOwnName: string;
  AKeepDirectives: Boolean; const AEol: string;
  out ANameOffset: Integer): string; overload;
var
  LChild, LTailEnd: Integer;
  LHead, LTail, LDirs, LNameText: string;
begin
  Result := '';
  ANameOffset := 0;
  if (ANameFirst < 0) or (ANameLast < ANameFirst) then
    Exit;
  // `procedure ` / `function ` / `constructor ` - the keyword the user wrote.
  LHead := RawSpan(ATree, ATree.NodeLeftmostVis(ARoutine), ANameFirst - 1);
  if LHead = '' then
    Exit;
  // `class` is NOT inside the node's span - the parser consumes it before
  // opening the nkRoutine and records it as Aux=1 - so the implementation
  // header has to put it back, or a class method comes out as an instance one
  // (first live run, 2026-08-23: `class function TBase.Make` lost its class).
  if ATree.Nodes[ARoutine].Aux = 1 then
    LHead := 'class ' + CleanHeaderText(LHead)
  else
    LHead := CleanHeaderText(LHead);
  LHead := LHead + ' ';
  // Parameter list and result type: every child past the name that is not a
  // directive and not a body.
  LTailEnd := ANameLast;
  LDirs := '';
  LChild := ATree.Nodes[ARoutine].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkRoutineBody: ;
      nkDirective:
        if AKeepDirectives then
          LDirs := LDirs + ' ' +
            CleanHeaderText(ATree.NodeSpanText(LChild)) + ';';
    else
      if (ATree.NodeLeftmostVis(LChild) > ANameLast) and
         (ATree.Nodes[LChild].LastToken > LTailEnd) then
        LTailEnd := ATree.Nodes[LChild].LastToken;
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
  LTail := '';
  if LTailEnd > ANameLast then
  begin
    LTail := CleanHeaderText(RawSpan(ATree, ANameLast + 1, LTailEnd));
    if not AKeepDirectives then
      LTail := StripDefaults(LTail);
  end;
  // The name text: the whole dotted span as written, UNLESS the caller hands
  // over just its own last segment - a member DECLARATION does not repeat the
  // type's name the way an implementation must (see ClassCompleteFor's orphan
  // pass, the one caller that does).
  LNameText := AOwnName;
  if LNameText = '' then
    LNameText := Flatten(RawSpan(ATree, ANameFirst, ANameLast));
  // A body's header names its type parameters without their constraints.
  if not AKeepDirectives then
    LNameText := Flatten(StripConstraints(LNameText));
  // Where the NAME starts in the result, 0-based - the column a caret wants,
  // the same one Go To Definition lands on (the identifier, not the keyword
  // in front of it). Past the chain too: `TFoo.Bar` is the implementation's
  // name and `Bar` is what a reader looks for.
  ANameOffset := Length(LHead) + Length(AChain);
  Result := WrapLongHeader(LHead + AChain + LNameText + LTail + ';' + LDirs,
    AEol);
end;

{ The one-result form: an IMPLEMENTATION header, so no directives - see the
  direction note above. }
function BuildHeader(const ATree: TPasTree; ARoutine, ANameFirst,
  ANameLast: Integer; const AChain, AEol: string): string; overload;
var
  LUnused: Integer;
begin
  Result := BuildHeader(ATree, ARoutine, ANameFirst, ANameLast, AChain, '',
    {AKeepDirectives} False, AEol, LUnused);
end;

{ ---- property accessors (the second half of class completion) ------------- }

{ The type's own name as an implementation must qualify it - `TFoo`,
  `TStack<T>` - and '' when ATypeNode is not the definition of a named type. }
function TypeNameOf(const ATree: TPasTree; ATypeNode: Integer): string;
var
  LDecl, LName, LGeneric: Integer;
begin
  Result := '';
  LDecl := ATree.Nodes[ATypeNode].Parent;
  if (LDecl = NIL_NODE) or (ATree.Nodes[LDecl].Kind <> nkTypeDecl) then
    Exit;
  LName := ChildOfKind(ATree, LDecl, nkIdent);
  if LName = NIL_NODE then
    Exit;
  Result := ATree.NodeSpanText(LName);
  LGeneric := ChildOfKind(ATree, LDecl, nkGenericParams);
  if LGeneric <> NIL_NODE then
    Result := Result +
      Flatten(StripConstraints(ATree.NodeSpanText(LGeneric)));
end;

{ Every name the type declares itself: fields, methods, properties, nested
  types and constants. What an accessor specifier is checked against - if the
  name is already here, there is nothing to generate, whatever it names.

  AFromDescendant: the type is an ANCESTOR of the one being completed, and
  its `strict private` members are invisible from there even in one unit -
  `read FHidden` over an ancestor's strict private FHidden is E2168, not a
  name to point at (the 2026-12-11 audit). }
procedure CollectMemberNames(const ATree: TPasTree; ATypeNode: Integer;
  ANames: TDictionary<string, Boolean>; AFromDescendant: Boolean = False);
var
  LChild, LSub, LFirstVis, LLastVis: Integer;
  LSegments: TArray<string>;
  LHidden: Boolean;
begin
  LHidden := False;
  LChild := ATree.Nodes[ATypeNode].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if ATree.Nodes[LChild].Kind = nkVisibility then
      LHidden := AFromDescendant and
        LowerCase(Flatten(ATree.NodeSpanText(LChild))).StartsWith(
          'strict private');
    if LHidden then
    begin
      LChild := ATree.Nodes[LChild].NextSibling;
      Continue;
    end;
    case ATree.Nodes[LChild].Kind of
      nkRoutine:
        if RoutineName(ATree, LChild, LFirstVis, LLastVis, LSegments) and
           (Length(LSegments) > 0) then
          ANames.AddOrSetValue(LowerCase(LSegments[High(LSegments)]), True);
      nkPropertyDecl, nkTypeDecl, nkConstDecl:
        begin
          LSub := ChildOfKind(ATree, LChild, nkIdent);
          if LSub <> NIL_NODE then
            ANames.AddOrSetValue(LowerCase(ATree.NodeSpanText(LSub)), True);
        end;
      nkVarDecl:
        begin
          // A field declaration names one or more fields before its type;
          // the type is an nkIdent too, so the same colon rule as parameters
          // applies - but for a NAME SET, over-collecting the type's name is
          // harmless (it can only make us skip generating something that
          // would have collided anyway).
          LSub := ATree.Nodes[LChild].FirstChild;
          while LSub <> NIL_NODE do
          begin
            if ATree.Nodes[LSub].Kind = nkIdent then
              ANames.AddOrSetValue(LowerCase(ATree.NodeSpanText(LSub)), True);
            LSub := ATree.Nodes[LSub].NextSibling;
          end;
        end;
      nkVarSec:
        // A `var` or `class var` section inside the type holds its fields
        // one level down; without this, `read FCount` on a class var would
        // declare FCount a second time.
        CollectMemberNames(ATree, LChild, ANames, AFromDescendant);
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ The property's declared type, as text. Children are name, [index params],
  [type], specifiers - so the type is the first child that is none of those. }
function PropertyTypeText(const ATree: TPasTree; AProp: Integer): string;
var
  LChild: Integer;
  LSeenName: Boolean;
begin
  Result := '';
  LSeenName := False;
  LChild := ATree.Nodes[AProp].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkPropSpec:
        Exit;   // specifiers start; there was no type
      nkParams, nkAttrGroup:
        ;
      nkIdent:
        if not LSeenName then
          LSeenName := True
        else
          Exit(Flatten(ATree.NodeSpanText(LChild)));
    else
      Exit(Flatten(ATree.NodeSpanText(LChild)));
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ The property's index parameters as a routine's would be written: `[Index:
  Integer]` -> `Index: Integer`, defaults stripped. '' for a plain property. }
function PropertyIndexParams(const ATree: TPasTree; AProp: Integer): string;
var
  LParams: Integer;
begin
  Result := '';
  LParams := ChildOfKind(ATree, AProp, nkParams);
  if LParams = NIL_NODE then
    Exit;
  Result := Flatten(ATree.NodeSpanText(LParams));
  if Result.StartsWith('[') then
    Result := Copy(Result, 2, Length(Result) - 2);
  Result := Trim(StripDefaults('(' + Result + ')'));
  Result := Copy(Result, 2, Length(Result) - 2);
end;

{ Is AName Get/Set-shaped - the half of AccessorDecl's rule that decides a
  METHOD, and the one every other caller has to agree with. }
function IsGetSetShaped(const AName: string): Boolean;
begin
  Result := AName.ToLower.StartsWith('get') or
    AName.ToLower.StartsWith('set');
end;

{ The accessor a specifier names, when the type does not declare it yet.

  WHICH KIND, and the rule is ours rather than the IDE's: a name that starts
  with `Get` or `Set` is a METHOD, anything else is a FIELD. That is what the
  convention every Delphi codebase already follows means, it is predictable
  from the name alone (so the user knows what the key will do before pressing
  it), and it needs no type analysis to decide. `read FFoo` therefore declares
  the field, `read GetFoo` the function. }
function AccessorDecl(const ATree: TPasTree; AProp: Integer;
  const AName, AWord, ATypeText, AIndexParams: string; AForceMethod: Boolean;
  out AIsMethod: Boolean): string;
var
  LClassPrefix, LParams: string;
begin
  // AForceMethod is the interface case: an interface has no fields, so a
  // specifier there can only ever name a method whatever it is called.
  AIsMethod := AForceMethod or IsGetSetShaped(AName);
  if not AIsMethod then
  begin
    Result := AName + ': ' + ATypeText + ';';
    Exit;
  end;
  // A class property's accessors are class STATIC methods - a plain class
  // method is E2355 against it. The `static` is the declaration's alone;
  // AccessorImplHeader takes it back off for the body.
  LClassPrefix := '';
  if ATree.Nodes[AProp].Aux = 1 then
    LClassPrefix := 'class ';
  if SameText(AWord, 'read') then
  begin
    LParams := '';
    if AIndexParams <> '' then
      LParams := '(' + AIndexParams + ')';
    Result := LClassPrefix + 'function ' + AName + LParams + ': ' +
      ATypeText + ';';
  end
  else
  begin
    // The setter takes the index parameters FIRST and the new value last,
    // which is the order the compiler passes them in.
    LParams := 'const Value: ' + ATypeText;
    if AIndexParams <> '' then
      LParams := AIndexParams + '; ' + LParams;
    Result := LClassPrefix + 'procedure ' + AName + '(' + LParams + ');';
  end;
  if LClassPrefix <> '' then
    Result := Result + ' static;';
end;

{ Does the property carry an `index` SPECIFIER (`property X: Integer index 3
  read GetX`)? Then its accessors take the index, and no field can stand in
  for one. }
function HasIndexSpec(const ATree: TPasTree; AProp: Integer): Boolean;
var
  LChild: Integer;
begin
  Result := False;
  LChild := ATree.Nodes[AProp].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if (ATree.Nodes[LChild].Kind = nkPropSpec) and
       SameText(ATree.NodeText(LChild), 'index') then
      Exit(True);
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ The name the property's `read` specifier points at when that reads as a
  FIELD by AccessorDecl's rule - what a generated setter assigns. '' for a
  getter method, a dotted target, or no `read` at all. }
function ReadFieldOf(const ATree: TPasTree; AProp: Integer): string;
var
  LChild, LTarget: Integer;
begin
  Result := '';
  LChild := ATree.Nodes[AProp].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if (ATree.Nodes[LChild].Kind = nkPropSpec) and
       SameText(ATree.NodeText(LChild), 'read') then
    begin
      LTarget := ChildOfKind(ATree, LChild, nkIdent);
      if LTarget <> NIL_NODE then
        Result := Flatten(ATree.NodeSpanText(LTarget));
      if (Pos('.', Result) > 0) or IsGetSetShaped(Result) then
        Result := '';
      Exit;
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ Does the property already say how to read or write it? A property with
  NEITHER is the one class completion has to finish; one with either is the
  author's decision (a read-only property is a design, not an omission) and is
  left exactly as written. A `dispid` counts too: a dispinterface property is
  complete with it alone, and `read`/`write` there is E2231. }
function PropertyHasAccessor(const ATree: TPasTree; AProp: Integer): Boolean;
var
  LChild: Integer;
  LWord: string;
begin
  Result := False;
  LChild := ATree.Nodes[AProp].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if ATree.Nodes[LChild].Kind = nkPropSpec then
    begin
      LWord := ATree.NodeText(LChild);
      if SameText(LWord, 'read') or SameText(LWord, 'write') or
         SameText(LWord, 'readonly') or SameText(LWord, 'writeonly') or
         SameText(LWord, 'dispid') then
        Exit(True);
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ Where ` read GetX write SetX` goes when a property has neither: after the
  type, EXCEPT that `index` must stay in front of `read` (13.1.x fixes the
  specifier order), so an indexed-by-constant property gets them after that.
  0 = the property has no type to hang them off, which is a redeclaration
  (`property X;`) and none of our business. }
function PropertySpecInsertVis(const ATree: TPasTree; AProp: Integer): Integer;
var
  LChild: Integer;
  LSeenName: Boolean;
begin
  Result := 0;
  LSeenName := False;
  LChild := ATree.Nodes[AProp].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkAttrGroup:
        ;
      nkParams:
        ;   // the index PARAMETER list - `[Index: Integer]`, not the `index`
            // specifier; the type still follows it
      nkIdent:
        if not LSeenName then
          LSeenName := True
        else
          Result := ATree.Nodes[LChild].LastToken;   // the type
      nkPropSpec:
        if SameText(ATree.NodeText(LChild), 'index') then
          Result := ATree.Nodes[LChild].LastToken
        else
          Break;   // read/write/stored/... - we are past where these go
    else
      Result := ATree.Nodes[LChild].LastToken;       // a non-ident type
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ The leading whitespace of the line a token sits on - so generated members
  line up with the ones already there instead of with a guess. }
function IndentOfToken(const ATree: TPasTree; AVisIdx: Integer): string;
var
  LVis: TPasVisibleToken;
  LLine, LCol, LIdx: Integer;
  LText: string;
begin
  Result := '';
  if (AVisIdx < 0) or (AVisIdx > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[AVisIdx];
  with ATree.Source.Files[LVis.FileId] do
  begin
    OffsetToLineCol(Tokens[LVis.TokenIndex].Start, LLine, LCol);
    LText := LineText(LLine);
  end;
  for LIdx := 1 to Length(LText) do
    if CharInSet(LText[LIdx], [' ', #9]) then
      Result := Result + LText[LIdx]
    else
      Break;
end;

{ A member declaration's node ends on its TYPE, not on the `;` after it -
  `FNewProvider: Boolean` is the nkVarDecl and the `;` is the parser's, not
  the node's. Anchoring an insertion at the node's last token therefore lands
  BEFORE the semicolon: `FNewProvider: Boolean` + CRLF + `Code: string;` +
  `;` (uaviTypes.pas, 2026-09-05 - a field left unterminated and a `;;` two
  lines down). So step over the `;` when it is there. }
function PastSemicolon(const ATree: TPasTree; AVisIdx: Integer): Integer;
begin
  Result := AVisIdx;
  if RawSpan(ATree, AVisIdx + 1, AVisIdx + 1) = ';' then
    Result := AVisIdx + 1;
end;

{ Where new members go - a method's body-less declaration (the orphan pass)
  exactly as much as a property's synthesized accessor.

  METHODS: the END of the type's last `private` section when it has one (an
  empty one included - right after its keyword); failing that, a NEW
  `private` section, placed BEFORE any other section the type already has (a
  reader expects private members first, and appending after `public`/
  `protected`/`published` would instead bury them behind everything the type
  already declares); failing THAT - no visibility sections at all, only bare
  fields/methods in the type's implicit default section, or an empty type -
  right before the type's `end`. NewSection says whether a `private` header
  has to be written, and then EVERYTHING goes in that one place.

  FIELDS have a place of their own, because a field after a method or a
  property in the same section is E2169. They go after the LEADING run of
  fields of that private section - right after its keyword when it opens with
  something else. A `class var` block in that run ends it for an INSTANCE
  field (everything after `class var` is class-side until the next section
  keyword or member), so an instance field goes ahead of the block and a
  class var one after the whole run.

  An INTERFACE has no visibility sections and no fields: its members go after
  its last one.

  ADEADLINE overrides all of that: the first property naming a member being
  written, and dcc wants a property's accessors declared AHEAD of it (E2168).
  Until the 2026-12-11 audit the members went after the property in six
  shapes - a private section below the public one, a type with no sections,
  a record, a helper, an interface, a variant record (whose variant part
  must also stay last). Now only a private section that starts before the
  deadline is used, and only its members before it; failing that, a new
  `private` ahead of the first section when that is before the deadline;
  failing that - the property sits in the type's leading part, before any
  section - the members join that leading part without a section of their
  own: fields after its leading fields (or at the very top), methods right
  in front of the property. A `private` written there would make the
  property and everything after it private too. }
type
  TMemberAnchors = record
    NewSection: Boolean;
    Line, Col: Integer;      // methods - and, with NewSection, everything
    Indent: string;          // the members' own indent
    SectionIndent: string;   // NewSection: what the token after us had
    FieldLine, FieldCol: Integer;
    FieldIndent: string;
    ClassFieldLine, ClassFieldCol: Integer;
  end;

{ Line/column just past a visible token, or at its start. }
function VisLineCol(const ATree: TPasTree; AVisIdx: Integer; AEnd: Boolean;
  out ALine, ACol: Integer): Boolean;
var
  LVis: TPasVisibleToken;
begin
  Result := False;
  ALine := 0;
  ACol := 0;
  if (AVisIdx < 0) or (AVisIdx > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[AVisIdx];
  with ATree.Source.Files[LVis.FileId] do
    if AEnd then
      OffsetToLineCol(Tokens[LVis.TokenIndex].EndPos, ALine, ACol)
    else
      OffsetToLineCol(Tokens[LVis.TokenIndex].Start, ALine, ACol);
  Result := True;
end;

function MemberAnchorsOf(const ATree: TPasTree; ATypeNode: Integer;
  AAllowSection: Boolean; ADeadline: Integer;
  out AAnchors: TMemberAnchors): Boolean;
var
  LChild, LAnchor, LFirstSection, LPrivVis, LPrivAnchor, LInst, LAll,
    LFirstMember, LVisIdx, LDeadVis: Integer;
  LSeenClassVar, LInPrivate: Boolean;

  { Fields: after the leading run of fields that starts at AFirst - or,
    when there is none, just past AFallbackVis. }
  function PlaceFields(AFirst, AFallbackVis: Integer): Boolean;
  begin
    LInst := NIL_NODE;
    LAll := NIL_NODE;
    LSeenClassVar := False;
    LChild := AFirst;
    while (LChild <> NIL_NODE) and
          (ATree.NodeLeftmostVis(LChild) < LDeadVis) do
    begin
      case ATree.Nodes[LChild].Kind of
        nkAttrGroup:
          ;
        nkVarDecl:
          begin
            if not LSeenClassVar then
              LInst := LChild;
            LAll := LChild;
          end;
        nkVarSec:
          begin
            if ATree.Nodes[LChild].Aux = 1 then
              LSeenClassVar := True
            else if not LSeenClassVar then
              LInst := LChild;
            LAll := LChild;
          end;
      else
        Break;
      end;
      LChild := ATree.Nodes[LChild].NextSibling;
    end;
    if LInst <> NIL_NODE then
      LVisIdx := PastSemicolon(ATree, ATree.Nodes[LInst].LastToken)
    else
      LVisIdx := AFallbackVis;
    if not VisLineCol(ATree, LVisIdx, True, AAnchors.FieldLine,
      AAnchors.FieldCol) then
      Exit(False);
    if LAll <> NIL_NODE then
      LVisIdx := PastSemicolon(ATree, ATree.Nodes[LAll].LastToken)
    else
      LVisIdx := AFallbackVis;
    Result := VisLineCol(ATree, LVisIdx, True, AAnchors.ClassFieldLine,
      AAnchors.ClassFieldCol);
  end;

begin
  Result := False;
  AAnchors := Default(TMemberAnchors);
  LDeadVis := MaxInt;
  if ADeadline <> NIL_NODE then
    LDeadVis := ATree.NodeLeftmostVis(ADeadline);
  if not AAllowSection then
  begin
    // After the LAST member, exactly as the private branch does - not in front
    // of the type's `end`, which would leave `end` sitting on the same line as
    // the last thing we wrote. The last one BEFORE the deadline: an
    // interface's accessors precede the property too.
    LAnchor := NIL_NODE;
    LChild := ATree.Nodes[ATypeNode].FirstChild;
    while (LChild <> NIL_NODE) and
          (ATree.NodeLeftmostVis(LChild) < LDeadVis) do
    begin
      // An attribute group is skipped for the reason the private walk
      // below gives.
      if not (ATree.Nodes[LChild].Kind in [nkVisibility, nkGuid,
         nkAttrGroup, nkIdent, nkMember, nkGenericParams]) then
        LAnchor := LChild;
      LChild := ATree.Nodes[LChild].NextSibling;
    end;
    if LAnchor = NIL_NODE then
    begin
      if ADeadline = NIL_NODE then
        Exit;   // an empty interface has no property to need an accessor
      // Nothing ahead of the property but the GUID or the type's head:
      // right in front of it.
      AAnchors.Indent := IndentOfToken(ATree, LDeadVis);
      Exit(VisLineCol(ATree, LDeadVis - 1, True, AAnchors.Line,
        AAnchors.Col));
    end;
    AAnchors.Indent := IndentOfToken(ATree, ATree.NodeLeftmostVis(LAnchor));
    Exit(VisLineCol(ATree, PastSemicolon(ATree, ATree.Nodes[LAnchor].LastToken),
      True, AAnchors.Line, AAnchors.Col));
  end;
  // The last private section (1 = private in the parser's map, `strict`
  // included) and the last member under it; the first section of any kind.
  // Everything from the deadline on is out of reach.
  LFirstSection := NIL_NODE;
  LPrivVis := NIL_NODE;
  LPrivAnchor := NIL_NODE;
  LInPrivate := False;
  LChild := ATree.Nodes[ATypeNode].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if ATree.Nodes[LChild].Kind = nkVisibility then
    begin
      if LFirstSection = NIL_NODE then
        LFirstSection := LChild;
      if ATree.NodeLeftmostVis(LChild) >= LDeadVis then
        Break;
      LInPrivate := ATree.Nodes[LChild].Aux = 1;
      if LInPrivate then
      begin
        LPrivVis := LChild;
        LPrivAnchor := NIL_NODE;
      end;
    end
    // Not an attribute group: it belongs to what FOLLOWS it, and since
    // PasTree 0.77.0 a group after a `var` / `const` section is a sibling of
    // the members rather than inside the section - anchoring on it would put
    // the new method between the group and the member it decorates.
    else if ATree.NodeLeftmostVis(LChild) >= LDeadVis then
    begin
      // Past the deadline: still worth knowing whether a section follows.
      while (LChild <> NIL_NODE) and (LFirstSection = NIL_NODE) do
      begin
        if ATree.Nodes[LChild].Kind = nkVisibility then
          LFirstSection := LChild;
        LChild := ATree.Nodes[LChild].NextSibling;
      end;
      Break;
    end
    else if LInPrivate and (ATree.Nodes[LChild].Kind <> nkAttrGroup) then
      LPrivAnchor := LChild;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
  if (LPrivVis = NIL_NODE) and (ADeadline <> NIL_NODE) and
     ((LFirstSection = NIL_NODE) or
      (ATree.NodeLeftmostVis(LFirstSection) >= LDeadVis)) then
  begin
    // The property is in the type's leading part, ahead of every section:
    // the members join that part (see the header) - fields after its
    // leading fields, methods right in front of the property.
    LFirstMember := ATree.Nodes[ATypeNode].FirstChild;
    while (LFirstMember <> NIL_NODE) and (ATree.Nodes[LFirstMember].Kind in
          [nkIdent, nkMember, nkGenericParams, nkGuid, nkAttrGroup]) do
      LFirstMember := ATree.Nodes[LFirstMember].NextSibling;
    if LFirstMember = NIL_NODE then
      Exit;
    AAnchors.Indent := IndentOfToken(ATree, LDeadVis);
    if not VisLineCol(ATree, LDeadVis - 1, True, AAnchors.Line,
      AAnchors.Col) then
      Exit;
    AAnchors.FieldIndent := IndentOfToken(ATree,
      ATree.NodeLeftmostVis(LFirstMember));
    Exit(PlaceFields(LFirstMember,
      ATree.NodeLeftmostVis(LFirstMember) - 1));
  end;
  if LPrivVis = NIL_NODE then
  begin
    AAnchors.NewSection := True;
    if LFirstSection <> NIL_NODE then
      // No private section, but the type has some OTHER one - private goes
      // FIRST, ahead of it.
      LVisIdx := ATree.Nodes[LFirstSection].FirstToken
    else
      // No visibility sections at all: land right before the type's `end`,
      // whose own indentation is what the new section header should use.
      LVisIdx := ATree.Nodes[ATypeNode].LastToken;
    AAnchors.SectionIndent := IndentOfToken(ATree, LVisIdx);
    AAnchors.Indent := AAnchors.SectionIndent + '  ';
    // In front of whatever follows - the type's `end`, or its first existing
    // section - not after it.
    Exit(VisLineCol(ATree, LVisIdx, False, AAnchors.Line, AAnchors.Col));
  end;
  // Methods: after the section's last member, or its keyword when empty.
  LFirstMember := ATree.Nodes[LPrivVis].NextSibling;
  if (LFirstMember <> NIL_NODE) and
     (ATree.Nodes[LFirstMember].Kind = nkVisibility) then
    LFirstMember := NIL_NODE;
  if LPrivAnchor <> NIL_NODE then
  begin
    AAnchors.Indent := IndentOfToken(ATree, ATree.NodeLeftmostVis(LPrivAnchor));
    LVisIdx := PastSemicolon(ATree, ATree.Nodes[LPrivAnchor].LastToken);
  end
  else
  begin
    AAnchors.Indent := IndentOfToken(ATree, ATree.Nodes[LPrivVis].FirstToken)
      + '  ';
    LVisIdx := ATree.Nodes[LPrivVis].LastToken;
  end;
  if not VisLineCol(ATree, LVisIdx, True, AAnchors.Line, AAnchors.Col) then
    Exit;
  // Fields: the leading run of the same section.
  if LFirstMember <> NIL_NODE then
    AAnchors.FieldIndent := IndentOfToken(ATree,
      ATree.NodeLeftmostVis(LFirstMember))
  else
    AAnchors.FieldIndent := AAnchors.Indent;
  Result := PlaceFields(LFirstMember, ATree.Nodes[LPrivVis].LastToken);
end;

{ The order two edits go in when they are at the SAME position - and they can
  be: a property that is the last member of its section anchors the member
  insertion at its own end, which is exactly where its `read`/`write` and its
  `;` go too. Left undefined (an unstable sort), that produced
  `procedure SetXX(const Value: Integer); read GetXX write SetXX;` on a live
  run (2026-08-23).

  The order is the order the text has to read in: the specifiers belong inside
  the declaration, the semicolon closes it, and only then can new members
  follow - fields ahead of methods, since a field after a method is E2169
  and the two anchor at one position whenever the private section holds
  nothing but fields. }
function EditKindRank(const AKind: string): Integer;
begin
  if AKind = 'spec' then
    Result := 0
  else if AKind = 'semi' then
    Result := 1
  else if AKind = 'field' then
    Result := 2
  else if AKind = 'member' then
    Result := 3
  else
    Result := 4;   // 'body' - a different place entirely
end;

function CompareClassEdits(const A, B: TLspClassEdit): Integer;
begin
  Result := A.Line - B.Line;
  if Result = 0 then
    Result := A.Col - B.Col;
  if Result = 0 then
    Result := EditKindRank(A.Kind) - EditKindRank(B.Kind);
end;

{ Every line of AText prefixed with AIndent - generated members have to line
  up with the ones already in the type. }
function IndentLines(const AText, AIndent: string): string;
var
  LLines: TArray<string>;
  LIdx: Integer;
begin
  Result := '';
  LLines := AText.Split([sLineBreak]);
  for LIdx := 0 to High(LLines) do
  begin
    if LIdx > 0 then
      Result := Result + sLineBreak;
    Result := Result + AIndent + LLines[LIdx];
  end;
end;

{ A generated member declaration as its IMPLEMENTATION header: the same text
  with the type name spliced in front of the routine name. One source for
  both, so a generated declaration and its generated body cannot disagree. }
function AccessorImplHeader(const ADecl, AChain: string): string;
var
  LHead, LRest: string;
  LSpace: Integer;
begin
  LRest := ADecl;
  LHead := '';
  // `class ` is a word of its own in front of the routine keyword.
  if LRest.ToLower.StartsWith('class ') then
  begin
    LHead := Copy(LRest, 1, 6);
    LRest := Copy(LRest, 7, MaxInt);
  end;
  LSpace := Pos(' ', LRest);
  if LSpace = 0 then
    Exit(ADecl);
  LHead := LHead + Copy(LRest, 1, LSpace);        // 'function ' / 'procedure '
  LRest := Copy(LRest, LSpace + 1, MaxInt);       // 'GetFoo: TBar;'
  // A class property's accessor is declared `static` (AccessorDecl); like
  // every directive, that stays out of the body (BuildHeader's note).
  if LRest.EndsWith(' static;') then
    LRest := Copy(LRest, 1, Length(LRest) - Length(' static;'));
  Result := LHead + AChain + '.' + LRest;
end;

function LineBreaksIn(const AText: string): Integer;
var
  LChar: Integer;
begin
  Result := 0;
  for LChar := 1 to Length(AText) do
    if AText[LChar] = #10 then
      Inc(Result);
end;

{ How many lines the edits applied AHEAD of the one at (ALine, ACol, ARank)
  insert - everything on an earlier line, earlier on the same line, or at the
  same point with a lower EditKindRank. The caret is a position in the
  finished text, and every one of those pushes it down. The rank matters since
  fields became an edit of their own: a private section holding only fields
  anchors its field edit and its method edit at one point, and the fields go
  first. }
function InsertedLinesAhead(const AEdits: TArray<TLspClassEdit>;
  ALine, ACol, ARank: Integer): Integer;
var
  LIdx: Integer;
begin
  Result := 0;
  for LIdx := 0 to High(AEdits) do
    if (AEdits[LIdx].Line < ALine) or
       ((AEdits[LIdx].Line = ALine) and ((AEdits[LIdx].Col < ACol) or
        ((AEdits[LIdx].Col = ACol) and
         (EditKindRank(AEdits[LIdx].Kind) < ARank)))) then
      Inc(Result, LineBreaksIn(AEdits[LIdx].Text));
end;

{ The point to insert bodies at: just past the last token of the
  implementation section, so new routines land after the existing ones and
  before `initialization`/`finalization`/`end.`. }
function ImplInsertPos(const ATree: TPasTree; out ALine, ACol: Integer):
  Boolean;
var
  LSec, LVisIdx: Integer;
  LVis: TPasVisibleToken;
begin
  Result := False;
  ALine := 0;
  ACol := 0;
  LSec := ChildOfKind(ATree, 0, nkImplementationSec);
  if LSec <> NIL_NODE then
  begin
    LVisIdx := ATree.Nodes[LSec].LastToken;
    // An empty implementation section: its span degenerates to the keyword
    // itself, which is exactly where the first body should go.
    if LVisIdx < ATree.Nodes[LSec].FirstToken then
      LVisIdx := ATree.Nodes[LSec].FirstToken;
  end
  else if ATree.Nodes[0].Kind in [nkProgram, nkLibrary] then
  begin
    // A program or a library has no implementation section: the bodies of
    // its own types sit among its declarations, so the first one goes after
    // the last of those - ahead of the main `begin`, or of the final `end`
    // of a library that has no block. (Refused until 2026-12-14.)
    LSec := ChildOfKind(ATree, 0, nkBlock);
    if LSec <> NIL_NODE then
      LVisIdx := ATree.Nodes[LSec].FirstToken - 1
    else
    begin
      // Before the final `end`: the last one the file has.
      LVisIdx := High(ATree.Source.Visible);
      while LVisIdx >= 0 do
      begin
        LVis := ATree.Source.Visible[LVisIdx];
        if ATree.Source.Files[LVis.FileId].Tokens[LVis.TokenIndex].Kind =
           tkEnd then
          Break;
        Dec(LVisIdx);
      end;
      Dec(LVisIdx);
    end;
  end
  else
    Exit;
  if (LVisIdx < 0) or (LVisIdx > High(ATree.Source.Visible)) or
     (ATree.Source.Visible[LVisIdx].FileId <> 0) then
    Exit;
  LVis := ATree.Source.Visible[LVisIdx];
  ATree.Source.Files[LVis.FileId].OffsetToLineCol(
    ATree.Source.Files[LVis.FileId].Tokens[LVis.TokenIndex].EndPos,
    ALine, ACol);
  Result := True;
end;

{ Where a FREE routine's declaration goes when its body has none (the free
  half of the orphan pass): right after the interface section's last routine
  declaration, at its indentation, when it has one; else at the end of the
  section, a blank line below whatever is there. ABlankLine says which. False
  when there is no interface section (a .dpr) or the point is in an include. }
function FreeDeclAnchor(const ATree: TPasTree; out ALine, ACol: Integer;
  out AIndent: string; out ABlankLine: Boolean): Boolean;
var
  LSec, LChild, LLast, LVisIdx: Integer;
begin
  Result := False;
  ALine := 0;
  ACol := 0;
  AIndent := '';
  ABlankLine := True;
  LSec := ChildOfKind(ATree, 0, nkInterfaceSec);
  if LSec = NIL_NODE then
    Exit;
  LLast := NIL_NODE;
  LChild := ATree.Nodes[LSec].FirstChild;
  while LChild <> NIL_NODE do
  begin
    if (ATree.Nodes[LChild].Kind = nkRoutine) and ((LLast = NIL_NODE) or
       (ATree.Nodes[LChild].LastToken > ATree.Nodes[LLast].LastToken)) then
      LLast := LChild;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
  if LLast <> NIL_NODE then
  begin
    ABlankLine := False;
    AIndent := IndentOfToken(ATree, ATree.NodeLeftmostVis(LLast));
    LVisIdx := PastSemicolon(ATree, ATree.Nodes[LLast].LastToken);
  end
  else
  begin
    LVisIdx := ATree.Nodes[LSec].LastToken;
    // An empty section: its span degenerates to the keyword (ImplInsertPos).
    if LVisIdx < ATree.Nodes[LSec].FirstToken then
      LVisIdx := ATree.Nodes[LSec].FirstToken
    else
      LVisIdx := PastSemicolon(ATree, LVisIdx);
  end;
  if (LVisIdx < 0) or (LVisIdx > High(ATree.Source.Visible)) or
     (ATree.Source.Visible[LVisIdx].FileId <> 0) then
    Exit;
  Result := VisLineCol(ATree, LVisIdx, True, ALine, ACol);
end;

{ An existing body's two insertion points (see TImplSite). The one BEFORE it
  starts at its `class` word, which sits outside the node (BuildHeader's
  note), and climbs over the comments directly above it - a comment that
  opens its own line with no blank line below it documents this routine, and
  a new body wedged between the two would take the comment over. A blank line
  ends the climb, which is what keeps the group comment naming the type above
  everything. }
function ImplSiteOf(const ATree: TPasTree; ARoutine: Integer;
  out ASite: TImplSite): Boolean;
var
  LVisIdx, LStart, LTok, LLine, LCol: Integer;
  LVis: TPasVisibleToken;

  function BreaksBefore(ARaw: Integer): Integer;
  begin
    Result := -1;   // not whitespace: something else is on the same line
    if ARaw < 0 then
      Exit(2);      // start of file - as good as a blank line
    with ATree.Source.Files[0] do
      if Tokens[ARaw].Kind = tkWhitespace then
        Result := LineBreaksIn(Copy(Source, Tokens[ARaw].Start + 1,
          Tokens[ARaw].Len));
  end;

begin
  Result := False;
  ASite := Default(TImplSite);
  LVisIdx := ATree.NodeLeftmostVis(ARoutine);
  if (ATree.Nodes[ARoutine].Aux = 1) and (LVisIdx > 0) and
     SameText(RawSpan(ATree, LVisIdx - 1, LVisIdx - 1), 'class') then
    Dec(LVisIdx);
  if (LVisIdx < 0) or (LVisIdx > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[LVisIdx];
  if LVis.FileId <> 0 then
    Exit;
  LStart := LVis.TokenIndex;
  LTok := LStart - 1;
  // The routine's own line must begin with it - `end; procedure X` shares a
  // line, and "before X" would then land in the middle of the other routine.
  if BreaksBefore(LTok) < 1 then
    Exit;
  with ATree.Source.Files[0] do
    while (LTok >= 0) and (Tokens[LTok].Kind = tkWhitespace) and
          (BreaksBefore(LTok) = 1) and (LTok > 0) and
          (Tokens[LTok - 1].Kind in [tkCommentLine, tkCommentBrace,
            tkCommentParen]) and (BreaksBefore(LTok - 2) >= 1) do
    begin
      LStart := LTok - 1;
      LTok := LTok - 2;
    end;
  with ATree.Source.Files[0] do
    OffsetToLineCol(Tokens[LStart].Start, LLine, LCol);
  ASite.BeforeLine := LLine;
  ASite.BeforeTok := LStart;
  ASite.OrderVis := LVisIdx;
  LVisIdx := PastSemicolon(ATree, ATree.Nodes[ARoutine].LastToken);
  if (LVisIdx < 0) or (LVisIdx > High(ATree.Source.Visible)) or
     (ATree.Source.Visible[LVisIdx].FileId <> 0) then
    Exit;
  ASite.AfterTok := ATree.Source.Visible[LVisIdx].TokenIndex;
  Result := VisLineCol(ATree, LVisIdx, True, ASite.AfterLine, ASite.AfterCol);
end;

{ ---- conditional blocks around an insertion point --------------------------

  A new body placed beside an existing one inherits whatever conditional
  block that one sits in: after the body of the active branch of an $IFDEF
  the new one was compiled under that branch alone, and the other
  configuration had a declaration with no body - E2065 (the 2026-12-11
  audit). So a point is taken OUT of every conditional block the declaration
  itself is not in: forward past the closing $ENDIF, or back above the opening
  directive. Counted by depth over the raw tokens of the main file - the dead
  branch is in them too, which is the whole point. A declaration that is
  itself under a conditional keeps its body under as many. }

{ +1 for a directive opening a conditional block, -1 for one closing it. }
function CondStep(const ATree: TPasTree; ARaw: Integer): Integer;
var
  LText, LWord: string;
  LIdx: Integer;
begin
  Result := 0;
  with ATree.Source.Files[0] do
  begin
    if (ARaw < 0) or (ARaw > High(Tokens)) or
       (Tokens[ARaw].Kind <> tkDirective) then
      Exit;
    LText := LowerCase(Copy(Source, Tokens[ARaw].Start + 1, Tokens[ARaw].Len));
  end;
  LIdx := Pos('$', LText);
  if (LIdx = 0) or (LIdx > 3) then
    Exit;
  LWord := '';
  Inc(LIdx);
  while (LIdx <= Length(LText)) and CharInSet(LText[LIdx], ['a'..'z']) do
  begin
    LWord := LWord + LText[LIdx];
    Inc(LIdx);
  end;
  if (LWord = 'ifdef') or (LWord = 'ifndef') or (LWord = 'ifopt') or
     (LWord = 'if') then
    Result := 1
  else if (LWord = 'endif') or (LWord = 'ifend') then
    Result := -1;
end;

{ How many conditional blocks are open ahead of the raw token ARaw. }
function CondDepthAt(const ATree: TPasTree; ARaw: Integer): Integer;
var
  LIdx: Integer;
begin
  Result := 0;
  if ARaw > Length(ATree.Source.Files[0].Tokens) then
    ARaw := Length(ATree.Source.Files[0].Tokens);
  for LIdx := 0 to ARaw - 1 do
    Inc(Result, CondStep(ATree, LIdx));
end;

{ The end of the directive that closes the ALevels-th conditional block open
  at the raw token AFromRaw, walking forward. }
function LeaveCondForward(const ATree: TPasTree; AFromRaw, ALevels: Integer;
  out ALine, ACol: Integer): Boolean;
var
  LIdx, LNested, LStep: Integer;
begin
  Result := False;
  LNested := 0;
  for LIdx := AFromRaw + 1 to High(ATree.Source.Files[0].Tokens) do
  begin
    LStep := CondStep(ATree, LIdx);
    if LStep > 0 then
      Inc(LNested)
    else if LStep < 0 then
      if LNested > 0 then
        Dec(LNested)
      else
      begin
        Dec(ALevels);
        if ALevels = 0 then
        begin
          with ATree.Source.Files[0] do
            OffsetToLineCol(Tokens[LIdx].EndPos, ALine, ACol);
          Exit(True);
        end;
      end;
  end;
end;

{ The line of the directive that opens the ALevels-th conditional block
  around the raw token AFromRaw, walking back - when that directive begins
  its line, since the body goes at column 1 of it. }
function LeaveCondBackward(const ATree: TPasTree; AFromRaw, ALevels: Integer;
  out ALine: Integer): Boolean;
var
  LIdx, LNested, LStep, LCol: Integer;
begin
  Result := False;
  LNested := 0;
  for LIdx := AFromRaw - 1 downto 0 do
  begin
    LStep := CondStep(ATree, LIdx);
    if LStep < 0 then
      Inc(LNested)
    else if LStep > 0 then
      if LNested > 0 then
        Dec(LNested)
      else
      begin
        Dec(ALevels);
        if ALevels = 0 then
          with ATree.Source.Files[0] do
          begin
            if (LIdx > 0) and ((Tokens[LIdx - 1].Kind <> tkWhitespace) or
               (LineBreaksIn(Copy(Source, Tokens[LIdx - 1].Start + 1,
                 Tokens[LIdx - 1].Len)) = 0)) then
              Exit;
            OffsetToLineCol(Tokens[LIdx].Start, ALine, LCol);
            Exit(True);
          end;
      end;
  end;
end;

{ ---- the caret's scope --------------------------------------------------- }

{ Line/column of a visible token's start or end, 1-based, main file only. }
function TokenPos(const ATree: TPasTree; AVisIdx: Integer; AEnd: Boolean;
  out ALine, ACol: Integer): Boolean;
var
  LVis: TPasVisibleToken;
begin
  Result := False;
  ALine := 0;
  ACol := 0;
  if (AVisIdx < 0) or (AVisIdx > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[AVisIdx];
  if LVis.FileId <> 0 then
    Exit;   // an $I include: not the buffer the caret is in
  with ATree.Source.Files[0] do
    if AEnd then
      OffsetToLineCol(Tokens[LVis.TokenIndex].EndPos, ALine, ACol)
    else
      OffsetToLineCol(Tokens[LVis.TokenIndex].Start, ALine, ACol);
  Result := True;
end;

{ Does ANode's span (leftmost visible token to last token, inclusive at both
  ends) contain the 1-based caret? ASize is the span in tokens, so the caller
  can keep the INNERMOST of several containing nodes. }
function NodeContains(const ATree: TPasTree; ANode, ALine, ACol: Integer;
  out ASize: Integer): Boolean;
var
  LFirst, L1, C1, L2, C2: Integer;
begin
  Result := False;
  ASize := MaxInt;
  LFirst := ATree.NodeLeftmostVis(ANode);
  if not TokenPos(ATree, LFirst, False, L1, C1) then
    Exit;
  if not TokenPos(ATree, ATree.Nodes[ANode].LastToken, True, L2, C2) then
    Exit;
  if (ALine < L1) or ((ALine = L1) and (ACol < C1)) then
    Exit;
  if (ALine > L2) or ((ALine = L2) and (ACol > C2)) then
    Exit;
  ASize := ATree.Nodes[ANode].LastToken - LFirst;
  Result := True;
end;

{ ---- inherited members ---------------------------------------------------- }

{ The names a type's ANCESTOR clause lists - `class(TBase, IFoo)`,
  `interface(IBase)`, a helper's `for TFoo` - as the parser leaves them: the
  nkIdent/nkMember children ahead of the GUID, the first visibility word or
  the first member. Last segment only, generics stripped, lowercased, which is
  how the in-unit type map is keyed. }
function AncestorKeys(const ATree: TPasTree; ATypeNode: Integer):
  TArray<string>;
var
  LChild, LDot: Integer;
  LText: string;
begin
  Result := nil;
  LChild := ATree.Nodes[ATypeNode].FirstChild;
  while LChild <> NIL_NODE do
  begin
    case ATree.Nodes[LChild].Kind of
      nkIdent, nkMember:
        begin
          LText := StripGenerics(Flatten(ATree.NodeSpanText(LChild)));
          LDot := LText.LastIndexOf('.');
          if LDot >= 0 then
            LText := Copy(LText, LDot + 2, MaxInt);
          Result := Result + [LowerCase(LText)];
        end;
      nkAttrGroup, nkGenericParams:
        ;
    else
      Break;   // nkGuid, nkVisibility, the first member: the clause is over
    end;
    LChild := ATree.Nodes[LChild].NextSibling;
  end;
end;

{ Adds every ancestor's own member names to ANames, recursively, for the
  ancestors THIS UNIT declares. False when the chain reaches a type it does
  not: the set is then incomplete, and a specifier naming something not in it
  may well name an inherited member. That is exactly what happened in
  uaviTypes.pas (2026-09-05): eight descendants of a TLabNameObject declared in
  another unit, each with `property X: string read Code write Code`, and each
  got a `Code: string` field written into it - the parent's field, seen from
  here as an unknown name. TObject and the interface roots count as known
  and memberless. ASeen breaks a cycle a broken buffer could contain. }
function WalkAncestors(const ATree: TPasTree; ATypeNode: Integer;
  const ATypeByKey: TDictionary<string, Integer>;
  ANames, ASeen: TDictionary<string, Boolean>): Boolean;
var
  LKey: string;
  LNode: Integer;
begin
  Result := True;
  for LKey in AncestorKeys(ATree, ATypeNode) do
  begin
    if ASeen.ContainsKey(LKey) then
      Continue;
    ASeen.AddOrSetValue(LKey, True);
    if (LKey = 'tobject') or (LKey = 'iinterface') or (LKey = 'iunknown') or
       (LKey = 'idispatch') then
      Continue;
    if not ATypeByKey.TryGetValue(LKey, LNode) then
    begin
      Result := False;
      Continue;
    end;
    CollectMemberNames(ATree, LNode, ANames, {AFromDescendant} True);
    if not WalkAncestors(ATree, LNode, ATypeByKey, ANames, ASeen) then
      Result := False;
  end;
end;

{ The first MEMBER line of a field/member edit's text - line 1, since line 0
  is the insertion line itself (an empty tail, or a new `private`). }
function MemberLineOf(const AText: string): string;
var
  LLines: TArray<string>;
begin
  Result := '';
  LLines := AText.Split([sLineBreak]);
  if Length(LLines) > 1 then
    Result := LLines[1];
end;

{ The 1-based column of the declared NAME on a member line: past the indent
  and past `class var` / `class` / the routine word - where Go To Definition
  lands, not the keyword in front of it. }
function MemberNameCol(const ALine: string): Integer;
const
  cHeads: array[0..6] of string = ('class var ', 'class ', 'var ',
    'procedure ', 'function ', 'constructor ', 'destructor ');
var
  LRest: string;
  LHead: string;
  LMatched: Boolean;
begin
  LRest := ALine.TrimLeft;
  Result := Length(ALine) - Length(LRest) + 1;
  repeat
    LMatched := False;
    for LHead in cHeads do
      if LRest.ToLower.StartsWith(LHead) then
      begin
        Inc(Result, Length(LHead));
        LRest := Copy(LRest, Length(LHead) + 1, MaxInt);
        LMatched := True;
        Break;
      end;
  until not LMatched;
end;

{ ---- where the bodies go ------------------------------------------------- }

type
  { One insertion point in the implementation section and every stub that
    lands there - one edit per PLACE, never one per routine. }
  TBodyAnchor = record
    Line, Col: Integer;
    Before: Boolean;       // at column 1 of Line, ahead of an existing body
    Text: string;
    Names: string;
    // Lines from Line down to the first stub's body line, where the caret
    // goes. -1 until a stub is in.
    CaretOffset: Integer;
  end;

{ One stub onto an anchor. After an existing body (or at the section's end)
  each stub OPENS with a blank line: the insertion point is the end of a line,
  so a single break would only end that line and the stub would sit against
  the previous `end;` (first live run, 2026-08-23). Ahead of an existing body
  each stub CLOSES with one instead, which keeps a blank line between it and
  the body it was placed in front of. AComment is the type's name for the
  group comment that opens its first block - the native command writes it,
  one blank line above the first body (Alex, 2026-09-23). }
procedure AppendStub(var AAnchor: TBodyAnchor; const ACand: TDeclCandidate;
  const AComment: string);
begin
  if not AAnchor.Before then
  begin
    AAnchor.Text := AAnchor.Text + sLineBreak + sLineBreak;
    if AComment <> '' then
      AAnchor.Text := AAnchor.Text + '{ ' + AComment + ' }' + sLineBreak +
        sLineBreak;
  end;
  // Header, `begin`, then the body line.
  // A header too long for one line is several (WrapLongHeader).
  if AAnchor.CaretOffset < 0 then
    AAnchor.CaretOffset := LineBreaksIn(AAnchor.Text) +
      LineBreaksIn(ACand.Header) + 2;
  AAnchor.Text := AAnchor.Text + ACand.Header + sLineBreak + 'begin' +
    sLineBreak + '  ' + ACand.BodyLine + sLineBreak + 'end;';
  if AAnchor.Before then
    AAnchor.Text := AAnchor.Text + sLineBreak + sLineBreak;
  if AAnchor.Names <> '' then
    AAnchor.Names := AAnchor.Names + ', ';
  AAnchor.Names := AAnchor.Names + ACand.Name;
end;

{ Where every stub goes, by AOrder (the unit header has both rules). ANew
  indexes ADecls in declaration order; ASites are the existing bodies and
  ASiteByKey maps a declaration's key to its own. A type's existing bodies
  are the ones qualified with it; a free routine's, the free bodies of
  routines this unit DECLARES - an implementation-only helper is nobody's
  neighbour. False when a type with no body yet needs the section's end and
  there is no implementation section. }
function PlaceBodies(const ATree: TPasTree; ADecls: TList<TDeclCandidate>;
  ANew: TList<Integer>; ASites: TList<TImplSite>;
  ASiteByKey: TDictionary<string, Integer>;
  ADeclaredKeys: TDictionary<string, Boolean>; AOrder: TLspBodyOrder;
  out AAnchors: TArray<TBodyAnchor>): Boolean;
var
  LByPos: TDictionary<string, Integer>;
  LGroups, LPending: TList<string>;
  LMembers, LGroupSites, LGroupDecls: TList<Integer>;
  LGroup, LComment: string;
  LIdx, LJdx, LK, LBest, LSite, LDeclPos, LEndLine, LEndCol: Integer;
  LPutLine, LPutCol, LOutside: Integer;
  LBefore: Boolean;

  { The conditional blocks open at the declaration ACand stands for - 0 when
    it sits in an include file, whose blocks are not the main file's. }
  function DeclCondDepth(const ACand: TDeclCandidate): Integer;
  begin
    Result := 0;
    if (ACand.OrderTok >= 0) and
       (ACand.OrderTok <= High(ATree.Source.Visible)) and
       (ATree.Source.Visible[ACand.OrderTok].FileId = 0) then
      Result := CondDepthAt(ATree,
        ATree.Source.Visible[ACand.OrderTok].TokenIndex);
  end;

  procedure Put(ALine, ACol: Integer; ABefore: Boolean;
    const ACand: TDeclCandidate; const AGroupComment: string);
  var
    LKey: string;
    LAt: Integer;
    LAnchor: TBodyAnchor;
  begin
    LKey := Format('%d:%d:%d', [ALine, ACol, Ord(ABefore)]);
    if LByPos.TryGetValue(LKey, LAt) then
      LAnchor := AAnchors[LAt]
    else
    begin
      LAnchor := Default(TBodyAnchor);
      LAnchor.Line := ALine;
      LAnchor.Col := ACol;
      LAnchor.Before := ABefore;
      LAnchor.CaretOffset := -1;
      LAt := Length(AAnchors);
      AAnchors := AAnchors + [LAnchor];
      LByPos.Add(LKey, LAt);
    end;
    AppendStub(LAnchor, ACand, AGroupComment);
    AAnchors[LAt] := LAnchor;
  end;

  { The group's new stubs in the order they are written: by name, or as
    declared. An insertion sort, because it is stable - equal names (an
    overload set) keep their declaration order - and a type's new stubs are a
    handful. }
  procedure CollectMembers(const AGroup: string);
  var
    LNew, LAt: Integer;
  begin
    LMembers.Clear;
    for LNew in ANew do
      if ADecls[LNew].TypeKey = AGroup then
      begin
        LAt := LMembers.Count;
        if AOrder = boAlphabetical then
          while (LAt > 0) and (ADecls[LMembers[LAt - 1]].NameLower >
                ADecls[LNew].NameLower) do
            Dec(LAt);
        LMembers.Insert(LAt, LNew);
      end;
  end;

begin
  Result := True;
  AAnchors := nil;
  LByPos := TDictionary<string, Integer>.Create;
  LGroups := TList<string>.Create;
  LPending := TList<string>.Create;
  LMembers := TList<Integer>.Create;
  LGroupSites := TList<Integer>.Create;
  LGroupDecls := TList<Integer>.Create;
  try
    for LIdx in ANew do
      if not LGroups.Contains(ADecls[LIdx].TypeKey) then
        LGroups.Add(ADecls[LIdx].TypeKey);
    for LGroup in LGroups do
    begin
      LGroupSites.Clear;
      for LSite := 0 to ASites.Count - 1 do
        if (ASites[LSite].TypeKey = LGroup) and
           ((LGroup <> '') or ADeclaredKeys.ContainsKey(ASites[LSite].Key)) then
          LGroupSites.Add(LSite);
      if LGroupSites.Count = 0 then
      begin
        LPending.Add(LGroup);   // a new block, after every anchored stub
        Continue;
      end;
      CollectMembers(LGroup);
      LGroupDecls.Clear;
      for LIdx := 0 to ADecls.Count - 1 do
        if ADecls[LIdx].TypeKey = LGroup then
          LGroupDecls.Add(LIdx);
      for LIdx in LMembers do
      begin
        LBest := -1;
        LBefore := False;
        if AOrder = boAlphabetical then
        begin
          // After the greatest name not above ours - the last of equals, so
          // a new overload follows the ones already there.
          for LK in LGroupSites do
            if (ASites[LK].NameLower <= ADecls[LIdx].NameLower) and
               ((LBest < 0) or
                (ASites[LK].NameLower > ASites[LBest].NameLower) or
                ((ASites[LK].NameLower = ASites[LBest].NameLower) and
                 (ASites[LK].OrderVis > ASites[LBest].OrderVis))) then
              LBest := LK;
          // Ours sorts first: ahead of the smallest.
          if LBest < 0 then
          begin
            LBefore := True;
            for LK in LGroupSites do
              if (LBest < 0) or
                 (ASites[LK].NameLower < ASites[LBest].NameLower) or
                 ((ASites[LK].NameLower = ASites[LBest].NameLower) and
                  (ASites[LK].OrderVis < ASites[LBest].OrderVis)) then
                LBest := LK;
          end;
        end
        else
        begin
          // After the nearest EARLIER declaration's body; failing that,
          // ahead of the nearest later one's.
          LDeclPos := LGroupDecls.IndexOf(LIdx);
          for LJdx := LDeclPos - 1 downto 0 do
            if ASiteByKey.TryGetValue(ADecls[LGroupDecls[LJdx]].Key, LSite) then
            begin
              LBest := LSite;
              Break;
            end;
          if LBest < 0 then
            for LJdx := LDeclPos + 1 to LGroupDecls.Count - 1 do
              if ASiteByKey.TryGetValue(ADecls[LGroupDecls[LJdx]].Key,
                LSite) then
              begin
                LBest := LSite;
                LBefore := True;
                Break;
              end;
          // Only bodies no declaration accounts for (orphans): after the last.
          if LBest < 0 then
            for LK in LGroupSites do
              if (LBest < 0) or
                 (ASites[LK].OrderVis > ASites[LBest].OrderVis) then
                LBest := LK;
        end;
        // Out of the conditional blocks the neighbour is in and the
        // declaration is not (see CondStep's note).
        if LBefore then
        begin
          LPutLine := ASites[LBest].BeforeLine;
          LOutside := CondDepthAt(ATree, ASites[LBest].BeforeTok) -
            DeclCondDepth(ADecls[LIdx]);
          if LOutside > 0 then
            LeaveCondBackward(ATree, ASites[LBest].BeforeTok, LOutside,
              LPutLine);
          if LPutLine <= 0 then
            LPutLine := ASites[LBest].BeforeLine;
          Put(LPutLine, 1, True, ADecls[LIdx], '');
        end
        else
        begin
          LPutLine := ASites[LBest].AfterLine;
          LPutCol := ASites[LBest].AfterCol;
          LOutside := CondDepthAt(ATree, ASites[LBest].AfterTok + 1) -
            DeclCondDepth(ADecls[LIdx]);
          if (LOutside > 0) and not LeaveCondForward(ATree,
             ASites[LBest].AfterTok, LOutside, LPutLine, LPutCol) then
          begin
            LPutLine := ASites[LBest].AfterLine;
            LPutCol := ASites[LBest].AfterCol;
          end;
          Put(LPutLine, LPutCol, False, ADecls[LIdx], '');
        end;
      end;
    end;
    // A type with no body yet: a block of its own at the section's end, in
    // the order the types were declared. LAST, so that when the section's
    // last body is also an anchor above, its stubs come first at the one
    // position the two share.
    if LPending.Count = 0 then
      Exit;
    if not ImplInsertPos(ATree, LEndLine, LEndCol) then
      Exit(False);
    for LGroup in LPending do
    begin
      CollectMembers(LGroup);
      LComment := '';
      if (LGroup <> '') and (LMembers.Count > 0) then
        LComment := ADecls[LMembers[0]].Chain;
      for LIdx in LMembers do
      begin
        Put(LEndLine, LEndCol, False, ADecls[LIdx], LComment);
        LComment := '';
      end;
    end;
  finally
    LGroupDecls.Free;
    LGroupSites.Free;
    LMembers.Free;
    LPending.Free;
    LGroups.Free;
    LByPos.Free;
  end;
end;

{ Why the member AName the type ATypeNode declares ITSELF cannot back a bare
  property of type APropType - '' when it can, and when the type has no member
  of that name (an ancestor's is not judged). AWord is what the property needs
  of it: 'field' (the same type), 'read' (a function over AIndexParams
  returning the type) or 'write' (a procedure over AIndexParams and one value
  of the type). Until 2026-12-14 the property was pointed at whatever carried
  the name - `read FCode` over an Integer FCode for a string property is
  E2010, `write SetTitle` over SetTitle(A, B: Integer) E2008 - and the
  answer looked like a completed class. Types are compared as bodies are
  matched to declarations (NormTypeText), an overloaded method fits when one
  of its overloads does. }
function AccessorMisfit(const ATree: TPasTree; ATypeNode: Integer;
  const AName, AWord, APropType, AIndexParams: string;
  AAliases: TTypeAliases): string;
var
  LFound, LFits: Boolean;
  LWhy: string;

  procedure Visit(ANode: Integer);
  var
    LChild, LSub, LLast, LFirstVis, LLastVis: Integer;
    LSegments: TArray<string>;
    LParams, LResult, LWant: string;
    LHasList, LIsFunction: Boolean;
  begin
    LChild := ATree.Nodes[ANode].FirstChild;
    while LChild <> NIL_NODE do
    begin
      case ATree.Nodes[LChild].Kind of
        nkVarSec:
          Visit(LChild);
        nkVarDecl:
          begin
            // Names, then the type: the last child (CollectMemberNames).
            LLast := ATree.Nodes[LChild].FirstChild;
            while (LLast <> NIL_NODE) and
                  (ATree.Nodes[LLast].NextSibling <> NIL_NODE) do
              LLast := ATree.Nodes[LLast].NextSibling;
            LSub := ATree.Nodes[LChild].FirstChild;
            while (LSub <> NIL_NODE) and (LSub <> LLast) do
            begin
              if (ATree.Nodes[LSub].Kind = nkIdent) and
                 SameText(ATree.NodeSpanText(LSub), AName) then
              begin
                LFound := True;
                LResult := Flatten(ATree.NodeSpanText(LLast));
                if AWord <> 'field' then
                  LWhy := AName + ' is a field'
                else if NormTypeText(LResult, AAliases) =
                   NormTypeText(APropType, AAliases) then
                  LFits := True
                else
                  LWhy := AName + ' is declared as ' + LResult;
              end;
              LSub := ATree.Nodes[LSub].NextSibling;
            end;
          end;
        nkRoutine:
          if RoutineName(ATree, LChild, LFirstVis, LLastVis, LSegments) and
             (Length(LSegments) > 0) and
             SameText(LSegments[High(LSegments)], AName) then
          begin
            LFound := True;
            if AWord = 'field' then
              LWhy := AName + ' is a method'
            else
            begin
              SplitHeaderTail(HeaderTailText(ATree, LChild, LLastVis), LParams,
                LResult, LHasList);
              LIsFunction := SameText(RoutineWord(ATree, LChild, LFirstVis),
                'function');
              if AWord = 'read' then
                LWant := AIndexParams
              else if AIndexParams <> '' then
                LWant := AIndexParams + '; const Value: ' + APropType
              else
                LWant := 'const Value: ' + APropType;
              if (ParamsKey(ATree, LChild, AAliases) =
                  ParamsKeyOfText(LWant, AAliases)) and
                 (LIsFunction = (AWord = 'read')) and
                 ((AWord <> 'read') or (NormTypeText(LResult, AAliases) =
                   NormTypeText(APropType, AAliases))) then
                LFits := True
              else if AWord = 'read' then
                LWhy := AName + ' is declared with another result or parameters'
              else
                LWhy := AName + ' is declared with other parameters';
            end;
          end;
      end;
      LChild := ATree.Nodes[LChild].NextSibling;
    end;
  end;

begin
  Result := '';
  LFound := False;
  LFits := False;
  LWhy := '';
  Visit(ATypeNode);
  if LFound and not LFits then
    Result := LWhy;
end;

function ClassCompleteFor(const ATree: TPasTree;
  APasLine, APasCol: Integer;
  const AOptions: TLspClassCompleteOptions): TLspClassCompleteAnswer;
var
  LImpls: TDictionary<string, Boolean>;
  LDecls: TList<TDeclCandidate>;
  LIdx, LNameFirst, LNameLast, LBody, LLine: Integer;
  LChain, LName, LKey: string;
  LSkip: Boolean;
  LCand: TDeclCandidate;
  LEdit: TLspClassEdit;
  LDots: Integer;
  LSegments: TArray<string>;
  // ---- existing bodies, the neighbours new ones are placed among
  LSites: TList<TImplSite>;
  LSiteByKey: TDictionary<string, Integer>;
  LSite: TImplSite;
  LNew: TList<Integer>;
  LAnchors: TArray<TBodyAnchor>;
  LTop: Integer;
  // ---- the orphan-implementation pass (declaration from a stray body)
  LDeclaredKeys: TDictionary<string, Boolean>;
  LOrphans: TList<TOrphanCandidate>;
  // TypeKey -> the joined declaration lines plus the FIRST one's NameOffset.
  LOrphansByType: TDictionary<string, TOrphanCandidate>;
  LOrphanCand: TOrphanCandidate;
  LOrphanIdx: Integer;
  LOrphanGroup: TOrphanCandidate;
  LHasOrphan: Boolean;
  // Where an orphan's OWN declaration lands: the edit that carries it (its
  // raw position, which InsertedLinesAhead is asked about), the lines from
  // that edit's line down to the declaration, and the column of its name.
  LOrphanEditLine, LOrphanEditCol, LOrphanLineOffset, LOrphanCaretCol: Integer;
  // The caret's own free routine, when it is a body: its declaration-to-be.
  LFreeOrphan: TOrphanCandidate;
  LHasFreeOrphan, LFreeBlankLine, LSameName: Boolean;
  LFreeIndent: string;
  // ---- the property-accessor pass
  LTypeName, LPropType, LIndexParams, LWord, LSpecText, LAccessorName,
    LSetterBody, LReadField, LAllText, LMisfit: string;
  // A type's new members, by where they go (MemberAnchorsOf).
  LFieldText, LClassFieldText, LMethodText: string;
  LProp, LSpec, LTarget, LPropName, LSpecVis, LProbeLine, LProbeCol: Integer;
  LVis: TPasVisibleToken;
  LMembers: TDictionary<string, Boolean>;
  LIsMethod, LIsInterface, LBareField, LDeclare: Boolean;
  LMemberAnchors: TMemberAnchors;
  LMemberEdits: TArray<TLspClassEdit>;
  // ---- the caret's scope
  LScopeAll, LScopeIsRoutine: Boolean;
  LScopeKey, LScopeName, LTypeKey: string;
  LBestNode, LBestSize, LSize: Integer;
  // ---- inherited members
  LTypeByKey: TDictionary<string, Integer>;
  LSeen: TDictionary<string, Boolean>;
  LAncestorsUnknown: Boolean;
  // ---- identities (RoutineKey)
  LAliases: TTypeAliases;
  LEol, LNameOnly, LScopeNameOnly: string;
  // Bodies that leave their parameter list out, by name: each implements
  // the declaration of that name (dcc allows it for one not overloaded).
  LBareImpls: TDictionary<string, Boolean>;
  // Every declared routine's name-only key.
  LDeclaredNames: TDictionary<string, Boolean>;
  LBareScope: Boolean;
  // The first property that names a member being written: the members go
  // ahead of it (MemberAnchorsOf).
  LDeadline, LTextBefore: Integer;
  LPropDisplay: string;

  { Has the declaration with AKey (name-only ANameOnly) a body? Its own
    exactly, or a body of its name with no parameter list - unless that body
    belongs to a parameterless declaration of the same name. }
  function IsImplemented(const AKey, ANameOnly: string): Boolean;
  begin
    Result := LImpls.ContainsKey(AKey) or
      (LBareImpls.ContainsKey(ANameOnly) and
       not LDeclaredKeys.ContainsKey(ANameOnly + '()'));
  end;

  procedure AddLine(var AText: string; const ALine: string);
  begin
    if ALine = '' then
      Exit;
    if AText <> '' then
      AText := AText + sLineBreak;
    AText := AText + ALine;
  end;

  { An accessor FIELD - a `class var` for a class property, whose storage is
    the type's, not an instance's. }
  procedure AddField(AProp: Integer; const AName: string);
  begin
    if ATree.Nodes[AProp].Aux = 1 then
      AddLine(LClassFieldText, 'class var ' + AName + ': ' + LPropType + ';')
    else
      AddLine(LFieldText, AName + ': ' + LPropType + ';');
  end;

  { An accessor METHOD: declared in the type and - outside an interface,
    whose implementors write them - given a body like any declaration,
    ordered where the property sits. The member text is the body's header
    too, with the type spliced in: one source for both, so the two can never
    disagree. }
  procedure AddMethod(AProp: Integer; const AName, AWord, ABodyLine: string);
  var
    LDecl: string;
    LUnused: Boolean;
    LAccessor: TDeclCandidate;
  begin
    LDecl := AccessorDecl(ATree, AProp, AName, AWord, LPropType, LIndexParams,
      True, LUnused);
    AddLine(LMethodText, LDecl);
    if LIsInterface then
      Exit;
    LAccessor := Default(TDeclCandidate);
    // Keyed by the parameters it is declared with, like any declaration: an
    // indexed accessor's body names its index.
    if SameText(AWord, 'read') then
      LAccessor.Key := MakeKey(LChain, AName,
        ParamsKeyOfText(LIndexParams, LAliases))
    else
      LAccessor.Key := MakeKey(LChain, AName, ParamsKeyOfText(LIndexParams +
        '; const Value: ' + LPropType, LAliases));
    LAccessor.TypeKey := LTypeKey;
    LAccessor.Name := LChain + '.' + AName;
    LAccessor.Chain := LChain;
    LAccessor.NameLower := LowerCase(AName);
    LAccessor.OrderTok := ATree.NodeLeftmostVis(AProp);
    LAccessor.Seq := LDecls.Count;
    LAccessor.Header := AccessorImplHeader(LDecl, LChain);
    LAccessor.BodyLine := ABodyLine;
    LDecls.Add(LAccessor);
  end;

  procedure AddEdit(ALine, ACol: Integer; const AKind, AText: string);
  begin
    LEdit := Default(TLspClassEdit);
    LEdit.Line := ALine;
    LEdit.Col := ACol;
    LEdit.Kind := AKind;
    LEdit.Name := LChain;
    LEdit.Text := AText;
    LMemberEdits := LMemberEdits + [LEdit];
  end;

begin
  Result := Default(TLspClassCompleteAnswer);
  Result.Provider := 'pastree/classComplete';
  LImpls := TDictionary<string, Boolean>.Create;
  LDecls := TList<TDeclCandidate>.Create;
  LDeclaredKeys := TDictionary<string, Boolean>.Create;
  LOrphans := TList<TOrphanCandidate>.Create;
  LOrphansByType := TDictionary<string, TOrphanCandidate>.Create;
  LTypeByKey := TDictionary<string, Integer>.Create;
  LSites := TList<TImplSite>.Create;
  LSiteByKey := TDictionary<string, Integer>.Create;
  LNew := TList<Integer>.Create;
  LBareImpls := TDictionary<string, Boolean>.Create;
  LDeclaredNames := TDictionary<string, Boolean>.Create;
  LAliases := TypeAliasesOf(ATree);
  LEol := DocumentEol(ATree);
  try
    { THE SCOPE: the type the caret is in, or the one free routine it is in.
      Not the whole unit - that was the first design (one answer per file,
      fewer presses) and it is what turned one press on an empty line of
      uaviTypes.pas into eight classes' worth of edits the user had not asked
      about and could not review (2026-09-05). The native command completes
      the class at the caret, and so, now, does this one; a free routine is
      its own scope because it belongs to no class. (0, 0) keeps the
      whole-unit answer for a client with no caret to send. }
    LScopeAll := APasLine <= 0;
    LScopeIsRoutine := False;
    LScopeKey := '';
    LScopeName := '';
    if not LScopeAll then
    begin
      // The innermost routine around the caret: a body, or a declaration.
      LBestNode := NIL_NODE;
      LBestSize := MaxInt;
      for LIdx := 0 to High(ATree.Nodes) do
        if (ATree.Nodes[LIdx].Kind = nkRoutine) and
           NodeContains(ATree, LIdx, APasLine, APasCol, LSize) and
           (LSize < LBestSize) then
        begin
          LBestNode := LIdx;
          LBestSize := LSize;
        end;
      // A NESTED routine is part of the one it is nested in: the caret in
      // a helper inside `TFoo.Bar` is in TFoo.Bar, and in one inside a free
      // routine is in that routine. Climbed to the outermost, since the
      // nested one has no scope of its own (it was "not in a class or a
      // routine" until the 2026-12-11 audit).
      if LBestNode <> NIL_NODE then
      begin
        LIdx := ATree.Nodes[LBestNode].Parent;
        while LIdx <> NIL_NODE do
        begin
          if ATree.Nodes[LIdx].Kind = nkRoutine then
            LBestNode := LIdx;
          LIdx := ATree.Nodes[LIdx].Parent;
        end;
      end;
      LSkip := False;
      LChain := '';
      if LBestNode <> NIL_NODE then
      begin
        // A member declaration knows its type from its parents; an
        // implementation carries it in its own dotted name.
        LChain := TypeChain(ATree, LBestNode, LSkip);
        if (LChain = '') and not LSkip and
           RoutineName(ATree, LBestNode, LNameFirst, LNameLast, LSegments) then
        begin
          if Length(LSegments) > 1 then
            LChain := string.Join('.', LSegments, 0, Length(LSegments) - 1)
          else
          begin
            LScopeIsRoutine := True;
            LScopeKey := RoutineKey(ATree, LBestNode, LNameFirst, LNameLast,
              '', LSegments[0], LAliases, LScopeNameOnly);
            LScopeName := LSegments[0];
          end;
        end;
      end;
      // No routine, or one whose type the walk could not name (an
      // interface's method): the innermost TYPE, then. Its span starts at
      // its NAME - `TFirst = class(...)` - not at the `class` keyword the
      // type node starts at: the caret on the name is in the class.
      if (LChain = '') and not LScopeIsRoutine then
      begin
        LBestNode := NIL_NODE;
        LBestSize := MaxInt;
        for LIdx := 0 to High(ATree.Nodes) do
          if (ATree.Nodes[LIdx].Kind in [nkClassType, nkRecordType,
               nkObjectType, nkHelperType, nkInterfaceType]) and
             (NodeContains(ATree, LIdx, APasLine, APasCol, LSize) or
              ((ATree.Nodes[LIdx].Parent <> NIL_NODE) and
               (ATree.Nodes[ATree.Nodes[LIdx].Parent].Kind = nkTypeDecl) and
               NodeContains(ATree, ATree.Nodes[LIdx].Parent, APasLine,
                 APasCol, LSize))) and
             (LSize < LBestSize) then
          begin
            LBestNode := LIdx;
            LBestSize := LSize;
          end;
        if LBestNode <> NIL_NODE then
        begin
          LTypeName := TypeNameOf(ATree, LBestNode);
          LChain := TypeChain(ATree, LBestNode, LSkip);
          if LChain <> '' then
            LChain := LChain + '.' + LTypeName
          else
            LChain := LTypeName;
        end;
      end;
      if not LScopeIsRoutine then
      begin
        if LChain = '' then
        begin
          Result.Provider := 'pastree/classComplete: the caret is not in a '
            + 'class or a routine - nothing to complete';
          Exit;
        end;
        LScopeKey := TypeKeyOf(LChain);
        LScopeName := LChain;
      end;
    end;
    LBareScope := False;

    LHasFreeOrphan := False;
    for LIdx := 0 to High(ATree.Nodes) do
    begin
      if ATree.Nodes[LIdx].Kind <> nkRoutine then
        Continue;
      if not RoutineName(ATree, LIdx, LNameFirst, LNameLast, LSegments) then
        Continue;
      LDots := Length(LSegments);
      LBody := ChildOfKind(ATree, LIdx, nkRoutineBody);
      if LBody <> NIL_NODE then
      begin
        // An implementation. Its OWN name carries the qualification (a method
        // is implemented at unit level, not inside its class), so the chain
        // comes from the leading segments.
        LChain := '';
        if LDots > 1 then
          LChain := string.Join('.', LSegments, 0, LDots - 1);
        LKey := RoutineKey(ATree, LIdx, LNameFirst, LNameLast, LChain,
          LSegments[LDots - 1], LAliases, LNameOnly);
        // A neighbour for new bodies - unless it is nested in another body
        // (TypeChain says so), which is nobody's neighbour at unit level.
        TypeChain(ATree, LIdx, LSkip);
        if LSkip then
        begin
          // A nested routine implements nothing at unit level: its key must
          // not answer for a method or a free routine of the same name.
          Continue;
        end;
        LImpls.AddOrSetValue(LKey, True);
        // No parameter list at all - `procedure TFoo.Bar;` - is how dcc lets
        // a body of a routine that is not overloaded leave it out; such a
        // body implements the declaration of its name, whatever its
        // parameters (a second body and declaration until the 2026-12-11
        // audit).
        if IsBareBody(ATree, LIdx, LNameLast) then
          LBareImpls.AddOrSetValue(LNameOnly, True);
        if ImplSiteOf(ATree, LIdx, LSite) then
        begin
          LSite.Key := LKey;
          LSite.TypeKey := TypeKeyOf(LChain);
          LSite.NameLower := LowerCase(StripGenerics(LSegments[LDots - 1]));
          if not LSiteByKey.ContainsKey(LKey) then
            LSiteByKey.Add(LKey, LSites.Count);
          LSites.Add(LSite);
        end;
        { An ORPHAN candidate - `TFoo.Bar` with no declaration in TFoo. Built
          unconditionally here and filtered once every declaration in the
          unit has been seen (below), because the real declaration can sit
          AFTER this implementation in ATree.Nodes (arena order, not source
          order). A free routine (LDots = 1) has no class to be orphaned
          from; a body with no declaration is legal there, and gets one in
          the interface section only when the caret is in it - see the free
          orphan below. }
        if LDots > 1 then
        begin
          LOrphanCand := Default(TOrphanCandidate);
          LOrphanCand.Key := LKey;
          LOrphanCand.NameOnly := LNameOnly;
          LOrphanCand.Bare := IsBareBody(ATree, LIdx, LNameLast);
          LOrphanCand.TypeKey := TypeKeyOf(LChain);
          LOrphanCand.Header := BuildHeader(ATree, LIdx, LNameFirst, LNameLast,
            '', LSegments[LDots - 1], {AKeepDirectives} True, LEol,
            LOrphanCand.NameOffset);
          if LOrphanCand.Header <> '' then
            LOrphans.Add(LOrphanCand);
        end
        else if LScopeIsRoutine and (LKey = LScopeKey) then
        begin
          // The caret's free routine as a body: a declaration candidate,
          // filtered below once every declaration has been seen.
          LFreeOrphan := Default(TOrphanCandidate);
          LFreeOrphan.Key := LKey;
          LFreeOrphan.NameOnly := LNameOnly;
          LFreeOrphan.Bare := IsBareBody(ATree, LIdx, LNameLast);
          LFreeOrphan.Header := BuildHeader(ATree, LIdx, LNameFirst, LNameLast,
            '', LSegments[0], {AKeepDirectives} True, LEol,
            LFreeOrphan.NameOffset);
          LHasFreeOrphan := LFreeOrphan.Header <> '';
          LBareScope := LFreeOrphan.Bare;
        end;
        Continue;
      end;
      if HasNoBodyDirective(ATree, LIdx) then
        Continue;
      LChain := TypeChain(ATree, LIdx, LSkip);
      if LSkip then
        Continue;
      // A declaration is never qualified (`procedure IFoo.Bar = Baz` parses as
      // a method resolution, not a routine), so its name is the last segment.
      LName := LSegments[LDots - 1];
      LCand := Default(TDeclCandidate);
      LCand.Key := RoutineKey(ATree, LIdx, LNameFirst, LNameLast, LChain,
        LName, LAliases, LNameOnly);
      LCand.NameOnly := LNameOnly;
      LCand.TypeKey := TypeKeyOf(LChain);
      LCand.Name := LName;
      if LChain <> '' then
        LCand.Name := LChain + '.' + LName;
      LCand.Chain := LChain;
      LCand.NameLower := LowerCase(StripGenerics(LName));
      LCand.OrderTok := ATree.NodeLeftmostVis(LIdx);
      LCand.Seq := LDecls.Count;
      if LChain = '' then
        LCand.Header := BuildHeader(ATree, LIdx, LNameFirst, LNameLast, '',
          LEol)
      else
        LCand.Header := BuildHeader(ATree, LIdx, LNameFirst, LNameLast,
          LChain + '.', LEol);
      if LCand.Header = '' then
        Continue;
      LDecls.Add(LCand);
      LDeclaredKeys.AddOrSetValue(LCand.Key, True);
      LDeclaredNames.AddOrSetValue(LNameOnly, True);
    end;

    { Which orphan candidates truly have no declaration anywhere in the unit,
      now that every declaration has been seen. Grouped by TYPE, so a type
      with several orphaned methods gets its declarations in ONE member edit -
      the same rule the property pass below follows, and for the same reason:
      one edit per PLACE, not one per routine. }
    for LOrphanIdx := 0 to LOrphans.Count - 1 do
    begin
      LOrphanCand := LOrphans[LOrphanIdx];
      if LDeclaredKeys.ContainsKey(LOrphanCand.Key) then
        Continue;
      // A body with no parameter list belongs to the declaration of its name.
      if LOrphanCand.Bare and LDeclaredNames.ContainsKey(LOrphanCand.NameOnly)
      then
        Continue;
      // Only the caret's own type gets its orphans back.
      if not LScopeAll and
         (LScopeIsRoutine or (LOrphanCand.TypeKey <> LScopeKey)) then
        Continue;
      if LOrphansByType.TryGetValue(LOrphanCand.TypeKey, LOrphanGroup) then
      begin
        // Joined onto the type's group; the group keeps the FIRST orphan's
        // NameOffset, since that is the line the caret will go to.
        LOrphanGroup.Header := LOrphanGroup.Header + sLineBreak +
          LOrphanCand.Header;
        LOrphansByType[LOrphanCand.TypeKey] := LOrphanGroup;
      end
      else
        LOrphansByType.Add(LOrphanCand.TypeKey, LOrphanCand);
    end;

    { PROPERTY ACCESSORS. A second kind of edit, and the half the user called
      the one that is really missing: `read GetFoo` with no GetFoo declares
      the method (and gets a body like any other), `read FFoo` with no FFoo
      declares the field. Each type gets at most one edit per PLACE - its
      fields, its methods (MemberAnchorsOf) - so its private section is
      touched once for each. }
    LOrphanEditLine := 0;
    LOrphanEditCol := 0;
    LOrphanLineOffset := 0;
    LOrphanCaretCol := 0;
    // Every named type this unit declares, by bare name - what an ancestor
    // clause is resolved against (WalkAncestors). A forward declaration
    // (`TFoo = class;`) has no members and must not shadow the real one.
    for LIdx := 0 to High(ATree.Nodes) do
    begin
      if not (ATree.Nodes[LIdx].Kind in [nkClassType, nkRecordType,
        nkObjectType, nkHelperType, nkInterfaceType]) then
        Continue;
      LTypeKey := LowerCase(StripGenerics(TypeNameOf(ATree, LIdx)));
      if LTypeKey = '' then
        Continue;
      if ((ATree.Nodes[LIdx].Kind = nkClassType) and
          (ATree.Nodes[LIdx].Aux = 1)) or
         ((ATree.Nodes[LIdx].Kind = nkInterfaceType) and
          (ATree.Nodes[LIdx].Aux and 2 <> 0)) then
      begin
        if not LTypeByKey.ContainsKey(LTypeKey) then
          LTypeByKey.Add(LTypeKey, LIdx);
      end
      else
        LTypeByKey.AddOrSetValue(LTypeKey, LIdx);
    end;
    for LIdx := 0 to High(ATree.Nodes) do
    begin
      if not (ATree.Nodes[LIdx].Kind in [nkClassType, nkRecordType,
        nkObjectType, nkHelperType, nkInterfaceType]) then
        Continue;
      // An INTERFACE takes part here even though it takes no part in the body
      // pass: its properties still need accessor METHODS declared - it has no
      // fields to point at and no bodies of its own, so a specifier there can
      // only be a method, and only its implementors write it.
      LIsInterface := ATree.Nodes[LIdx].Kind = nkInterfaceType;
      LTypeName := TypeNameOf(ATree, LIdx);
      if LTypeName = '' then
        Continue;   // an anonymous/inline type has no implementation to write
      LChain := TypeChain(ATree, LIdx, LSkip);
      if LSkip and not LIsInterface then
        Continue;
      if LChain <> '' then
        LChain := LChain + '.' + LTypeName
      else
        LChain := LTypeName;
      LTypeKey := TypeKeyOf(LChain);
      // Only the caret's own type - see the scope block above.
      if not LScopeAll and (LScopeIsRoutine or (LTypeKey <> LScopeKey)) then
        Continue;
      LMembers := TDictionary<string, Boolean>.Create;
      LSeen := TDictionary<string, Boolean>.Create;
      try
        CollectMemberNames(ATree, LIdx, LMembers);
        LAncestorsUnknown := not WalkAncestors(ATree, LIdx, LTypeByKey,
          LMembers, LSeen);
        // Orphan declarations for THIS type, if any - seeded first, so an
        // orphan's declaration is always the first line of the method block
        // (the caret rule below depends on it). An interface never orphans
        // (it has no implementations of its own to be missing a declaration
        // for).
        LFieldText := '';
        LClassFieldText := '';
        LMethodText := '';
        LHasOrphan := not LIsInterface and
          LOrphansByType.TryGetValue(LTypeKey, LOrphanGroup);
        if LHasOrphan then
          LMethodText := LOrphanGroup.Header;
        LDeadline := NIL_NODE;
        LProp := ATree.Nodes[LIdx].FirstChild;
        while LProp <> NIL_NODE do
        begin
          if ATree.Nodes[LProp].Kind <> nkPropertyDecl then
          begin
            LProp := ATree.Nodes[LProp].NextSibling;
            Continue;
          end;
          LTextBefore := Length(LFieldText) + Length(LClassFieldText) +
            Length(LMethodText);
          LPropType := PropertyTypeText(ATree, LProp);
          LIndexParams := PropertyIndexParams(ATree, LProp);
          // An `index N` SPECIFIER passes N to the accessors as their first
          // argument - `GetCoord(Index: Integer)`; without the parameter they
          // are E2008 against the property (the 2026-12-11 audit).
          if (LIndexParams = '') and HasIndexSpec(ATree, LProp) then
            LIndexParams := 'Index: Integer';
          { A property with NEITHER read NOR write is the shape the user
            actually types first - `property X: Integer;` - and it does not
            compile until something backs it. Completed the way the native
            command completes it (Alex, 2026-09-23): `read FX write SetX`, a
            field to read and a setter that writes it. Until then both were
            methods (the user's earlier call, 2026-08-23), which left every
            plain property two stubs to fill in.

            BOTH METHODS where a field cannot stand: an interface has no
            fields, a helper no instance fields, and an indexed property -
            `[Index: Integer]` or an `index` specifier - no field could take
            the index. `read`/`write` are written into the property line
            itself: an accessor the property does not point at would be dead
            code, so the edits go together or not at all. }
          if (LPropType <> '') and not PropertyHasAccessor(ATree, LProp) then
          begin
            LPropName := ChildOfKind(ATree, LProp, nkIdent);
            LSpecVis := PropertySpecInsertVis(ATree, LProp);
            if (LPropName <> NIL_NODE) and (LSpecVis > 0) then
            begin
              LPropDisplay := Flatten(ATree.NodeSpanText(LPropName));
              // `&Type` is the escape that lets a reserved word be a name;
              // the names built from it are not reserved and take no `&` -
              // `F&Type` is E2029 (the 2026-12-11 audit).
              LName := LPropDisplay;
              if LName.StartsWith('&') then
                LName := Copy(LName, 2, MaxInt);
              LBareField := not LIsInterface and
                (ATree.Nodes[LIdx].Kind <> nkHelperType) and
                (LIndexParams = '') and not HasIndexSpec(ATree, LProp);
              // A name the type already has - its own or an in-unit
              // ancestor's - is pointed at, not declared a second time. One
              // of its own that cannot back this property refuses the whole
              // press and says which: pointed at, it is E2010 / E2008, and
              // the user is told nothing (AccessorMisfit).
              if LBareField then
                LMisfit := AccessorMisfit(ATree, LIdx, 'F' + LName, 'field',
                  LPropType, '', LAliases)
              else
                LMisfit := AccessorMisfit(ATree, LIdx, 'Get' + LName, 'read',
                  LPropType, LIndexParams, LAliases);
              if LMisfit = '' then
                LMisfit := AccessorMisfit(ATree, LIdx, 'Set' + LName, 'write',
                  LPropType, LIndexParams, LAliases);
              if LMisfit <> '' then
              begin
                Result.Provider := 'pastree/classComplete: ' + LMisfit +
                  ' - property ' + LPropDisplay + ': ' + LPropType +
                  ' cannot use it';
                Exit;
              end;
              if LBareField then
              begin
                LAccessorName := 'F' + LName;
                if not LMembers.ContainsKey(LowerCase(LAccessorName)) then
                begin
                  LMembers.AddOrSetValue(LowerCase(LAccessorName), True);
                  AddField(LProp, LAccessorName);
                end;
                LSetterBody := LAccessorName + ' := Value;';
              end
              else
              begin
                // Get/Set, not Read/Write: the convention the whole language
                // writes accessors in, and the one our own Get/Set rule
                // recognises when the user writes the specifier by hand.
                LAccessorName := 'Get' + LName;
                if not LMembers.ContainsKey(LowerCase(LAccessorName)) then
                begin
                  LMembers.AddOrSetValue(LowerCase(LAccessorName), True);
                  AddMethod(LProp, LAccessorName, 'read', '');
                end;
                LSetterBody := '';
              end;
              LSpecText := ' read ' + LAccessorName;
              LAccessorName := 'Set' + LName;
              if not LMembers.ContainsKey(LowerCase(LAccessorName)) then
              begin
                LMembers.AddOrSetValue(LowerCase(LAccessorName), True);
                AddMethod(LProp, LAccessorName, 'write', LSetterBody);
              end;
              LSpecText := LSpecText + ' write ' + LAccessorName;
              LEdit := Default(TLspClassEdit);
              LVis := ATree.Source.Visible[LSpecVis];
              with ATree.Source.Files[LVis.FileId] do
                OffsetToLineCol(Tokens[LVis.TokenIndex].EndPos,
                  LEdit.Line, LEdit.Col);
              LEdit.Text := LSpecText;
              LEdit.Kind := 'spec';
              LEdit.Name := LChain + '.' + LPropDisplay;
              LMemberEdits := LMemberEdits + [LEdit];
            end;
          end;
          LSpec := ATree.Nodes[LProp].FirstChild;
          while LSpec <> NIL_NODE do
          begin
            if (ATree.Nodes[LSpec].Kind = nkPropSpec) and (LPropType <> '') then
            begin
              LWord := ATree.NodeText(LSpec);
              LTarget := ChildOfKind(ATree, LSpec, nkIdent);
              if (SameText(LWord, 'read') or SameText(LWord, 'write')) and
                 (LTarget <> NIL_NODE) then
              begin
                LName := Flatten(ATree.NodeSpanText(LTarget));
                // A dotted specifier (`read FInner.Value`) names something
                // that is not this type's to declare.
                if (Pos('.', LName) = 0) and
                   not LMembers.ContainsKey(LowerCase(LName)) then
                begin
                  // Get/Set-shaped is a METHOD, anything else a FIELD - the
                  // rule AccessorDecl states; an interface has only methods.
                  LIsMethod := LIsInterface or IsGetSetShaped(LName);
                  { A name missing from the member set may still be
                    INHERITED when an ancestor lives in another unit
                    (WalkAncestors). Then the last analysis is asked - it can
                    see that ancestor, and whether the name is visible from
                    here. Without one the rule is conservative: a FIELD name
                    is left alone - `read Code` on a TLabNameObject
                    descendant is the parent's Code, not a field to invent
                    (uaviTypes.pas, 2026-09-05) - while a Get/Set-shaped name
                    still gets its method, since pointing a new property at a
                    foreign base's accessor is not how anyone writes Delphi.
                    An interface with a foreign ancestor gets nothing then:
                    its specifiers are methods, and inheriting the getter
                    from the base interface is the common case. }
                  if not LAncestorsUnknown then
                    LDeclare := True
                  else if Assigned(AOptions.Probe) and
                    TokenPos(ATree, ATree.Nodes[LTarget].LastToken, True,
                      LProbeLine, LProbeCol) then
                    LDeclare := not AOptions.Probe(LProbeLine, LProbeCol, LName)
                  else
                    LDeclare := LIsMethod and not LIsInterface;
                  if LDeclare then
                  begin
                    // Claimed immediately: two properties may share an
                    // accessor, and it is declared once.
                    LMembers.AddOrSetValue(LowerCase(LName), True);
                    if not LIsMethod then
                      AddField(LProp, LName)
                    else
                    begin
                      // A setter of a property that READS a field writes
                      // that field, as the native command's does.
                      LSetterBody := '';
                      if SameText(LWord, 'write') and (LIndexParams = '') and
                         not HasIndexSpec(ATree, LProp) then
                      begin
                        LReadField := ReadFieldOf(ATree, LProp);
                        if LReadField <> '' then
                          LSetterBody := LReadField + ' := Value;';
                      end;
                      AddMethod(LProp, LName, LWord, LSetterBody);
                    end;
                  end;
                end;
              end;
            end;
            LSpec := ATree.Nodes[LSpec].NextSibling;
          end;
          if (LDeadline = NIL_NODE) and (Length(LFieldText) +
             Length(LClassFieldText) + Length(LMethodText) > LTextBefore) then
            LDeadline := LProp;
          LProp := ATree.Nodes[LProp].NextSibling;
        end;
        if (LFieldText = '') and (LClassFieldText = '') and
           (LMethodText = '') then
          Continue;
        if not MemberAnchorsOf(ATree, LIdx, not LIsInterface, LDeadline,
          LMemberAnchors) then
          Continue;
        if LMemberAnchors.NewSection then
        begin
          // One new `private` section holds everything, fields first (E2169),
          // instance fields ahead of `class var` ones (which would otherwise
          // make them class-side too). Written in front of whatever follows
          // - the type's `end`, or its first section - so it ends on the
          // indentation that token had, since we are standing on its column.
          LAllText := '';
          AddLine(LAllText, LFieldText);
          AddLine(LAllText, LClassFieldText);
          AddLine(LAllText, LMethodText);
          AddEdit(LMemberAnchors.Line, LMemberAnchors.Col, 'member',
            'private' + sLineBreak +
            IndentLines(LAllText, LMemberAnchors.Indent) + sLineBreak +
            LMemberAnchors.SectionIndent);
          // Past the header and every field line.
          LLine := 1;
          if (LFieldText <> '') or (LClassFieldText <> '') then
            LLine := LLine + LineBreaksIn(LAllText) -
              LineBreaksIn(LMethodText);
        end
        else
        begin
          // Into the existing section: a line break puts each block on a
          // fresh line, level with its neighbours.
          if (LFieldText <> '') or (LClassFieldText <> '') then
            if (LMemberAnchors.FieldLine = LMemberAnchors.ClassFieldLine) and
               (LMemberAnchors.FieldCol = LMemberAnchors.ClassFieldCol) then
            begin
              LAllText := '';
              AddLine(LAllText, LFieldText);
              AddLine(LAllText, LClassFieldText);
              AddEdit(LMemberAnchors.FieldLine, LMemberAnchors.FieldCol,
                'field', sLineBreak +
                IndentLines(LAllText, LMemberAnchors.FieldIndent));
            end
            else
            begin
              if LFieldText <> '' then
                AddEdit(LMemberAnchors.FieldLine, LMemberAnchors.FieldCol,
                  'field', sLineBreak +
                  IndentLines(LFieldText, LMemberAnchors.FieldIndent));
              if LClassFieldText <> '' then
                AddEdit(LMemberAnchors.ClassFieldLine,
                  LMemberAnchors.ClassFieldCol, 'field', sLineBreak +
                  IndentLines(LClassFieldText, LMemberAnchors.FieldIndent));
            end;
          if LMethodText <> '' then
            AddEdit(LMemberAnchors.Line, LMemberAnchors.Col, 'member',
              sLineBreak + IndentLines(LMethodText, LMemberAnchors.Indent));
          LLine := 1;
        end;
        { The orphan's declaration is the method block's FIRST line. Recorded
          raw, with the edit that carries it: a client that just typed the
          implementation wants the caret ON the declaration it asked for -
          the symmetric answer to syncPrototypes putting the caret on the
          OTHER half when a declaration is what was edited. Earliest wins,
          when more than one type has an orphan.

          InsertedLinesAhead is asked about the EDIT's own position, not the
          declaration's line: the declaration's line (one past the edit's)
          would count this edit's own inserted breaks a second time, on top
          of the offset already applied here, and land the caret one line too
          far (a live check, 2026-09-05: the declaration itself was right,
          the caret landed on the member after it). }
        if LHasOrphan and ((LOrphanEditLine = 0) or
           (LMemberAnchors.Line < LOrphanEditLine)) then
        begin
          LOrphanEditLine := LMemberAnchors.Line;
          LOrphanEditCol := LMemberAnchors.Col;
          LOrphanLineOffset := LLine;
          // 1-based: past the indent, past `procedure `/`class function `,
          // ON the identifier - where Go To Definition would put it.
          LOrphanCaretCol := Length(LMemberAnchors.Indent) + 1 +
            LOrphanGroup.NameOffset;
        end;
      finally
        LSeen.Free;
        LMembers.Free;
      end;
    end;

    { THE FREE ORPHAN: the caret in the body of a free routine declared
      nowhere in the unit - the declaration goes into the interface section,
      as native Ctrl+Shift+C does it (Alex, 2026-10-29: IntToStrSep2 answered
      "nothing to implement"). Only at the caret, never for the whole unit: a
      body without a declaration is a legal implementation-only helper, and
      publishing every one of those is not what anybody pressed the key for.
      A routine of the same name declared with OTHER parameters and no
      `overload` is a signature being edited - syncPrototypes' question; a
      second declaration would only be E2004, so it is refused with that. }
    if LHasFreeOrphan and not LDeclaredKeys.ContainsKey(LScopeKey) and
       not (LBareScope and LDeclaredNames.ContainsKey(LFreeOrphan.NameOnly))
    then
    begin
      LSameName := False;
      for LIdx := 0 to LDecls.Count - 1 do
        if (LDecls[LIdx].Chain = '') and
           (LDecls[LIdx].NameLower = LowerCase(StripGenerics(LScopeName))) then
          LSameName := True;
      if LSameName and
         (Pos(' overload;', LowerCase(LFreeOrphan.Header)) = 0) then
      begin
        Result.Provider := 'pastree/classComplete: ' + LScopeName +
          ' is declared with other parameters - nothing to declare';
        Exit;
      end;
      if not FreeDeclAnchor(ATree, LOrphanEditLine, LOrphanEditCol,
        LFreeIndent, LFreeBlankLine) then
      begin
        Result.Provider := 'pastree/classComplete: no interface section to '
          + 'declare ' + LScopeName + ' in';
        Exit;
      end;
      LChain := LScopeName;
      if LFreeBlankLine then
      begin
        AddEdit(LOrphanEditLine, LOrphanEditCol, 'member',
          sLineBreak + sLineBreak + LFreeOrphan.Header);
        LOrphanLineOffset := 2;
      end
      else
      begin
        AddEdit(LOrphanEditLine, LOrphanEditCol, 'member',
          sLineBreak + LFreeIndent + LFreeOrphan.Header);
        LOrphanLineOffset := 1;
      end;
      LOrphanCaretCol := Length(LFreeIndent) + 1 + LFreeOrphan.NameOffset;
    end;

    // Declaration order is source order, and the arena is not in source
    // order (leaves are allocated first) - so sort by the first token.
    LDecls.Sort(TComparer<TDeclCandidate>.Construct(
      function(const A, B: TDeclCandidate): Integer
      begin
        Result := A.OrderTok - B.OrderTok;
        if Result = 0 then
          Result := A.Seq - B.Seq;
      end));

    for LIdx := 0 to LDecls.Count - 1 do
    begin
      LKey := LDecls[LIdx].Key;
      // The caret's scope: the type's members, or the one free routine.
      if not LScopeAll then
        if LScopeIsRoutine then
        begin
          if LKey <> LScopeKey then
            Continue;
        end
        else if LDecls[LIdx].TypeKey <> LScopeKey then
          Continue;
      if IsImplemented(LKey, LDecls[LIdx].NameOnly) then
        Continue;
      // A duplicate declaration (the same routine declared twice) must not
      // produce two bodies.
      LImpls.AddOrSetValue(LKey, True);
      LNew.Add(LIdx);
    end;

    if (LNew.Count = 0) and (Length(LMemberEdits) = 0) then
    begin
      Result.Provider := 'pastree/classComplete: nothing to implement';
      if LScopeName <> '' then
        Result.Provider := Result.Provider + ' in ' + LScopeName;
      Exit;
    end;
    Result.Edits := LMemberEdits;
    if not PlaceBodies(ATree, LDecls, LNew, LSites, LSiteByKey,
      LDeclaredKeys, AOptions.BodyOrder, LAnchors) then
    begin
      Result.Edits := nil;
      Result.Provider :=
        'pastree/classComplete: no implementation section to insert into';
      Exit;
    end;
    LTop := -1;
    for LIdx := 0 to High(LAnchors) do
    begin
      LEdit := Default(TLspClassEdit);
      LEdit.Line := LAnchors[LIdx].Line;
      LEdit.Col := LAnchors[LIdx].Col;
      LEdit.Text := LAnchors[LIdx].Text;
      LEdit.Kind := 'body';
      LEdit.Name := LAnchors[LIdx].Names;
      Result.Edits := Result.Edits + [LEdit];
      if (LTop < 0) or (LAnchors[LIdx].Line < LAnchors[LTop].Line) or
         ((LAnchors[LIdx].Line = LAnchors[LTop].Line) and
          (LAnchors[LIdx].Col < LAnchors[LTop].Col)) then
        LTop := LIdx;
    end;
    if LTop >= 0 then
    begin
      // The caret goes on the indented body line of the TOPMOST stub. Plus
      // every line the edits ahead of it insert - they are applied too, and
      // the caret is a position in the finished text.
      Result.CaretLine := LAnchors[LTop].Line + LAnchors[LTop].CaretOffset +
        InsertedLinesAhead(Result.Edits, LAnchors[LTop].Line,
          LAnchors[LTop].Col, EditKindRank('body'));
      Result.CaretCol := 3;
    end
    else if LOrphanEditLine > 0 then
    begin
      // No bodies to write, but at least one orphan got its declaration back:
      // the caret goes there - the mirror of syncPrototypes landing on the
      // OTHER half, and of the body caret above landing on the stub just
      // generated from a declaration.
      Result.CaretLine := LOrphanEditLine + LOrphanLineOffset +
        InsertedLinesAhead(Result.Edits, LOrphanEditLine, LOrphanEditCol,
          EditKindRank('member'));
      Result.CaretCol := LOrphanCaretCol;
    end
    else
    begin
      { Members only - `read FXXX` declaring its field, an interface's
        accessors: the caret goes on the NAME of the topmost member written,
        the same spot the orphan rule above lands on. Until 0.52.1 this
        answered "no caret", which the client read as line 1 of the unit
        (Alex, 2026-09-23). }
      LTop := -1;
      for LIdx := 0 to High(LMemberEdits) do
        if ((LMemberEdits[LIdx].Kind = 'field') or
            (LMemberEdits[LIdx].Kind = 'member')) and
           ((LTop < 0) or
            (CompareClassEdits(LMemberEdits[LIdx], LMemberEdits[LTop]) < 0)) then
          LTop := LIdx;
      if LTop >= 0 then
      begin
        // Line 0 of the text is the insertion line itself (the tail of the
        // line it lands on, or a new `private` header); line 1 is the first
        // member either way.
        LName := MemberLineOf(LMemberEdits[LTop].Text);
        Result.CaretLine := LMemberEdits[LTop].Line + 1 +
          InsertedLinesAhead(Result.Edits, LMemberEdits[LTop].Line,
            LMemberEdits[LTop].Col, EditKindRank(LMemberEdits[LTop].Kind));
        Result.CaretCol := MemberNameCol(LName);
      end;
    end;
    // Ascending by position, which is the order an edit writer can apply.
    TArray.Sort<TLspClassEdit>(Result.Edits,
      TComparer<TLspClassEdit>.Construct(CompareClassEdits));
    // The text is assembled with sLineBreak; an LF document gets LF. Until
    // the 2026-12-11 audit every edit carried CRLF into whatever buffer it
    // was applied to.
    if LEol <> sLineBreak then
      for LIdx := 0 to High(Result.Edits) do
        Result.Edits[LIdx].Text := Result.Edits[LIdx].Text.Replace(
          sLineBreak, LEol, [rfReplaceAll]);
    Result.Provider := Format(
      'pastree/classComplete: %d to implement, %d member edit(s)',
      [LNew.Count, Length(LMemberEdits)]);
    if LScopeName <> '' then
      Result.Provider := Result.Provider + ' in ' + LScopeName;
  finally
    LAliases.Free;
    LDeclaredNames.Free;
    LBareImpls.Free;
    LNew.Free;
    LSiteByKey.Free;
    LSites.Free;
    LTypeByKey.Free;
    LOrphansByType.Free;
    LOrphans.Free;
    LDeclaredKeys.Free;
    LDecls.Free;
    LImpls.Free;
  end;
end;

function TrySemicolonRepair(const ATree: TPasTree; AVisIndex: Integer;
  const AText: string; out ARepaired: string;
  out ALine, ACol: Integer): Boolean;
var
  LVisIdx, LOffset: Integer;
  LVis: TPasVisibleToken;
begin
  Result := False;
  ARepaired := AText;
  ALine := 0;
  ACol := 0;
  // The `;` belongs after the token BEFORE the one that tripped the parser:
  // the diagnostic points at what it found instead.
  LVisIdx := AVisIndex - 1;
  if (LVisIdx < 0) or (LVisIdx > High(ATree.Source.Visible)) then
    Exit;
  LVis := ATree.Source.Visible[LVisIdx];
  if LVis.FileId <> 0 then
    Exit;   // an $I include - not the text we were handed
  LOffset := ATree.Source.Files[0].Tokens[LVis.TokenIndex].EndPos;
  if (LOffset < 0) or (LOffset > Length(AText)) then
    Exit;
  ATree.Source.Files[0].OffsetToLineCol(LOffset, ALine, ACol);
  ARepaired := Copy(AText, 1, LOffset) + ';' +
    Copy(AText, LOffset + 1, MaxInt);
  Result := True;
end;

function MapColToOriginal(ALine, ACol: Integer;
  const ARepairs: TArray<TLspClassEdit>): Integer;
var
  LIdx: Integer;
begin
  Result := ACol;
  for LIdx := 0 to High(ARepairs) do
    if (ARepairs[LIdx].Line = ALine) and (ARepairs[LIdx].Col < ACol) then
      Dec(Result);
end;

procedure MergeSemicolonRepairs(var AAnswer: TLspClassCompleteAnswer;
  const ARepairs: TArray<TLspClassEdit>);
var
  LIdx, LJdx, LShift: Integer;
begin
  if Length(ARepairs) = 0 then
    Exit;
  for LIdx := 0 to High(AAnswer.Edits) do
  begin
    LShift := 0;
    for LJdx := 0 to High(ARepairs) do
      if (ARepairs[LJdx].Line = AAnswer.Edits[LIdx].Line) and
         (ARepairs[LJdx].Col < AAnswer.Edits[LIdx].Col) then
        Inc(LShift);
    Dec(AAnswer.Edits[LIdx].Col, LShift);
  end;
  AAnswer.Edits := AAnswer.Edits + ARepairs;
  // CompareClassEdits fixes the order at an identical position - which the
  // three edits of one bare property all share.
  TArray.Sort<TLspClassEdit>(AAnswer.Edits,
    TComparer<TLspClassEdit>.Construct(CompareClassEdits));
end;

end.
