unit HvDecl;

// Declarations the hover card describes: constants and their values,
// overloads, shadowing, with, helpers, inherited members, properties.
// Constant values were printed by an exe dcc built from this unit; the
// overload each call binds was printed by the overload itself.

interface

type
  TLevel = (lvLow, lvMid, lvHigh);
  TLevels = set of TLevel;
  TFlag = (fgA = 1, fgB = 5, fgC, fgD = 1000);

const
  {@c_int}CInt = 10;
  {@c_expr}CExpr = CInt * 2 + 1;
  {@c_div}CDiv = CExpr div 4;
  {@c_shl}CShl = 1 shl 10;
  {@c_hex}CHex = $FF;
  {@c_neg}CNeg = -CInt;
  {@c_big}CBig = 5000000000;
  {@c_high}CHigh = High(Integer);
  {@c_highb}CHighByte = High(Byte);
  {@c_low}CLow = Low(SmallInt);
  {@c_sizeof}CSizeOf = SizeOf(Int64);
  {@c_sizeptr}CSizePtr = SizeOf(Pointer);
  {@c_ord}COrd = Ord('A');
  {@c_ordenum}COrdEnum = Ord(lvHigh);
  {@c_ordflag}COrdFlag = Ord(fgC);
  {@c_chr}CChr = Chr(66);
  {@c_real}CReal = 1.5;
  {@c_realexpr}CRealExpr = CReal * 2;
  {@c_slash}CSlash = 10 / 4;
  {@c_str}CStr = 'abc';
  {@c_concat}CConcat = CStr + 'def';
  {@c_concat3}CConcat3 = 'x' + CStr + #33;
  {@c_char}CChar = 'z';
  {@c_quote}CQuote = 'it''s';
  {@c_bool}CBool = CInt > 5;
  {@c_not}CNot = not CBool;
  {@c_enum}CEnum = lvMid;
  {@c_succ}CSucc = Succ(lvLow);
  {@c_set}CSet = [lvLow, lvHigh];
  {@c_setexpr}CSetExpr = CSet + [lvMid] - [lvLow];
  {@c_nil}CNil = nil;
  {@c_len}CLen = Length(CStr);
  {@c_typed}CTyped: Integer = 42;
  {@c_typedexpr}CTypedExpr: Word = CInt * 3;
  {@c_typedstr}CTypedStr: string = 'typed';
  {@c_typedarr}CTypedArr: array[0..2] of Byte = (1, 2, 3);
  {@c_typedset}CTypedSet: TLevels = [lvMid];
  {@c_typedreal}CTypedReal: Double = 2.5;
  {@c_cast}CCast = Byte(300);
  {@c_trunc}CTrunc = Trunc(2.7);
  {@c_round}CRound = Round(2.5);
  {@c_abs}CAbs = Abs(-7);
  {@c_mod}CMod = -7 mod 3;
  {@c_and}CAnd = $F0 and $3C;
  {@c_xor}CXor = 5 xor 3;
  {@c_notint}CNotInt = not 0;
  {@c_odd}COdd = Odd(CInt);
  {@c_hi}CHi = Hi($1234);
  {@c_int64}CInt64 = Int64(1) shl 40;
  {@c_min}CMinInt = -2147483648;
  {@c_flag}CFlag = fgD;
  {@c_paren}CParen = (CInt + 2) * (CInt - 2);

resourcestring
  {@c_res}SResText = 'resource text';

type
  TBase = class
  private
    FName: string;
    FSize: Integer;
    function GetSize: Integer;
    procedure SetSize(AValue: Integer);
    function GetItem(AIndex: Integer): string;
    procedure SetItem(AIndex: Integer; const AValue: string);
  public
    Tag: Integer;
    constructor Create(const AName: string);
    function Describe: string; virtual;
    procedure Run; overload;
    procedure Run(ACount: Integer); overload;
    procedure Run(const AText: string); overload;
    function Execute: Boolean; overload; virtual;
    function Execute(AParent: Integer): Boolean; overload; virtual;
    class function Kind: Integer; virtual;
    property {@p_decl_name}Name: string read FName write FName;
    property Size: Integer read GetSize write SetSize;
    property ReadOnlySize: Integer read FSize;
    property WriteOnlySize: Integer write SetSize;
    property Items[AIndex: Integer]: string read GetItem write SetItem; default;
    property Stored: Integer read FSize write FSize stored False default 3;
  end;

  TChild = class(TBase)
  public
    Tag: string;
    function Describe: string; override;
    function Execute(AParent: Integer): Boolean; override;
    procedure Run(AFlag: Boolean); overload;
    procedure Probe;
    property Size;
  end;

  TBaseHelper = class helper for TBase
    function Shout: string;
    function Describe: string;
  end;

  TIntHelper = record helper for Integer
    function Doubled: Integer;
  end;

  TVec = record
    X, Y: Double;
    class operator Add(const A, B: TVec): TVec;
    class operator Implicit(A: Double): TVec;
    function Len: Double;
  end;

  IShape = interface
    function Area: Double;
    function GetName: string;
    property Name: string read GetName;
  end;

