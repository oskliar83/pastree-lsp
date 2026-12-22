unit PasLsp.Version;

{
  The PasTree-dependent half of versioning: the minimum PasTree this server can
  be built against, the check that enforces it, and the banner that names both
  numbers.

  SPLIT FROM PasLsp.ProductVersion FOR A HARD REASON, not tidiness. The product
  version has to be readable by the RAD Studio package, whose Win32 build -
  the one every IDE version gets - cannot link PasTree (Win64-only). So the
  version string
  itself lives in a unit with no dependencies, and everything that needs
  PasTree.Version stays here - compiled only into pastree-server.exe. See the
  header of PasLsp.ProductVersion.

  THE PASTREE CHECK IS THE ONLY BUILD-TIME ONE IN THE PRODUCT. PasTree is
  linked into this exe, so which PasTree is in use is decided when the exe is
  built, and a mismatch should fail loudly at startup rather than surface later
  as puzzling wrong answers. The other direction - is the deployed package the
  same build as the deployed exe - can only be checked at runtime, over the
  protocol, and lives in the package's LSP client.
}

interface

uses
  PasLsp.ProductVersion,
  PasTree.Version;

const
  /// <summary>
  /// The oldest PasTree this server's code actually works with. Raise it in the
  /// same commit that starts depending on something newer - that is the commit
  /// where a stale sibling checkout begins producing wrong answers instead of a
  /// compile error, which is the failure this constant exists to convert back
  /// into a loud one.
  ///
  /// It may legitimately name a PATCH version of PasTree: a resolver fix is a
  /// patch in PasTree's own terms and can still be a hard requirement here.
  /// </summary>
  /// Raised to 0.2.3 on 2026-08-20: that is where PasTree started decoding a
  /// preamble-less source as UTF-8 when its bytes are valid UTF-8, instead of
  /// always as ANSI. This server's columns are only correct against that rule -
  /// an older PasTree reads a different string out of the same file and every
  /// position after a non-ASCII character on the line is off, silently. Exactly
  /// the "wrong answers instead of a compile error" case above.
  ///
  /// Raised to 0.4.3 on 2026-08-21: PasLsp.Completion now runs PasTree's
  /// completion engine (PasTree.Sema.Complete, the bridged overlay pipeline),
  /// which stabilized at that version. An older sibling fails to compile
  /// anyway (the unit did not exist); the gate makes the requirement explicit.
  ///
  /// Raised to 0.5.0 on 2026-08-22: the seam adopted the CompleteAt overload
  /// that returns the caret info and ItemHeadWord - both new in 0.5.0.
  ///
  /// Raised to 0.6.0 later on 2026-08-22: signature help moved onto the
  /// engine's CallAt, and completion rows onto ItemParamsText/ItemHasParams
  /// (intrinsic signatures included) - all new in 0.6.0.
  ///
  /// Raised to 0.6.3 on 2026-08-23: Help Insight reads the doc-comment
  /// accessors added there - TPasCompletion.ItemDocComment for completion
  /// rows and TPasSemaProject.SymDocComment for hover. Without them the
  /// XMLDoc surfaces would compile against nothing.
  ///
  /// Raised to 0.9.0 on 2026-08-24: the analysis host now drives PasTree's
  /// incremental reanalysis - TPasAsyncSession.CreateForModule/ModuleAccepted
  /// for a one-unit edit and SetParseDonor for the rebuild that follows a
  /// refusal. Both are new in 0.9.0, and the guards that make the fast path
  /// sound (interface prefix, instance table) live in that version's
  /// AnalyzeModuleOnly - which is exactly why this is a version gate and not
  /// a compile-time one: an older sibling must fail loudly rather than have
  /// the server infer anything about what its guards checked.
  ///
  /// Raised to 0.11.0 on 2026-08-28: the incremental path grew the two things
  /// the server now depends on. 0.10.0 made an INTERFACE edit redo the units
  /// it can reach instead of refusing outright - which is what turns the fast
  /// path from a body-edit special case into the ordinary one - and 0.11.0
  /// turned the blast-radius ceiling into TPasSemaProject.ModuleRedoLimit,
  /// which the "moduleRedoLimit" initialization option writes. The property
  /// is the compile-time half; the behaviour is not, and that is the half
  /// this gate is for: against 0.9.0 every interface edit silently falls back
  /// to a closure rebuild and the only symptom is that editing feels slow.
  /// Raised to 0.12.0 on 2026-08-30: rename. TPasNavigator.PlanRename and
  /// IsValidRenameName are what textDocument/rename and pastree/renamePlan
  /// ARE - there is no fallback to degrade to, so an older sibling must
  /// fail at compile time rather than at the first F2.
  ///
  /// Raised again to 0.13.2 on 2026-08-31, for the UNIT half: PlanUnitRename
  /// and IsValidUnitRenameName. Same reasoning, and one extra: a unit rename
  /// carries a FILE obligation (ARequiredFileName), so a version without it
  /// would not merely lack a feature - the server would have to guess the
  /// file name, which is the one thing it must never do.
  /// Raised to 0.15.1 on 2026-09-02, and this one is not about a missing API
  /// at all - it is the second time the gate has been used the way the
  /// UTF-8 pin was. Before 0.15.1 PasTree's three FNV hashes inherited the
  /// compiling project's overflow check, so a server built from the IDE (whose
  /// stock Debug configuration sets $Q+) raised EIntOverflow inside
  /// TPasSemaProject.Create, and the half-built object's destructor faulted on
  /// top of it and hid the cause. The symptom is an EAccessViolation before
  /// the first analysis and every request failing afterwards - total, silent
  /// about its origin, and indistinguishable from a resolver defect. It cost
  /// two rounds of diagnosis, so an older sibling checkout has to fail here
  /// rather than at the user's first Ctrl+Click.
  ///
  /// 0.17.0 (2026-09-07): inline `var L := Expr` / `const C = Expr` /
  /// `for var I :=` typing, and with 0.17.1 a promoted `property Items;`
  /// taking its type from the ancestor. Not because this server's own code
  /// changed - it did not - but because LspClientSmoke 5l now ASKS for those
  /// types, and an older sibling answers nothing while every request still
  /// succeeds. That is the shape this floor exists for: a silent absence
  /// rather than a compile error.
  ///
  /// 0.20.1 (2026-09-08): MethodAt/FindOverrides and InterfaceMethodAt/
  /// FindImplementations, behind pastree/findOverrides and
  /// pastree/findImplementations. An older sibling fails to COMPILE here
  /// rather than silently, so the floor is documentation as much as a check -
  /// but a floor that names the real requirement is the one worth having.
  ///
  /// 0.21.0 (2026-09-09): pokRedeclared, the property half of an override
  /// chain - a bare `property Items;` republishing an inherited property is
  /// the same property, so Find Overrides answers its declarations. Half of
  /// this is loud: cKindWord in PasLsp.Server is typed over the enum, so the
  /// new value failed the element count and the build stopped. The other half
  /// is not, and is the reason the floor moves: against 0.20.3 MethodAt says
  /// False on a property, so the command is simply DISABLED on one, and Find
  /// References and Rename see each declaration in the chain as an unrelated
  /// property - a rename that touches one link and silently leaves the others.
  ///
  /// 0.23.0 (2026-09-10): the rest of the Find All family - TypeAt/
  /// FindDescendants, AssignableAt/FindAssignments, ClassAt/FindCreations/
  /// FindDestructions and InterfaceAt/FindInterfaceImplementors, behind
  /// pastree/findDescendants, findAssignments, findCreations,
  /// findDestructions, the interface-name half of findImplementations and
  /// the findAllAt gate. Loud again - a missing method does not compile -
  /// and the floor moves so the line beside the version says which sibling
  /// the six methods need.
  ///
  /// 0.25.0 (2026-09-10): FindImplementations/FindInterfaceImplementors stop
  /// at the classes that spell THIS interface's name - a class listing a
  /// descendant interface is no longer a row - and the AIncludeIndirect
  /// parameter 0.24.x put on them and on FindDescendants is gone. The
  /// second half is loud; the first is exactly the silent shape: against
  /// 0.24.x the two-argument call compiles (the parameter had a default) and
  /// answers rows SPEC.md now says are not rows, on a base interface by the
  /// hundred.
  ///
  /// 0.25.2 (2026-09-10): TypeAt/ClassAt/InterfaceAt and the heritage index
  /// follow a type ALIAS to the class it names. Entirely silent otherwise:
  /// against 0.25.1 everything compiles, and a caret on `TVTBaseAncestor`
  /// (VirtualTrees: `= TVTBaseAncestorVcl;`) greys every type-shaped Find
  /// All item while Find Descendants of the class misses every tree.
  ///
  /// 0.26.4 (2026-09-11): a BARE reference to a type name that a same-unit
  /// GENERIC shadows now records the imported arity-0 class as its identity
  /// (`TUINotification<T> = class(TUINotification)` with the plain class in
  /// another unit). Silent otherwise: against 0.26.3 the heritage ctrl+click
  /// lands on the generic's own line and Find References / Descendants on the
  /// plain class miss every bare use in that unit, with nothing in the log.
  ///
  /// 0.27.0 (2026-09-12): conditional symbols as the fourth identity -
  /// DefineAt / FindDefineReferences / GotoDefine / IsProjectDefined. Loud
  /// rather than silent (the methods do not exist before it), pinned so the
  /// floor says what the definition/references/hover handlers rely on.
  ///
  /// 0.27.2 (2026-09-13): GotoDefine on a project/platform define lands on the
  /// main module's header instead of answering False. Silent otherwise:
  /// against 0.27.0 Ctrl+Click on `DEBUG` does nothing and the log says
  /// "no preceding $DEFINE", which is true and not the point.
  ///
  /// 0.28.0 (2026-09-13): FindDefines / DefinesAt / TPasDefineSite /
  /// TPasSemaProject.BaseDefineNames. Loud rather than silent - pastree/
  /// findDefines and pastree/definesAt call methods that do not exist before
  /// it.
  ///
  /// 0.29.0 (2026-09-14): TPasCallInfo.CallNode / BoundMid / BoundSym /
  /// BoundExact - which overload the resolver bound a call to. Loud rather
  /// than silent - PasLsp.AnnotateArgs reads fields that do not exist
  /// before it.
  ///
  /// 0.31.0 (2026-09-16): TPasAsyncSession.PinUnitFile / SetProjectDir - the
  /// project's own unit list and directory outrank the search paths, so a
  /// patched copy of a library unit shadows the original for every importer.
  /// Loud rather than silent - the server calls methods that do not exist
  /// before it.
  ///
  /// 0.38.0 (2026-09-18): the .dcu reader (0.37.0) and the values it prints
  /// (0.38.0) - TPasSourceManager lists .dcu files on the search paths,
  /// falls back to one when a unit has no .pas, and LoadFileTolerant of a
  /// .dcu path is the generated interface text pastree/dcuSource serves.
  /// SILENT rather than loud without this floor: an older PasTree compiles
  /// the server fine and simply keeps answering F1027 for every compiled-only
  /// unit, and dcuSource would return the file's bytes decoded as text.
  /// 0.39.2 (2026-09-22): ProjectOutline rows carry a Detail off the retained
  /// type descriptors (the type after `: `, `= class` for a struct). Silent
  /// without it: the project and group tabs of Go To simply show no types.
  /// 0.41.0 (2026-09-22): outline rows carry DetailTypes, the type names
  /// inside Detail - the 13th element of pastree/outline's rows. Not silent
  /// (the field is a compile error without it), listed so the reason is
  /// on record beside the others.
  /// 0.42.0 (2026-09-23): a scope's Names/Symbols are records, never nil -
  /// an empty scope is Count = 0. Silent without it: the documentSymbol walk
  /// no longer tests for nil, and against an older library an empty scope's
  /// Count is the 2026-08-23 access violation again.
  /// 0.46.1 (2026-09-24): the decl<->impl toggle pairs the methods of a
  /// class that carries attributes (`[TableAttr('T')] TFoo = class`).
  /// Silent without it: Ctrl+Shift+Up/Down does nothing in such a class and
  /// the log says only `nothing to toggle to at that position`.
  /// 0.49.1 (2026-09-25): DemoteText (0.47.0) and scopes held as records in
  /// one array per model (0.49.0, reached through PSemaScope) are compile
  /// errors without it; what is silent is 0.49.1's trimming - against 0.49.0
  /// the token, node and line-start arrays keep their grown capacity, and the
  /// memory the server was measured to give back is simply not given back.
  /// 0.50.1 (2026-09-25): a generic method called with written type
  /// arguments is typed - `Node.GetData<T>` with no parentheses, and
  /// `GetData<T>()` beside a plain `GetData()`. Silent without it: an inline
  /// var from such a call has no type, and every member behind it answers
  /// `did not resolve to a source declaration` (the client group, VirtualTreeView's
  /// TVirtualNode.GetData<T>).
  /// 0.50.2 (2026-09-25): three fixes pastree-mcp found on the client group. Find
  /// Destructions no longer reads the token array of a text-demoted unit -
  /// an access violation here since 0.53.0 demotes library text after every
  /// build. `TFoo.Create(...)` inside TFoo's own unit binds TFoo's
  /// constructor instead of the parameterless one an ancestor declares, and
  /// an anonymous method argument picks the `reference to` overload over an
  /// `of object` one. Silent without it apart from the crash: Ctrl+Click on
  /// such a Create lands in TObject, and Find References on the constructor
  /// or on the TProc overload comes back empty.
  /// 0.52.2 (2026-09-26): a unit that exists only as an editor buffer - one
  /// created in the IDE and never saved - resolves through the program's
  /// `in 'path'`. Silent without it: the unit stays outside the closure, so
  /// there is no colouring and no navigation in it until it is saved, and the
  /// program shows F1027 for a unit the editor has open. (0.52.0 and 0.52.1
  /// do not have it: they were committed beside it, not on top of it.)
  /// 0.53.0 (2026-09-26): the module path TAKES IN a new import - the unit
  /// the IDE's File > New > Unit (or Save As) writes into the program's uses
  /// clause is loaded and analyzed beside the program instead of refusing
  /// with new-dependency. The server leans on it: the didOpen of a unit with
  /// no file no longer forces a rebuild, the program's incremental run brings
  /// the unit in. Silent without it: every new unit costs a full rebuild
  /// again (4-5 s on the client group), with every answer still right.
  /// 0.56.0 (2026-09-27): PlanRename takes a type's name in every
  /// implementation header it qualifies (`procedure TFoo.Bar;`), and
  /// FindReferences' AImplHeaders serves context.includeImplementationHeaders.
  /// The parameter is a compile error without it; what is silent is the
  /// rename - against an older library it renames the class and leaves every
  /// method implementation spelling the old name, E2003 on each.
  /// 0.63.1 (2026-09-28): a descendant host's `inherited Frame1` block is the
  /// frame's (the ancestor's `inline` made the component csInline), so the
  /// frame's components inside it are found and renamed. Silent without it:
  /// a rename of a frame's component leaves `inherited FrameButton` in every
  /// descendant host's form file, which then fails to load, and Find
  /// References lists none of them.
  /// 0.81.0 (2026-10-01): a parameter's var / const / out mode is a node flag
  /// (nfVar / nfConst / nfOut), which Annotate arguments reads instead of the
  /// tokens. Loud without it (the flags do not compile), raised to keep the
  /// floor honest about what this code is written against.
  /// 0.87.0 (2026-10-02): PlanUnitRename plans the file name inside a `uses`
  /// item's `in '...'` literal (directory kept), refuses a literal it cannot
  /// read as the unit's file, and gives every edit the preview of its line
  /// after all the edits on it. The server's own pass over the line text is
  /// gone. Silent without it: against 0.86.x a unit rename leaves
  /// `Foo2 in 'Foo.pas'` in the program - the IDE then refuses to re-register
  /// the unit ("the project already contains a module named Foo2").
  /// 0.91.1 (2026-10-03): a pinned unit file that does not exist is dropped
  /// and the unit looked up on the search path, as dcc does. Silent without
  /// it: a .dproj listing a file that is gone (the client group's server
  /// lists one and builds) is pinned from FProjectFiles, and the program and
  /// every importer of the unit showed F1027.
  /// 0.93.1 (2026-10-06): PasTree.Sema.Lint's loHideGlobalInit, which the
  /// Unused Units requests pass. An older library does not compile against
  /// them; the floor records that the rule they rely on (a class method
  /// called through its type counts as reaching outside) is 0.93.1's.
  /// 0.93.2 (2026-10-06): an untyped constant or a literal is typed for a
  /// member after it, so `C.Substring(` with `C = 'abc'` reaches the string
  /// helper. Against 0.93.1 Annotate arguments says "the callee did not
  /// resolve", signature help and `C.` completion stay empty - silently.
  /// 0.93.3 (2026-10-06): the unit of an ancestor of a class a form file
  /// streams is used - the IDE puts it back into `uses` on the next save.
  /// Against 0.93.2 Unused Units offers System.ImageList, System.Actions,
  /// Vcl.ToolWin and the like, a save undoes the Remove and Revert refuses.
  /// 0.93.4: the same for a component of a form the form INHERITS - one
  /// its own form file does not name (Orpheus state components on a
  /// third-level base form of the client group's dialogs).
  /// 0.93.12 (2026-10-07): a for-in element over an array constructor
  /// (`['.pas', '.inc']`) or a `+` of collections (`[LDir] + APaths`) has
  /// a type. Against 0.93.11 the hover shows `var LPath` with none.
  /// 0.93.14 (2026-10-07): the names of a $IF expression are recorded
  /// (TPasIfNameRef) and TPasNavigator.IfNameAt resolves them - the hover
  /// and Ctrl+Click on `CompilerVersion`. An older library does not compile.
  /// 0.93.38 (2026-10-09): operator chains and `else if` chains of any
  /// length (generated string tables, dispatchers), and
  /// PasRecoverStackOverflow, which the server calls (an older library does
  /// not compile). Against 0.93.37 a unit with ~1,900 terms in one
  /// expression overflowed the stack and was
  /// dropped - its importers showed F1027 - and a second overflow on a pool
  /// thread ended the server with nothing in the log.
  /// 0.94.0 (2026-10-09): TypeSizeOf / TypeInstanceSize with AMinimum, the
  /// hover's size line (an older library does not compile), and the layout
  /// walk fixes behind it - an older one with the calls would answer no
  /// InstanceSize for any form, silently.
  /// 0.94.1 (2026-10-09): a `$ELSEIF` after a taken branch and a `$IF` in a
  /// skipped region record their names, and a callee (`SizeOf`, `Defined`)
  /// is a name. Against 0.94.0 the hover is silently absent on them.
  /// 0.95.0 (2026-10-09): TPasPreprocessed.DeadDirectives, the directives
  /// inside a dead branch that Skipped leaves out - the inactive-code grey
  /// has a hole at each without it (an older library does not compile).
  /// 0.97.0 (2026-10-12): TPasAsyncSession.ModuleNeedsFullRebuild (0.96.0, an
  /// older library does not compile), and a program's rename with no file
  /// (0.96.6) - against an older one a program rename asks for a file rename
  /// to `<new>.pas` that the editor then performs.
  /// 0.98.0 (2026-10-12): PlanRename / PlanUnitRename with AInactive - the old
  /// name in dead conditional code listed, not refused (an older library does
  /// not compile).
  /// 0.107.0 (2026-10-15): the .dproj's switch start state and -CC
  /// (TPasDProj.Switches / ConsoleTarget, SetSwitchStart / SetConsoleTarget,
  /// PasStartOptState - 0.106.0, an older library does not compile), and the
  /// completion list's eight fixes plus XTypeText's `TList<Integer>.arrayofT`
  /// for a type nested in a generic - an older library would silently list
  /// protected members outside their class and render the nested type as
  /// `arrayofT<Integer>`. 0.107.1: through a same-unit generic ancestor
  /// (`Self.First.` in TObjectList<T: class>) the constraint's members - an
  /// older library lists nothing there.
  /// 0.110.0 (2026-10-15): reference searches limited to one model (AOnlyMid,
  /// 0.109.0 - the highlight passes its document's), and EnsureHydrated's
  /// failure memo, which the completion detail relies on instead of its own
  /// per-row rehydration - an older library would re-preprocess a stale
  /// library unit on every row and every highlight, silently, in seconds.
  /// 0.112.0 (2026-10-16): TPasNavigator.OptionsAt / TPasOptionSite, the
  /// compiler options in effect at a position, behind pastree/optionsAt (an
  /// older library does not compile).
  /// 0.117.1 (2026-10-17): light mode - SetLightPaths, LightCount, IsLight,
  /// PromoteUnit / PromotedFiles, CreateForPromotion, LintPromotions (an
  /// older library does not compile), and the fixes that make it safe: the
  /// implementation `uses` of a light unit kept (0.116.0 - without it the
  /// patched library copies a project keeps in its tree drop out of the
  /// index), the preprocessor stopping at `implementation` (0.117.0), a
  /// promotion no longer read as an interface change (0.114.0 - against an
  /// older one every promotion redoes hundreds of consumers, silently).
  /// 0.121.0 (2026-10-18): the workspace - TPasWorkspace (0.120.0, PasTree's
  /// light mode stage 12a), which owns the analysis and makes the library
  /// bodies a query needs full inside the query (Demand, EnsureFull, the
  /// rebuild, the escalation), TPasSymbolKey, TPasQueryOptions /
  /// TPasQueryStatus - and its PlanRename overload with AInactive (0.121.0).
  /// An older library does not compile; 0.118.0-0.119.0's demands under it
  /// are what make each light answer the full analysis's (0.119.0: every
  /// query family has its demand).
  /// 0.122.0 (2026-10-19): TPasWorkspace.FindUnitReferences / PlanUnitRename
  /// (a unit's references were "none needed" and missed the `uses` entries of
  /// units only library bodies use and the qualifiers in library bodies), a
  /// property's overrides demand that no longer loses its class, and the
  /// hierarchy demands asking type heritages rather than every word. An older
  /// library does not compile.
  /// 0.122.1 (2026-10-19): completion lists a used unit under its full dotted
  /// name (`System.SysUtils` for `uses SysUtils`) and continues a unit
  /// qualifier into the used units under it (`System.` offers SysUtils). An
  /// older library compiles and silently lists the short names only.
  /// 0.126.0 (2026-10-22): completion lists types alone after a
  /// declaration's colon and the types a heritage list can name in it - an
  /// older library compiles and silently lists constants and records there.
  /// (TPasCompletion.CaretSource, from the same release, is a compile error.)
  /// 0.145.0 (2026-10-30): a call argument `F(A < B, C > (D))` is ONE
  /// nkAmbiguous node for the arguments the model reads it as (spec 16.3.1;
  /// AmbigArgCount / AmbigArg, which annotateArgs expands) - an older
  /// library does not compile.
  /// 0.147.0 (2026-11-05): TPasComplMatch gains cmLeads, so the sortText
  /// digit and data.match run 0..3 - an older library would compile and
  /// send fit 3 as "leads"; also the expected type after a dot, in an
  /// inline declaration, and XConvX.
  /// 0.151.1 (2026-11-06): an outline detail keeps no space just inside a
  /// bracket, so a header wrapped after its `(` reads `(const A: T)` - an
  /// older library compiles and silently sends `( const A: T)`, which RAD
  /// Studio's Structure pane draws unformatted.
  /// 0.157.0 (2026-11-07): TSemaDiag.Note, the conversion detail sent as a
  /// diagnostic message's second line - an older library does not compile.
  /// 0.159.0 (2026-11-07): signature help's active overload and the type
  /// after `F(...).` are the one dcc binds, ranked by the conversion (6.3.1:
  /// `F(5)` takes F(Byte) over F(Integer) declared first, a `var` parameter
  /// refuses a literal) - an older library compiles and silently offers the
  /// first declared overload of a tie.
  /// 0.160.2 (2026-11-08): a record, an array or a typed pointer that
  /// reaches no value of the expected type through its members is fit 3,
  /// not "leads" (`StringToGUID` where an enumeration is expected) - an
  /// older library compiles and silently ranks it above fitting names; an
  /// untyped Pointer where a class is expected leads rather than fits.
  /// 0.161.0 (2026-11-08): a condition (`if |`, `while |`, `until |`,
  /// `if not |`) expects a Boolean - no procedure listed, `Assigned` typed
  /// Boolean - and an older library compiles and silently lists procedures
  /// first there.
  /// 0.162.0 (2026-11-08): a call argument (`Foo(A, |)`) expects its
  /// parameter's type over the best-fitting overload, a `var` / `out` one a
  /// variable of exactly that type (no constant, function or procedure) - an
  /// older library compiles and silently lists procedures and constants
  /// there, unranked.
  /// 0.163.0 (2026-11-08): `Exit(|` expects the routine's result type, a
  /// `case` selector any ordinal, a `case` label a constant of the
  /// selector's type (no variable, function or procedure) - an older
  /// library compiles and silently lists procedures there unranked, and
  /// variables and functions in a label.
  /// 0.164.0 (2026-11-08): a `for` bound (`for I := | to |`, `downto`)
  /// expects the counter's type, and a for-in collection (`for X in |`)
  /// what can be enumerated, its element of X's type first - an older
  /// library compiles and silently lists procedures there unranked.
  /// 0.165.0 (2026-11-08): an index (`A[|]`, `Dict[|]`, `M[I, |]`) expects
  /// its index type, a set constructor's element (`S := [|]`, `K in [|`,
  /// `Include(S, |)`) the set's base, an open array argument (`Foo([|])`)
  /// its element - an older library compiles and silently lists procedures
  /// there unranked.
  /// 0.166.0 (2026-11-08): a value typecast's operand (`Int64(|`,
  /// `TKind(|`, `TFoo(|`, `PChar(|`) is ranked by the cast's family - any
  /// ordinal for an ordinal type, any reference for a class, interface or
  /// pointer type - and lists no procedure; an older library compiles and
  /// silently lists procedures there, unranked.
  /// 0.167.0 (2026-11-08): an operand of `and` / `or` / `xor` (`if A and |`)
  /// expects the left one's Boolean or integer type, a `not` anywhere
  /// (`X := not |`) a Boolean or the integer expected around it, a
  /// grouping paren (`if (|`, `if (A) and (|`) what its position expects -
  /// an older library compiles and silently lists procedures there,
  /// unranked.
  /// 0.168.0 (2026-11-08): a `with` item (`with |`) expects a value with
  /// members, a raised object (`raise |`) an Exception's descendant, both
  /// listing no procedure; a procedural target (`OnClick := |`) ranks the
  /// routines of its signature first and the procedures of another wrong;
  /// a default or a typed constant (`const C: T = |`) lists no variable
  /// and no function - an older library compiles and silently lists them,
  /// unranked.
  /// 0.169.0 (2026-11-08): the type positions are ranked - `is` / `as`
  /// (a descendant of the left side first, an unrelated class wrong), an
  /// exception handler and an attribute (Exception's / TCustomAttribute's
  /// descendants), a generic argument (what its constraint admits) and a
  /// constraint (`class`, `record`, `constructor` first); each lists types
  /// alone - an older library compiles and silently lists every value there,
  /// unranked.
  /// 0.170.0 (2026-11-08): the declaration contexts - `implements |` lists
  /// interfaces (the class's heritage list first), `class helper for |`
  /// classes, `record helper for |` value types, `T = |` types and type
  /// words before a subrange's bounds, a static array's bounds and a
  /// subrange's high bound a constant expression - an older library
  /// compiles and silently lists variables and routines there, unranked.
  /// 0.171.0 (2026-11-08): a property accessor (`read |`, `write |`,
  /// `stored |`) ranks the members by the accessor's signature - the field
  /// of the property's type, the getter, the setter first, other types last
  /// - and `inherited |` ranks the enclosing method's own name first and
  /// lists nothing outside a method - an older library compiles and
  /// silently lists them unranked.
  /// 0.171.1 (2026-11-08): after `is` / `as` a constant is listed only when
  /// it holds a class reference, and a class-reference value (`ClassType`)
  /// ranks below the types - an older library compiles and silently lists a
  /// unit's string constant there, Self's `ClassType` first.
  /// 0.172.0 (2026-11-08): an operand of an arithmetic operator is ranked
  /// by its left operand's family (`X := A + |`, `A div |`, `S + [|`, a
  /// sign), a left operand longer than a designator is typed by its
  /// expression (`X * Y and |`, `I + 1 = |`), and no procedure is listed
  /// there - an older library compiles and silently lists them unranked.
  /// 0.173.0 (2026-11-08): a cast to a float or a record ranks its operand
  /// by dcc's size rule, `raise X at |` ranks a pointer, a record type's
  /// name after `with` is told by its class members, `inherited |` in a
  /// class method marks an instance method wrong, a typeless property
  /// redeclaration ranks by the inherited type, and an argument naming
  /// another unit's enumeration value picks the overload - an older
  /// library compiles and silently ranks none of them.
  /// 0.173.1 (2026-11-08): `Self` is typed - a value of the method's type,
  /// a class reference in a class method - and IsSelfItem / SelfTypeText
  /// give its row's detail; an older library ranks Self fit 3, last.
  /// 0.173.2 (2026-11-08): CaretSource fills a caret's virtual space with
  /// the blanks the editor does not keep - an older library reads
  /// `inherited` + a virtual blank as the prefix `inherited` and silently
  /// lists the whole statement list.
  /// 0.174.0 (2026-11-08): TPasComplItem.Conv grades a value that converts
  /// (XConvDistX: a Double before a Single before an Integer for a
  /// TDateTime, the nearer descendant class first), the sortText digit
  /// after the match - an older library does not compile.
  /// 0.174.1 (2026-11-09): a call argument of a routine the edited unit
  /// declares is ranked by its parameter's type - an older library takes
  /// that type for a type name and silently ranks nothing.
  /// 0.174.2 (2026-11-09): a type constructor's tail (`array of |`, `^|`)
  /// lists types alone, `class of` / `set of` are ranked - an older
  /// library lists constants there.
  /// 0.174.3 (2026-11-09): no helper, no alias of another category after
  /// `is` / `as` and in the other one-category positions.
  /// 0.174.4 (2026-11-09): `Inc(|`, `Dec(|`, `SetLength(|` and `Assigned(|`
  /// rank by the intrinsic's shape - an older library ranks nothing there.
  /// 0.174.5 (2026-11-09): keywords by position - no `interface` after
  /// `array of`, no operator at an operand's start; an older library
  /// lists them.
  /// 0.174.6 (2026-11-09): a constant expression, a `var` argument and
  /// `Exit(` in a procedure list only what can stand there - an older
  /// library lists variables in `const C = A + |` and procedures after
  /// `Exit(`.
  /// 0.174.8 (2026-11-09): type positions - no helper where a type is
  /// declared, a heritage list ranked and judged through aliases, built-in
  /// types first, `^|;` completed; an older library lists the helpers.
  /// 0.174.9 (2026-11-09): `as` ranks by its target, TObject / IInterface
  /// rank every descendant alike, tied overloads rank by each parameter -
  /// an older library ranks `Acc := O as |` by O alone.
  /// 0.174.10 (2026-11-09): a fresh `(` in a Boolean position ranks nothing
  /// - an older library puts the Boolean values first after `if (|`.
  /// 0.178.0 (2026-11-10): the formatter - PasFormatEdits with identifier
  /// case, PasFormatRangeEdits, PasFormatText (PasTree.Format); an older
  /// library does not have the unit.
  /// 0.179.3 (2026-11-11): TPasAsyncSession.SetDcuTextFilter and F5's
  /// wrapping and alignment options - an older library has no way to put a
  /// .dcu's text through the formatter before a full analysis.
  /// 0.195.0 (2026-11-15): FindUnusedSymbols (0.191.0) with the false rows a
  /// recompile of a large project found closed - republished properties,
  /// implements, EXTERNALSYM names, enum values, helpers, form-bound
  /// methods counted, library-replacing units skipped (usReplacesLibrary,
  /// which cSkipWord names) - an older library lists them as unused.
  /// 0.198.0 (2026-11-16): FindUnusedSymbols on a whole project in seconds
  /// (286 s -> 5 s on a 3,054-unit project) and no library bodies promoted
  /// for it unless a library unit uses an own one - an older library makes
  /// the Unused... project search take minutes.
  /// 0.199.0 (2026-11-16): the unused searches on the analysis's thread pool
  /// (analysisThreads) and the uses lint's demand escalating whatever ran
  /// first - an older library runs the Unused... project search on one core
  /// and, when the uses lint is the first to need library bodies, promotes
  /// hundreds of them one round at a time.
  /// 0.199.1 (2026-11-16): TPasUnusedSymbol.How / By / Writes (rows made
  /// by rows, fields only assigned, a bare inherited placed) - an older
  /// library has no such fields.
  /// 0.199.2 (2026-11-16): no "first section, may be published" doubt on a
  /// plain class in a form's unit - an older library hides such rows by
  /// default, and the types only their fields hold.
  /// 0.200.0 (2026-11-16): FindUnusedSymbols leaves no confident row for a
  /// class constructor declared in its class, a class-typed implements
  /// delegate, a name a $IF reads or a {$M+} class's first section.
  /// 0.201.0 (2026-11-16): FindUnusedSymbols leaves out the members of a
  /// type that is a row itself, and counts them (AInRowTypes) - reported
  /// as a skipped entry.
  /// 0.202.0 (2026-11-16): FindUnusedUses' loTogether (the rows Remove All
  /// takes out weighed together) and PasTree.UsesEdit, the uses-clause
  /// rewriter that was PasLsp.UnusedUnits.
  /// 0.203.0 (2026-11-16): a package's `procedure Register;` not weighed
  /// (usPackageRegister, which cSkipWord names) - an older library lists it
  /// and every row only it reaches as unused - and a doubt carried down the
  /// whole chain of rows made by rows.
  /// 0.204.0 (2026-11-16): an interface's methods and properties weighed -
  /// rows of their own, and the class methods only own interfaces name rows
  /// made by them; usSignature appended to TPasUnusedSkip (cSkipWord), and
  /// usInterface / usImplements narrowed to dispinterfaces and library
  /// interfaces.
  /// 0.205.0 (2026-11-16): a library's exported declarations
  /// (TPasUnusedLibrary, TPasUnusedSymbol.Api) - unusedSymbols' `exported`
  /// and `api`; an older library has neither (a compile error).
  /// 0.206.0 (2026-11-16): FindUnusedUses' loAfterRows and
  /// TPasUnusedUse.By - unusedUses' `afterRows` and `by`; an older library
  /// has neither (a compile error).
  /// 0.207.0 (2026-11-17): a library's exported declaration is used, not a
  /// row (usExported, which cSkipWord names; a package's units exported by
  /// default, TPasUnusedLibrary.PackagesInternal for `exported: false`) -
  /// an older library lists them as rows with a doubt, and has no
  /// PackagesInternal (a compile error).
  /// 0.208.0 (2026-11-17): PasTree.Sema.ImportGraph and
  /// TPasWorkspace.ImportGraph - pastree/importGraph; an older library has
  /// neither (a compile error).
  /// 0.209.0 (2026-11-17): PasTree.SymbolEdit (pastree/symbolsRemoval) and
  /// TPasUnusedSymbol.WriteSites (unusedSymbols' `writeSites`); an older
  /// library has neither (a compile error).
  /// 0.210.0 (2026-11-17): TPasUnusedUseKept and the FindUnusedUses overload
  /// taking it - unusedUses' `removed` (the group's together check); an
  /// older library has neither (a compile error).
  /// 0.211.0 (2026-11-18): a published member of a class that does not
  /// stream (ancestry known, no TPersistent) is weighed - a row with the
  /// doubt `published`; an older library never shows one.
  /// 0.212.0 (2026-11-18): SetPackages - a unit that exists only inside a
  /// required package's .dcp (designide.dcp's DockForm) resolves; an older
  /// library has no SetPackages (a compile error).
  /// 0.212.2 (2026-11-18): an interface variable or typed constant of a
  /// unit inside a .dcp is read with its type; an older library prints
  /// __PasTreeUnresolved for each (an E2003 in its generated tab).
  /// 0.226.4 (2026-11-29): hints and warnings - ReportOptions,
  /// TPasDProj.WarnSwitches, TSemaDiag.Severity and CodePage are a compile
  /// error before 0.221.0, but every library from there to the one that
  /// ends that work compiles and silently reports only the messages it had
  /// so far (no unused variable, no flow analysis, no E1030), and
  /// WarnSwitches carries --inline:off since the inline hints.
  /// 0.226.7 (2026-11-29): a module run over text-demoted units - an older
  /// library faults in the hintuse pass on the first edit of a unit whose
  /// checks read another unit's text (a PPINT row instead of the unit's
  /// messages), or silently drops W1010, W1020, W1055, H2443 and others.
  /// 0.231.0 (2026-11-30): a bare overloaded member name as a statement's
  /// value (`if Dlg.Execute then`) binds the overload callable without
  /// arguments - an older library binds the nearest declaration, and the
  /// hover, Ctrl+Click and Find References silently name the overload the
  /// line does not call; TPasNavigator.OverloadCount (a compile error).
  /// 0.255.16 (2026-12-11): a `uses` name with no unit behind it is F2613
  /// (F1027 stays for an unreadable .dcu and a failed analysis) - an older
  /// library reports F1027 there, against the documentation and the
  /// harness; and the parser's depth limit - an older library overflows
  /// the stack on an expression of some ten thousand terms and takes the
  /// server down with it.
  /// 0.257.5 (2026-12-21): the hover's "+N overloads" is counted from the
  /// unit the cursor stands in (TPasNavigator.OverloadCount's AFromMid), and
  /// a private overload of another unit is not in it, nor in signature help
  /// - an older library counts and lists it, silently. Before it,
  /// 0.257.0 (2026-12-21): the completion list's declaration rows - the
  /// methods a class can still override and the ones it owes its interfaces
  /// (TPasComplItem.Decl / InsertText; an older library is a compile error
  /// there). Before it,
  /// 0.256.47 (2026-12-20): the diagnostics the server publishes are the
  /// library's, and the libraries before it say other rows for the same
  /// source, silently - false ones on valid code among them (E2010 for a
  /// bare `Self` in a class that declares a member named Self, E2029 for
  /// `(var X := 1)` as an operand) - and 0.256.44 to 0.256.46 read one past
  /// the symbols in a method that assigns Self. Before it,
  /// 0.256.29 (2026-12-17): XTypeText gives a type's declared name - the
  /// libraries 0.256.26 to 0.256.28 spell WideChar the way dcc prints it in a
  /// message, `Char`, so the hover of `var N := UpCase(Ch)` loses its inferred
  /// type, silently, failing the audit scenario that holds it. Before it,
  /// 0.256.23 (2026-12-16): a typed constant whose type is written in place
  /// (`const C: array[0..2] of Byte = (1, 2, 3)`) keeps that type - an older
  /// library drops it and the hover shows the constant untyped, silently,
  /// failing the audit scenario that holds it. Before it,
  /// 0.256.17 (2026-12-14): after `raise` a class of the edited unit is graded
  /// by its hops to Exception, and one that is no Exception only leads - an
  /// older library lists them all level with Exception, silently. Before it,
  /// 0.256.16 (2026-12-12): TPasNavigator.GotoBody, which textDocument/definition
  /// calls (an older library is a compile error there). Before it,
  /// 0.256.15 (2026-12-12): the audit's library fixes - `$IF` folded as dcc
  /// folds it, completion lists, navigation bindings, inferred types, the errors
  /// dcc gives for wrong code - which
  /// an older library answers differently without a compile error, failing
  /// the audit scenarios that hold them; and TPasCallInfo.ActiveTarget, the
  /// overload signature help shows (a compile error).
  cMinPasTreeVersion = '0.257.5';

