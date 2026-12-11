# Audit scenarios

Each directory here is one small project and one or more `*.audit.json`
files: requests to the server at marked positions of the project's sources,
and what the answer must and must not hold. `tests\LspAuditSmoke.dpr` runs
every scenario under `build.bat --test`: one server per scenario file,
started on the scenario's own project.

The point of the format is the ground truth. An expectation is written from
what the COMPILER does with the fixture - `dcc` accepts it, reports this hint
on this line, binds this call to that overload - never from what the server
answered when the case was written.

## A scenario file

```json
{
  "project": "App.dpr",
  "platform": "Win32",
  "rtl": true,
  "init": { "hints": true },
  "open": ["Unit1.pas"],
  "cases": [ ... ]
}
```

- `project` - a bare `.dpr` beside the file; its directory is a search path.
- `rtl` - `true` adds the installed RAD Studio's `source\rtl\common`,
  `rtl\sys`, `rtl\win` and `vcl` as search paths and the source tree as
  `libraryPaths`. Without it the fixture analyzes instantly and runs on a
  machine with no sources - but it sees the compiler's built-in names ONLY:
  there is no `System.pas`, so `TObject` has no members, `TInterfacedObject`
  and `IInterface` are undeclared (E2003 in the diagnostics), and `inherited
  Create` in a class with its own constructor resolves to that constructor.
  A fixture about classes, interfaces or exceptions wants `rtl`. The harness SKIPS an `rtl`
  scenario unless `$(BDS)` is RAD Studio 37.0 - or the version the scenario
  names in `"studio"` - since a member list or a size read from another
  version's RTL may honestly differ.
- `init` - merged into `initializationOptions`. The harness sends them
  through `TLspInitOptions`, so only the keys that record can say: `hints`,
  `warnings`, `defines`, `lightLibraries`, `undeclaredBehindMissingUnits`,
  `compilerVersion`, `config`. Another key fails the scenario.
- `open` - documents opened before the first case. A case opens its own file
  when it is not open yet.

## A marker

`{@name}` in a source: a brace comment, so the fixture still compiles. A case
names it with `"at": "name"` and means the position right AFTER the comment -
write it immediately before the token asked about (`{@call}Twice(2)`). With
`"before": true` it is the position where the comment starts
(`List.{@dot}`). A marker cannot sit inside a string literal or another brace
comment.

## A case

```json
{ "id": "hover.field", "method": "textDocument/hover", "file": "Unit1.pas",
  "at": "fld", "view": "hover",
  "has": ["FName: string"], "hasNot": ["Integer"] }
```

| Key | Meaning |
|---|---|
| `id` | Printed with the verdict. Unique within the file. |
| `method`, `file` | The request and the document it names (`textDocument.uri`). |
| `at`, `before` | The marker giving `position`. Left out: no `position`. |
| `type` | Text typed at that position for this case alone: the document is changed, the request sent, the text put back. A `\|` in it is the caret; without one the caret is at its end. |
| `params` | Merged into the params. A string value `${pos:name}` becomes the position after that marker; `${uri:File.pas}` a document URI. |
| `diagnostics` | Instead of `method`: the file whose published diagnostics are the answer, once the server has settled (after `type`, if given). |
| `view` | How the answer is put into text before matching - see below. Default `raw`. |
| `has`, `hasNot` | Substrings the text must / must not hold. |
| `order` | Substrings that must occur in this order. |
| `count` | The number of lines of the text (rows of a view). |
| `equalsFile` | A file beside the scenario the text must equal (line ends aside). |
| `xfail` | The case is a KNOWN LIE: the expectation is the truth, the server does not give it yet, and the string says what it gives instead. Counted, not failed - and FAILED once it starts passing, so the key gets removed. |

In `has`, `hasNot`, `order`: `${line:name}` is the 1-based line of a marker
of the case's file (`${line:Other.pas#name}` of another), `${line0:...}` the
0-based one, `${col:...}` / `${col0:...}` the column right after it.

## Views

| View | The text |
|---|---|
| `raw` | The result as compact JSON. Key order and escapes are the server's - prefer another view. A request the server refuses is `ERROR ` and its message in every view; match the word alone, the two runners word the rest differently. |
| `hover` | The markdown, then one `key=value` line per field of `pastreeHover`. |
| `completion` | One line per item, in the server's order: `#0 Label \| kind \| detail`. |
| `locations` | One line per location: `File.pas:line:col-endLine:endCol`, 1-based. |
| `symbols` | `documentSymbol`: `name \| kind \| detail \| line \| first-last`, children indented by two spaces. |
| `tokens` | Semantic tokens decoded: `line:col text type [modifiers]`. |
| `edits` | The document with the answer's text edits applied (an array of edits, or an object with `edits`), then `<<provider: ...>>` and `<<caret: line:col>>` when the answer has them. |
| (`diagnostics`) | `line:col-endLine:endCol S<severity> <message>` and ` tags=1` when tagged. 1-based. |

## Running one by hand

`LspAuditSmoke.exe <server> -v <part of a scenario path>` prints every view
of the scenarios whose path holds that text - which is how a case is
written: look at the view, then write what the COMPILER says it should be.

## What a scenario should start with

A request sent before the first analysis has finished is answered from a
partial model - a member list without the other units' names, say - and the
runner does not wait. A scenario whose first cases depend on other units
starts with a `diagnostics` case (no expectation needed): it returns once the
server has settled.