function Pick(A: Integer): string; overload;
function Pick(A: Int64): string; overload;
function Pick(A: Double): string; overload;
function Pick(const A: string): string; overload;
function Pick(A: Char): string; overload;
function Pick(A, B: Integer): string; overload;
function Pick(A: TLevel): string; overload;
function Pick(A: Byte): string; overload;
function Solo(A: Integer): Integer;
procedure UseOverloads;
procedure UseMembers;
procedure UseShadow(Tag: Integer);
procedure UseWith;

var
  Tag: Byte;
  {@v_global}GlobalChild: TChild;

implementation

function Pick(A: Integer): string;
begin
  Result := 'Integer';
end;

function Pick(A: Int64): string;
begin
  Result := 'Int64';
end;

function Pick(A: Double): string;
begin
  Result := 'Double';
end;

function Pick(const A: string): string;
begin
  Result := 'string';
end;

function Pick(A: Char): string;
begin
  Result := 'Char';
end;

function Pick(A, B: Integer): string;
begin
  Result := 'Integer,Integer';
end;

function Pick(A: TLevel): string;
begin
  Result := 'TLevel';
end;

function Pick(A: Byte): string;
begin
  Result := 'Byte';
end;

function Solo(A: Integer): Integer;
begin
  Result := A;
end;

constructor TBase.Create(const AName: string);
begin
  FName := AName;
end;

function TBase.GetSize: Integer;
begin
  Result := FSize;
end;

procedure TBase.SetSize(AValue: Integer);
begin
  FSize := AValue;
end;

function TBase.GetItem(AIndex: Integer): string;
begin
  Result := FName;
end;

procedure TBase.SetItem(AIndex: Integer; const AValue: string);
begin
  FName := AValue;
end;

function TBase.Describe: string;
begin
  Result := 'TBase.Describe';
end;

procedure TBase.Run;
begin
  Writeln('Run()');
end;

procedure TBase.Run(ACount: Integer);
begin
  Writeln('Run(Integer)');
end;

procedure TBase.Run(const AText: string);
begin
  Writeln('Run(string)');
end;

function TBase.Execute: Boolean;
begin
  Writeln('TBase.Execute()');
  Result := True;
end;

function TBase.Execute(AParent: Integer): Boolean;
begin
  Writeln('TBase.Execute(Integer)');
  Result := True;
end;

class function TBase.Kind: Integer;
begin
  Result := 1;
end;

function TChild.Describe: string;
begin
  Result := 'TChild.Describe / ' + inherited {@inh_describe}Describe;
end;

function TChild.Execute(AParent: Integer): Boolean;
begin
  Writeln('TChild.Execute(Integer)');
  Result := inherited {@inh_execute}Execute(AParent);
end;

procedure TChild.Run(AFlag: Boolean);
begin
  Writeln('TChild.Run(Boolean)');
end;

procedure TChild.Probe;
begin
  // The field of TChild hides the one of TBase.
  {@m_tag_self}Tag := 'child';
  TBase(Self).{@m_tag_inh}Tag := 7;
  {@m_name_impl}Name := {@m_self}Self.{@m_fname}FName;
  {@m_run_bool}Run(True);
  {@m_run_int}Run(3);
  {@m_run_none}Run;
  if {@m_exec_bare}Execute then
    {@m_exec_arg}Execute(1);
end;

function TBaseHelper.Shout: string;
begin
  Result := 'SHOUT';
end;

function TBaseHelper.Describe: string;
begin
  Result := 'helper Describe';
end;

function TIntHelper.Doubled: Integer;
begin
  Result := Self * 2;
end;

class operator TVec.Add(const A, B: TVec): TVec;
begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
end;

class operator TVec.Implicit(A: Double): TVec;
begin
  Result.X := A;
  Result.Y := A;
end;

function TVec.Len: Double;
begin
  Result := X + Y;