/// <summary>
/// One line naming the product version, the PasTree it was built against, and
/// when this exe was built - the log's first line, and what --version prints.
/// Both numbers, always: "the server is 0.5.0" does not tell you whether the
/// resolver fix you are looking for is in it, and that fix lives in PasTree.
/// </summary>
function PasLspVersionBanner: string;

/// <summary>
/// One line naming the CPU model, logical core count and total physical RAM -
/// the log's second line, next to the version banner. A report from someone
/// else's machine needs this before "is it slow because of the hardware or
/// because of a regression" is answerable at all.
/// </summary>
function PasLspHardwareBanner: string;

implementation

uses
  System.SysUtils,
  System.Win.Registry,
  Winapi.Windows;

{ Compile-time gate on the sibling PasTree checkout, in spirit. A string
  comparison cannot run in a $IF, so this is checked at unit initialization
  instead - the earliest moment it can be, and still before any request is
  served. }
procedure CheckPasTreeVersion;
begin
  if CompareVersions(PasTreeVersion, cMinPasTreeVersion) < 0 then
    raise Exception.CreateFmt(
      'built against PasTree %s, but this server needs %s or newer - update '
      + 'the ..\object-pascal-tree checkout and rebuild',
      [PasTreeVersion, cMinPasTreeVersion]);
