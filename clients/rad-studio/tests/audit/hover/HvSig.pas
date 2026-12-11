unit HvSig;

// Calls for textDocument/signatureHelp and pastree/annotateArgs. Which
// overload each complete call binds was printed by the overload itself
// (local/audit/hover/truth-sig.js runs UseCalls).

interface

type
  TShape = (shRound, shSquare);
  TNotify = procedure(ACode: Integer; const AText: string) of object;
  TBinary = reference to function(ALeft, ARight: Integer): Integer;
  TPlainFn = function(AValue: Double; AFlag: Boolean): string;

  TGrid = class
  private
    function GetCell(ACol, ARow: Integer): string;
    procedure SetCell(ACol, ARow: Integer; const AValue: string);
    function GetLine(AIndex: Integer): string;
  public
    OnNotify: TNotify;
    constructor Create(AWidth, AHeight: Integer); overload;
    constructor Create(const AName: string); overload;
    procedure Resize(AWidth: Integer; AHeight: Integer = 1; AKeep: Boolean = False); virtual;
    procedure Fill(const AValues: array of Integer; AFrom: Integer);
    procedure Fire(ACode: Integer; const AText: string);
    function Combine<T>(const AFirst: T; ASecond: Integer): T;
    function Convert<TFrom, TTo>(const AValue: TFrom; ADefault: TTo): TTo;
    property Cells[ACol, ARow: Integer]: string read GetCell write SetCell; default;
    property Lines[AIndex: Integer]: string read GetLine;
  end;

  TWideGrid = class(TGrid)
  public
    procedure Resize(AWidth: Integer; AHeight: Integer = 1; AKeep: Boolean = False); override;
  end;

function Mix(AOnly: Integer): string; overload;
function Mix(AInt: Integer; BInt: Integer): string; overload;
function Mix(ANum: Integer; const BStr: string): string; overload;
function Mix(const AStr: string; BNum: Integer; CReal: Double): string; overload;
function Mix(AReal: Double; BShape: TShape): string; overload;
function Pair(AFirst, ASecond: Integer): Integer;
function Dflt(ARequired: Integer; AOptional: Integer = 5; const AName: string = 'n'): Integer;
function Sum(const AValues: array of Integer): Integer;
function Fmt(const APattern: string; const AArgs: array of const): string;
procedure Modify(var ATarget: Integer; out AResult: string; const ASource: Double);
procedure Untyped(var ABuffer; ASize: Integer);
function Apply(AFunc: TBinary; ASeed: Integer): Integer;
function NoArgs: Integer;
procedure UseCalls;

implementation

function Mix(AOnly: Integer): string;
begin
  Result := 'Mix(Integer)';
end;

function Mix(AInt: Integer; BInt: Integer): string;
begin
  Result := 'Mix(Integer,Integer)';
end;

function Mix(ANum: Integer; const BStr: string): string;
begin
  Result := 'Mix(Integer,string)';
end;

function Mix(const AStr: string; BNum: Integer; CReal: Double): string;
begin
  Result := 'Mix(string,Integer,Double)';
end;

function Mix(AReal: Double; BShape: TShape): string;
begin
  Result := 'Mix(Double,TShape)';
end;

function Pair(AFirst, ASecond: Integer): Integer;
begin
  Result := AFirst + ASecond;
end;

function Dflt(ARequired: Integer; AOptional: Integer; const AName: string): Integer;
begin
  Result := ARequired + AOptional;
end;

function Sum(const AValues: array of Integer): Integer;
var
  V: Integer;
begin
  Result := 0;
  for V in AValues do
    Inc(Result, V);
end;

function Fmt(const APattern: string; const AArgs: array of const): string;
begin
  Result := APattern;
end;

procedure Modify(var ATarget: Integer; out AResult: string; const ASource: Double);
begin
  AResult := '';
  ATarget := Trunc(ASource);
end;

procedure Untyped(var ABuffer; ASize: Integer);
begin
end;

function Apply(AFunc: TBinary; ASeed: Integer): Integer;
begin
  Result := AFunc(ASeed, ASeed);
end;

function NoArgs: Integer;
begin
  Result := 0;
end;

function PlainImpl(AValue: Double; AFlag: Boolean): string;
begin
  Result := 'plain';
end;

constructor TGrid.Create(AWidth, AHeight: Integer);
begin
  Writeln('TGrid.Create(Integer,Integer)');
end;

constructor TGrid.Create(const AName: string);
begin
  Writeln('TGrid.Create(string)');
end;

function TGrid.GetCell(ACol, ARow: Integer): string;
begin
  Result := 'cell';
end;

procedure TGrid.SetCell(ACol, ARow: Integer; const AValue: string);
begin
end;

function TGrid.GetLine(AIndex: Integer): string;
begin
  Result := 'line';
end;

procedure TGrid.Resize(AWidth: Integer; AHeight: Integer; AKeep: Boolean);
begin
  Writeln('TGrid.Resize');
end;

procedure TGrid.Fill(const AValues: array of Integer; AFrom: Integer);
begin
end;

procedure TGrid.Fire(ACode: Integer; const AText: string);
begin
end;

