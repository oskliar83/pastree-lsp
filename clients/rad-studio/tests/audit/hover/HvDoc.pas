unit HvDoc;

// Doc comments, the params list, what token a position names, type spans.

interface

type
  TPair<K, V> = record
    Key: K;
    Value: V;
  end;

  TBag<T> = class
    FItems: array of T;
    procedure Add(const AItem: T);
    function First: T;
  end;

  TMap<K, V> = class
    function Find(const AKey: K): V;
  end;

  TCallback = procedure(ASender: TObject; ACode: Integer) of object;
  TCompare<T> = reference to function(const A, B: T): Integer;

  /// <summary>A documented enumeration.</summary>
  TMode = (
    /// <summary>The first mode.</summary>
    mdFirst,
    /// <summary>The second mode.</summary>
    mdSecond);

  /// <summary>Base of the documented classes.</summary>
  /// <remarks>Remarks of the base class.</remarks>
  TDocBase = class
  private
    /// <summary>The backing field.</summary>
    FValue: Integer;
  public
    /// <summary>Does the work of the base.</summary>
    /// <param name="ACount">How many times.</param>
    /// <returns>True when done.</returns>
    function Work(ACount: Integer): Boolean; virtual;
    /// <summary>The value property.</summary>
    property Value: Integer read FValue write FValue;
  end;

  TDocChild = class(TDocBase)
  public
    function Work(ACount: Integer): Boolean; override;
  end;

  IDocumented = interface
    /// <summary>Summary on the interface method.</summary>
    procedure Act;
  end;

  TActor = class(TInterfacedObject, IDocumented)
  public
    procedure Act;
  end;

const
  /// <summary>A documented constant.</summary>
  DocConst = 5;

var
  /// <summary>A documented variable.</summary>
  DocVar: Integer;

/// <summary>Adds two numbers.</summary>
/// <param name="A">The first number.</param>
/// <param name="B">The second number.</param>
/// <returns>The sum of <paramref name="A"/> and <paramref name="B"/>.</returns>
/// <remarks>See <see cref="Subtract"/> and <c>DocConst</c>.</remarks>
/// <exception cref="EOverflow">When the sum overflows.</exception>
function AddNumbers(A, B: Integer): Integer;

/// <summary>
///   A summary that spans
///   several lines.
/// </summary>
function Subtract(A, B: Integer): Integer;

/// Plain prose without any tag.
/// Second line of the prose.
procedure PlainProse;

/// <summary>Unclosed summary & a stray < sign
procedure Malformed;

// An ordinary line comment above.
procedure LineComment;

{ A brace comment above. }
procedure BraceComment;

(* A paren-star comment above. *)
procedure ParenComment;

procedure NoComment;

/// <summary>Documented where it is declared.</summary>
procedure DocOnInterface;

procedure DocOnImplementation;

/// <summary>The Integer overload.</summary>
procedure Over(A: Integer); overload;
/// <summary>The string overload.</summary>
procedure Over(const A: string); overload;
/// <summary>The two-argument overload.</summary>
/// <param name="B">Only the two-argument overload has B.</param>
procedure Over(A: Integer; B: Double); overload;

/// <summary>Every parameter shape.</summary>
/// <param name="AConst">A const string.</param>
/// <param name="AVar">A var integer.</param>
/// <param name="AOut">An out double.</param>
/// <param name="AOpen">An open array.</param>
/// <param name="AUntyped">An untyped var.</param>
/// <param name="AFirst">First of a group.</param>
/// <param name="ASecond">Second of a group.</param>
/// <param name="ADefault">Has a default.</param>
/// <param name="ANoSuch">Names no parameter.</param>
procedure Shapes(const AConst: string; var AVar: Integer; out AOut: Double;
  const AOpen: array of Integer; var AUntyped; AFirst, ASecond: Byte;
  const AVarRec: array of const; ACallback: TCallback;
  ADefault: Integer = 10; const AText: string = 'dflt'; AMode: TMode = mdSecond);

function Generic1(const AMap: TMap<string, TBag<Integer>>): TPair<string, Integer>;
function ArrParam(const A: array of TPair<Byte, Word>; B: TArray<TArray<Integer>>): TArray<string>;
function ProcParam(ACompare: TCompare<Integer>; AProc: TCallback): Pointer;
function Res1(A: TArray<Integer>): TArray<string>;
function Res2(A: TArray<TArray<Integer>>): Integer;
function Res3(A: Integer): TArray<TArray<Integer>>;
function Res4(const A: array of Byte; B: Integer): TPair<Integer, string>;

procedure Positions;
procedure Tokens;

implementation

function TDocBase.Work(ACount: Integer): Boolean;
begin
  Result := ACount > 0;
end;

function TDocChild.Work(ACount: Integer): Boolean;
begin
  Result := inherited Work(ACount);
end;

procedure TActor.Act;
begin
end;

procedure TBag<T>.Add(const AItem: T);
begin
  FItems := FItems + [AItem];
end;

function TBag<T>.First: T;
var
  {@tp_local}LFirst: {@tp_use}T;
begin
  LFirst := FItems[0];
  Result := LFirst;
end;

function TMap<K, V>.Find(const AKey: K): V;
begin
  Result := Default(V);
end;

function AddNumbers(A, B: Integer): Integer;
begin
  Result := A + B;
end;

function Subtract(A, B: Integer): Integer;
begin
  Result := A - B;
end;

procedure PlainProse;
begin
end;

procedure Malformed;
begin
end;

procedure LineComment;
begin
end;

procedure BraceComment;
begin
end;

procedure ParenComment;
begin
end;

procedure NoComment;
begin
end;