end;

function PasLspVersionBanner: string;
var
  LBuilt: string;
begin
  // ParamStr(0) is this exe - see BinaryBuiltOn for why the stamp comes from
  // the file rather than from a compile-time constant.
  LBuilt := BinaryBuiltOn(ParamStr(0));
  if LBuilt <> '' then
    LBuilt := ', built ' + LBuilt;
  Result := Format('pastree-lsp-server %s (PasTree %s%s)',
    [PasTreeLspVersion, PasTreeVersion, LBuilt]);
end;

// GlobalMemoryStatusEx reports what Windows can actually hand out, which is
// short of the DIMM total by whatever the BIOS/UEFI, integrated graphics and
// the like carve out first - a 32 GB kit reports as 31.9. That is correct,
// not a rounding bug, but it reads as one, so this snaps to the nearest
// stick of RAM a human would say they bought rather than printing the raw
// figure.
function NearestInstalledRamGb(ARawGb: Double): Integer;
const
  // Every capacity a DIMM actually ships in, so a real total lands within
  // rounding distance of exactly one of these - no arbitrary tolerance band
  // that could snap a genuinely odd total to the wrong neighbour.
  cRamSteps: array [0 .. 13] of Integer = (1, 2, 3, 4, 6, 8, 12, 16, 24, 32,
    48, 64, 96, 128);