function TGrid.Combine<T>(const AFirst: T; ASecond: Integer): T;
begin
  Result := AFirst;
end;

function TGrid.Convert<TFrom, TTo>(const AValue: TFrom; ADefault: TTo): TTo;
begin
  Result := ADefault;
end;

procedure TWideGrid.Resize(AWidth: Integer; AHeight: Integer; AKeep: Boolean);
begin
  inherited {@s_inherited}Resize(AWidth, {@s_inherited_2}AHeight, AKeep);
  Writeln('TWideGrid.Resize');
end;

procedure UseCalls;
var
  Grid: TGrid;
  Wide: TWideGrid;
  I: Integer;
  D: Double;
  S: string;
  Buf: array[0..3] of Byte;
  Bin: TBinary;
  Plain: TPlainFn;
begin
  I := 1; D := 1.5; S := 's';
  Writeln({@s_mix1}Mix(I));
  Writeln({@s_mix_ii}Mix(I, {@s_mix_ii_2}2));
  Writeln({@s_mix_is}Mix(I, {@s_mix_is_2}'two'));
  Writeln({@s_mix_sid}Mix('one', 2, {@s_mix_sid_3}3.5));
  Writeln({@s_mix_ds}Mix(D, {@s_mix_ds_2}shSquare));
  Writeln({@s_mix_lit_ds}Mix(1.5, shRound));
  Writeln({@s_nested}Mix(Pair(1, {@s_nested_in}2), {@s_nested_out}'x'));
  Writeln({@s_comma_str}Mix('a,b', {@s_comma_str_2}2, 3.0));
  Writeln({@s_bracket}Mix(Sum([1, 2, {@s_bracket_in}3]), {@s_bracket_out}4));
  I := {@s_dflt1}Dflt(1);
  I := {@s_dflt2}Dflt(1, {@s_dflt2_2}2);
  I := {@s_dflt3}Dflt(1, 2, {@s_dflt3_3}'name');
  I := {@s_sum}Sum([1, 2, 3]);
  S := {@s_fmt}Fmt('%d %s', [I, {@s_fmt_in}S]);
  {@s_modify}Modify(I, S, {@s_modify_3}D);
  {@s_untyped}Untyped(Buf, {@s_untyped_2}SizeOf(Buf));
  Grid := TGrid.{@s_ctor_ii}Create(1, {@s_ctor_ii_2}2);
  Grid := TGrid.{@s_ctor_s}Create({@s_ctor_s_1}'named');
  Wide := TWideGrid.Create(3, 4);
  Grid.{@s_resize1}Resize(10);
  Grid.{@s_resize3}Resize(10, 20, {@s_resize3_3}True);
  Wide.{@s_wide_resize}Resize(1, {@s_wide_resize_2}2);
  Grid.{@s_fill}Fill([1, 2], {@s_fill_2}0);
  S := Grid.{@s_cells}Cells[1, {@s_cells_2}2];
  S := Grid{@s_default}[3, {@s_default_2}4];
  S := Grid.Lines[{@s_lines_1}5];
  S := Grid.{@s_generic}Combine<string>('g', {@s_generic_2}1);
  I := Grid.Combine<Integer>(Pair(1, 2), {@s_generic_i_2}1);
  I := Grid.{@s_convert}Convert<string, Integer>('c', {@s_convert_2}7);
  Grid.OnNotify := Grid.Fire;
  Grid.{@s_event}OnNotify(1, {@s_event_2}'text');
  Bin := function(ALeft, ARight: Integer): Integer
    begin
      Result := ALeft + ARight;
    end;
  I := {@s_refcall}Bin(1, {@s_refcall_2}2);
  I := {@s_apply}Apply(Bin, {@s_apply_2}3);
  I := Apply(function(ALeft, ARight: Integer): Integer
    begin
      Result := Pair(ALeft, {@s_in_anon}ARight);
    end, {@s_after_anon}4);
  Plain := PlainImpl;
  S := {@s_plain}Plain(1.5, {@s_plain_2}True);
  I := {@s_multiline}Pair(
    1,
    {@s_multiline_2}2);
  I := {@s_noargs}NoArgs;
  I := NoArgs(){@s_after_paren};
  I := Pair(1, 2){@s_after_close} + 1;
  I := {@s_before_paren}Pair{@s_at_paren}(1, 2);
  Writeln({@s_writeln_arg}I, S, D);
  S := Copy(S, {@s_copy_2}1, 2);
  {@s_blank}I := 0;
  S := Fmt('x', [Pair(1, {@s_deep}2), 3]);
  Writeln(S, {@s_writeln_2}I);
  Writeln(Output, {@s_writeln_f}I);
  Str(I, {@s_str_2}S);
  Inc(I, {@s_inc_2}2);
  S := Copy(S, 2{@s_copy_end});
  Insert('x', S, {@s_insert_3}1);
  Delete(S, 1, {@s_delete_3}1);
  SetLength(S, {@s_setlength_2}3);
  if (I > 0) and (D > 0) then
    Grid.Free;
  Wide.Free;
end;

end.