end;

procedure UseOverloads;
var
  B: Byte;
  W: Word;
  I: Integer;
  C: Cardinal;
  Q: Int64;
  Si: Single;
  S: string;
  Ch: Char;
  L: TLevel;
begin
  B := 1; W := 1; I := 1; C := 1; Q := 1; Si := 1; S := 's'; Ch := 'c'; L := lvMid;
  Writeln({@o_lit}Pick(1));
  Writeln({@o_lit300}Pick(300));
  Writeln({@o_big}Pick(5000000000));
  Writeln({@o_real}Pick(1.5));
  Writeln({@o_str}Pick('ab'));
  Writeln({@o_chlit}Pick('a'));
  Writeln({@o_two}Pick(1, 2));
  Writeln({@o_enum}Pick(lvHigh));
  Writeln({@o_b}Pick(B));
  Writeln({@o_w}Pick(W));
  Writeln({@o_i}Pick(I));
  Writeln({@o_c}Pick(C));
  Writeln({@o_q}Pick(Q));
  Writeln({@o_si}Pick(Si));
  Writeln({@o_s}Pick(S));
  Writeln({@o_ch}Pick(Ch));
  Writeln({@o_l}Pick(L));
  Writeln({@o_expr}Pick(B + 1));
  Writeln({@o_div}Pick(I / 2));
  Writeln({@o_concat}Pick(S + Ch));
  Writeln({@o_len}Pick(Length(S)));
  Writeln({@o_ord}Pick(Ord(Ch)));
  Writeln({@o_nested}Pick({@o_inner}Pick(I)));
  Writeln({@o_solo}Solo(1));
  Writeln({@o_qual}HvDecl.Pick(Q));
end;

procedure UseMembers;
var
  Base: TBase;
  Child: TChild;
  V, V2: TVec;
  I: Integer;
  Shape: IShape;
begin
  Child := TChild.{@m_ctor}Create('n');
  Base := Child;
  I := 5;
  Shape := nil;
  Writeln(Base.{@m_describe}Describe);
  Writeln(Child.{@m_describe_child}Describe);
  Writeln(Base.{@m_shout}Shout);
  Writeln(I.{@m_doubled}Doubled);
  Base.{@m_run0}Run;
  Base.{@m_run1}Run(1);
  Base.{@m_runs}Run('s');
  Child.{@m_runb}Run(False);
  Child.{@m_runc}Run('inherited overload');
  Child.{@m_exec0}Execute;
  Child.{@m_exec1}Execute(2);
  Base.{@m_tag_base}Tag := 1;
  Child.{@m_tag_child}Tag := 's';
  Base.{@m_size}Size := Base.{@m_ro}ReadOnlySize;
  Base.{@m_wo}WriteOnlySize := 1;
  Child.{@m_size_child}Size := 2;
  Base.{@m_items}Items[0] := Base{@m_default}[1];
  Base.{@m_stored}Stored := TBase.{@m_kind}Kind;
  V.X := 1; V.{@m_y}Y := 2;
  V2 := V {@m_plus}+ V;
  V2 := 2.5;
  Writeln(V2.{@m_len}Len);
  if Shape <> nil then
    Writeln(Shape.{@m_intf_area}Area, Shape.{@m_intf_name}Name);
  Writeln({@m_const}CExpr, {@m_res}SResText, {@m_unitq}HvDecl.{@m_unitq_c}CInt);
  Writeln(Ord({@m_enumval}lvHigh), Ord({@m_flagval}fgC));
  {@m_global}GlobalChild := Child;
end;

procedure UseShadow(Tag: Integer);
var
  CInt: string;
begin
  // The parameter hides the unit variable, the local hides the constant.
  {@sh_param}Tag := 1;
  HvDecl.{@sh_unit}Tag := 2;
  CInt := 'local';
  Writeln({@sh_local}CInt, HvDecl.{@sh_const}CInt);
  var {@sh_inline_decl}Solo := 1.5;
  Writeln({@sh_inline}Solo);
end;

procedure UseWith;
var
  V: TVec;
  X: Integer;
  Base: TBase;
begin
  X := 1;
  Base := TBase.Create('w');
  with V do
  begin
    // X is the record's field here, not the local.
    {@w_x}X := 2;
    Writeln({@w_len}Len);
  end;
  with Base do
  begin
    {@w_tag}Tag := 3;
    {@w_run}Run(X);
    Writeln({@w_name}Name);
  end;
  Writeln({@w_after}X);
end;

end.