procedure DocOnInterface;
begin
end;

/// <summary>Documented at the implementation only.</summary>
procedure DocOnImplementation;
begin
end;

procedure Over(A: Integer);
begin
end;

procedure Over(const A: string);
begin
end;

procedure Over(A: Integer; B: Double);
begin
end;

procedure Shapes(const AConst: string; var AVar: Integer; out AOut: Double;
  const AOpen: array of Integer; var AUntyped; AFirst, ASecond: Byte;
  const AVarRec: array of const; ACallback: TCallback;
  ADefault: Integer; const AText: string; AMode: TMode);
begin
  AOut := 0;
end;

function Generic1(const AMap: TMap<string, TBag<Integer>>): TPair<string, Integer>;
begin
  Result.Key := '';
  Result.Value := 0;
end;

function ArrParam(const A: array of TPair<Byte, Word>; B: TArray<TArray<Integer>>): TArray<string>;
begin
  Result := nil;
end;

function ProcParam(ACompare: TCompare<Integer>; AProc: TCallback): Pointer;
begin
  Result := nil;
end;

function Res1(A: TArray<Integer>): TArray<string>;
begin
  Result := nil;
end;

function Res2(A: TArray<TArray<Integer>>): Integer;
begin
  Result := 0;
end;

function Res3(A: Integer): TArray<TArray<Integer>>;
begin
  Result := nil;
end;

function Res4(const A: array of Byte; B: Integer): TPair<Integer, string>;
begin
  Result.Key := B;
end;

/// <summary>Local helper, documented.</summary>
function LocalHelper(X: Integer): Integer;
begin
  Result := X;
end;

procedure Positions;
var
  Base: TDocBase;
  Child: TDocChild;
  Intf: IDocumented;
  Actor: TActor;
  I: Integer;
  D: Double;
  S: string;
  U: Byte;
  Map: TMap<string, TBag<Integer>>;
  Pair: TPair<string, Integer>;
  Mode: TMode;
begin
  Base := TDocBase.Create;
  Child := TDocChild.Create;
  Actor := TActor.Create;
  Intf := Actor;
  I := {@d_add}AddNumbers(1, 2);
  I := {@d_sub}Subtract(I, 1) + {@d_const}DocConst + {@d_var}DocVar;
  {@d_prose}PlainProse;
  {@d_malformed}Malformed;
  {@d_line}LineComment;
  {@d_brace}BraceComment;
  {@d_paren}ParenComment;
  {@d_none}NoComment;
  {@d_intf_decl}DocOnInterface;
  {@d_impl_decl}DocOnImplementation;
  {@d_over_int}Over(1);
  {@d_over_str}Over('s');
  {@d_over_two}Over(1, 2.5);
  {@d_shapes}Shapes(S, I, D, [1, 2], U, 1, 2, [I, S], nil);
  if Base.{@d_work_base}Work(1) and Child.{@d_work_child}Work(2) then
    Base.{@d_prop}Value := Base.{@d_field}FValue;
  Intf.{@d_intf_act}Act;
  Actor.{@d_class_act}Act;
  Mode := {@d_enumval}mdSecond;
  if Mode = mdFirst then
    I := {@d_local}LocalHelper(I);
  Map := nil;
  Pair := {@g_generic}Generic1(Map);
  S := {@g_arr}ArrParam([], nil)[0] + S;
  if {@g_proc}ProcParam(nil, nil) = nil then
    I := Pair.{@g_pairval}Value;
  if ({@g_res1}Res1(nil) = nil) and ({@g_res2}Res2(nil) = 0) and ({@g_res3}Res3(1) = nil) and ({@g_res4}Res4([], 1).Key = 0) then
    I := 1;
  if (Base is {@d_type}TDocBase) and (Mode in [Low({@d_enumtype}TMode)..mdSecond]) then
    I := 0;
end;

procedure Tokens;
label
  Done;
var
  Count: Integer;
  Text: string;
  Bag: TBag<Integer>;
  Cmp: TCompare<Integer>;
  Arr: array[0..3] of Integer;
begin
  Count := 1;
  Text := 'Count is not a name here';
  // {@t_comment}Count is not a name in this comment either
  {@t_first}Count := {@t_num}123 + Count{@t_after} {@t_ws} + 1;
  Text := {@t_strlit}'literal' + Text;
  Bag := TBag<{@t_genarg}Integer>.{@t_ctor}Create;
  Bag{@t_dot}.Add(Count);
  Cmp := function(const {@t_anon_decl}A, B: Integer): Integer
    begin
      {@t_result}Result := {@t_anon_use}A - B;
    end;
  Count := {@t_len}Length(Text);
  {@t_inc}Inc(Count);
  Count := {@t_sizeof}SizeOf(Count) + {@t_high}High(Arr) + {@t_ord}Ord(Text[1]);
  Count := {@t_default}Default(Integer);
  if {@t_typeinfo}TypeInfo(Integer) = nil then
    {@t_goto}goto {@t_label}Done;
  {@t_kw_if}if Count > 0 {@t_kw_then}then
    Count := Cmp(1, 2);
  {@t_writeln}Writeln({@t_system}System.{@t_syslen}Length(Text), {@t_true}True, {@t_nil}nil = nil);
  (*$IFDEF MSWINDOWS{@t_ifdef}*)
  Count := {@t_integer_cast}Integer({@t_maxint}MaxInt);
  {$ENDIF}
  (*$IFDEF NO_SUCH_SYMBOL{@t_ifdef_off}*)
  Count := 0;
  {$ENDIF}
  Text := {@t_string_cast}string({@t_ansi}AnsiString(Text));
Done:
  {@t_exit}Exit;
end;

end.