var
  I, LBest: Integer;
begin
  LBest := cRamSteps[0];
  for I := 0 to High(cRamSteps) do
    if Abs(cRamSteps[I] - ARawGb) < Abs(LBest - ARawGb) then
      LBest := cRamSteps[I];
  Result := LBest;
end;

function PasLspHardwareBanner: string;
var
  LSysInfo: TSystemInfo;
  LMemStatus: TMemoryStatusEx;
  LReg: TRegistry;
  LCpuName: string;
  LRamGb: Integer;
  LMhz: Integer;
  LSpeed: string;
begin
  GetSystemInfo(LSysInfo);

  FillChar(LMemStatus, SizeOf(LMemStatus), 0);
  LMemStatus.dwLength := SizeOf(LMemStatus);
  LRamGb := 0;
  if GlobalMemoryStatusEx(LMemStatus) then
    LRamGb := NearestInstalledRamGb(LMemStatus.ullTotalPhys /
      (1024 * 1024 * 1024));

  // The core count comes from GetSystemInfo, not the registry - the registry
  // key below is one entry per logical processor and only ever describes the
  // model name and rated speed, never the count.
  LCpuName := '';
  LMhz := 0;
  LReg := TRegistry.Create(KEY_READ);
  try
    LReg.RootKey := HKEY_LOCAL_MACHINE;
    if LReg.OpenKeyReadOnly('HARDWARE\DESCRIPTION\System\CentralProcessor\0')
    then
    begin
      LCpuName := Trim(LReg.ReadString('ProcessorNameString'));
      // "~MHz" is the nominal (rated/base) clock Windows recorded at boot,
      // not the current, boost- and throttle-dependent speed - the number
      // that names the chip, which is what belongs next to its model.
      if LReg.ValueExists('~MHz') then
        LMhz := LReg.ReadInteger('~MHz');
    end;
  finally
    LReg.Free;
  end;
  if LCpuName = '' then
    LCpuName := 'unknown CPU';

  LSpeed := '';
  if LMhz > 0 then
    LSpeed := Format(' @ %.1f GHz', [LMhz / 1000]);

  Result := Format('hardware: %s%s, %d cores, %d GB RAM',
    [LCpuName, LSpeed, LSysInfo.dwNumberOfProcessors, LRamGb]);
end;

initialization
  CheckPasTreeVersion;

end.
