unit HvInfer;

// Inline variables with an inferred type. The type each scenario expects is
// the one dcc gave the variable: a program generated from this unit passed
// every variable to a generic routine that printed TypeInfo(T).Name and
// SizeOf(T) (local/audit/hover/truth-infer.js).

interface

type
  TColor = (cRed, cGreen, cBlue);
  TColors = set of TColor;
  TPoint2 = record
    X, Y: Integer;
  end;
  IThing = interface
    function Value: Integer;
  end;
  TThing = class(TInterfacedObject, IThing)
    FCount: Word;
    function Value: Integer;
    function Next: TThing;
    class function Make: TThing;
    procedure Probe;
  end;
  TThingClass = class of TThing;
  TUtil = record
    class function Same<T>(const A: T): T; static;
    class function ArrOf<T>(const A: T): TArray<T>; static;
  end;
  TBox<T> = class
    FItem: T;
    function Get: T;
  end;
  TCountdown = record
    FCur: Integer;
    function GetCurrent: Int64;
    function MoveNext: Boolean;
    property Current: Int64 read GetCurrent;
  end;
  TRange = record
    function GetEnumerator: TCountdown;
  end;
  TIntFunc = function(A: Integer): Integer;

function MakeIntf: IThing;
function MakeBox: TBox<Word>;
function Twice(A: Integer): Integer;
procedure Literals;
procedure Arithmetic;
procedure Intrinsics;
procedure Structured;
procedure Loops;

implementation

function TThing.Value: Integer;
begin
  Result := FCount;
end;

function TThing.Next: TThing;
begin
  Result := Self;
end;

class function TThing.Make: TThing;
begin
  Result := TThing.Create;
end;

procedure TThing.Probe;
begin
  var {@p_self}VSelf := Self;
  var {@p_field}VField := FCount;
  var {@p_meth}VMeth := Value;
  var {@p_next}VNext := Next.Next;
end;

class function TUtil.Same<T>(const A: T): T;
begin
  Result := A;
end;

class function TUtil.ArrOf<T>(const A: T): TArray<T>;
begin
  Result := [A];
end;

function TBox<T>.Get: T;
begin
  Result := FItem;
end;

function TCountdown.GetCurrent: Int64;
begin
  Result := FCur;
end;

function TCountdown.MoveNext: Boolean;
begin
  Dec(FCur);
  Result := FCur >= 0;
end;

function TRange.GetEnumerator: TCountdown;
begin
  Result.FCur := 3;
end;

function MakeIntf: IThing;
begin
  Result := TThing.Create;
end;

function MakeBox: TBox<Word>;
begin
  Result := TBox<Word>.Create;
end;

function Twice(A: Integer): Integer;
begin
  Result := A * 2;
end;

procedure Literals;
begin
  var {@l_0}L0 := 0;
  var {@l_127}L127 := 127;
  var {@l_128}L128 := 128;
  var {@l_255}L255 := 255;
  var {@l_256}L256 := 256;
  var {@l_40000}L40000 := 40000;
  var {@l_70000}L70000 := 70000;
  var {@l_2g}L2G := 2147483647;
  var {@l_2g1}L2G1 := 2147483648;
  var {@l_3g}L3G := 3000000000;
  var {@l_5g}L5G := 5000000000;
  var {@l_m1}LM1 := -1;
  var {@l_m129}LM129 := -129;
  var {@l_m40000}LM40000 := -40000;
  var {@l_m3g}LM3G := -3000000000;
  var {@l_hexff}LHexFF := $FF;
  var {@l_hex8}LHex8 := $FFFFFFFF;
  var {@l_hex9}LHex9 := $1FFFFFFFF;
  var {@l_hex16}LHex16 := $FFFFFFFFFFFFFFFF;
  var {@l_bin}LBin := %1010;
  var {@l_float}LFloat := 1.5;
  var {@l_exp}LExp := 1E10;
  var {@l_char}LChar := 'a';
  var {@l_str}LStr := 'ab';
  var {@l_empty}LEmpty := '';
  var {@l_hash}LHash := #65;
  var {@l_hash2}LHash2 := #65#66;
  var {@l_quote}LQuote := '''';
  var {@l_true}LTrue := True;
  var {@l_nil}LNil := nil;
  var {@l_enum}LEnum := cGreen;
  var {@l_set}LSet := [cRed, cBlue];
  var {@l_intset}LIntSet := [1, 2, 3];
  var {@l_charset}LCharSet := ['a', 'b'];
  var {@l_bigints}LBigInts := [1, 2, 300];
end;

procedure Arithmetic;
var
  B, B2: Byte;
  Sh: ShortInt;
  W: Word;
  Sm: SmallInt;
  I: Integer;
  C: Cardinal;
  Q: Int64;
  U: UInt64;
  N: NativeInt;
  Si: Single;
  D: Double;
  E: Extended;
  Cu: Currency;
  S: string;
  Ch: Char;
  A: AnsiString;
  ACh: AnsiChar;
  SS: ShortString;
  Bo: Boolean;
  P: PByte;
begin
  B := 1; B2 := 2; Sh := 1; W := 1; Sm := 1; I := 1; C := 1; Q := 1; U := 1;
  N := 1; Si := 1; D := 1; E := 1; Cu := 1; S := 'x'; Ch := 'c'; A := 'a';
  ACh := 'a'; SS := 's'; Bo := True; P := @B;
  var {@a_lit_add}ALitAdd := 1 + 2;
  var {@a_lit_big}ALitBig := 2000000000 + 100000000;
  var {@a_lit_real}ALitReal := 1 + 2.0;
  var {@a_div}ADiv := 10 div 3;
  var {@a_mod}AMod := 10 mod 3;
  var {@a_slash}ASlash := 10 / 2;
  var {@a_shl}AShl := 1 shl 40;
  var {@a_bb}ABB := B + B2;
  var {@a_b}AB := B;
  var {@a_negb}ANegB := -B;
  var {@a_notb}ANotB := not B;
  var {@a_band}ABAnd := B and B2;
  var {@a_bw}ABW := B * W;
  var {@a_shsm}AShSm := Sh + Sm;
  var {@a_ww}AWW := W * W;
  var {@a_ii}AII := I + I;
  var {@a_iq}AIQ := I + Q;
  var {@a_ic}AIC := I + C;
  var {@a_cc}ACC := C + C;
  var {@a_c1}AC1 := C + 1;
  var {@a_qu}AQU := Q + U;
  var {@a_uu}AUU := U + U;
  var {@a_in}AIN := I + N;
  var {@a_qdivi}AQDivI := Q div I;
  var {@a_islash}AISlash := I / I;
  var {@a_ishl}AIShl := I shl 2;
  var {@a_bshl}ABShl := B shl 2;
  var {@a_d}AD := D;
  var {@a_si}ASi := Si;
  var {@a_e}AE := E;
  var {@a_cu}ACu := Cu;
  var {@a_negd}ANegD := -D;
  var {@a_sisi}ASiSi := Si + Si;
  var {@a_sid}ASiD := Si * D;
  var {@a_dd}ADD := D * D;
  var {@a_d2}AD2 := D * 2;
  var {@a_ie}AIE := I + E;
  var {@a_isi}AISi := I * Si;
  var {@a_cu2}ACu2 := Cu * 2;
  var {@a_cucu}ACuCu := Cu + Cu;
  var {@a_cud}ACuD := Cu * D;
  var {@a_cuslash}ACuSlash := Cu / 2;
  var {@a_sch}ASCh := S + Ch;
  var {@a_chch}AChCh := Ch + Ch;
  var {@a_ss}ASS := S + S;
  var {@a_slit}ASLit := S + 'x';
  var {@a_aa}AAA := A + A;
  var {@a_as}AAS := A + S;
  var {@a_ach}AACh := A + ACh;
  var {@a_shs}AShS := SS + SS;
  var {@a_shsch}AShSCh := SS + ACh;
  var {@a_cmp}ACmp := I < Q;
  var {@a_and}AAnd := Bo and (I > 0);
  var {@a_in_set}AInSet := I in [1, 2];
  var {@a_pinc}APInc := P + 1;
  var {@a_pdiff}APDiff := P - P;
  var {@a_ifexpr}AIfExpr := if Bo then 1 else 2;
  var {@a_ifmixed}AIfMixed := if Bo then I else Q;
  var {@a_ifstr}AIfStr := if Bo then 'a' else 'bc';
  var {@a_paren}AParen := (B);
  var {@a_strcmp}AStrCmp := S = 'x';
end;

procedure Intrinsics;
var
  S: string;
  A: AnsiString;
  Arr: array[3..7] of Word;
  Dyn: array of Double;
  I: Integer;
  Q: Int64;
  B: Byte;
  W: Word;
  D: Double;
  Col: TColor;
  Ch: Char;
  Obj: TObject;
begin
  S := 'abc'; A := 'abc'; Dyn := [1.5]; I := 1; Q := 1; B := 1; W := 1; D := 1.5;
  Col := cRed; Ch := 'a'; Obj := TThing.Create; Arr[3] := 1;
  var {@n_ord_ch}NOrdCh := Ord('a');
  var {@n_ord_var}NOrdVar := Ord(Ch);
  var {@n_ord_true}NOrdTrue := Ord(True);
  var {@n_ord_enum}NOrdEnum := Ord(Col);
  var {@n_ord_q}NOrdQ := Ord(Q);
  var {@n_chr}NChr := Chr(65);
  var {@n_len}NLen := Length(S);
  var {@n_len_arr}NLenArr := Length(Arr);
  var {@n_len_dyn}NLenDyn := Length(Dyn);
  var {@n_high_arr}NHighArr := High(Arr);
  var {@n_low_arr}NLowArr := Low(Arr);
  var {@n_high_dyn}NHighDyn := High(Dyn);
  var {@n_high_int}NHighInt := High(Integer);
  var {@n_high_byte}NHighByte := High(Byte);
  var {@n_high_i64}NHighI64 := High(Int64);
  var {@n_high_b}NHighB := High(B);
  var {@n_high_enum}NHighEnum := High(TColor);
  var {@n_high_str}NHighStr := High(S);
  var {@n_sizeof}NSizeOf := SizeOf(Integer);
  var {@n_copy}NCopy := Copy(S, 1, 2);
  var {@n_copy_a}NCopyA := Copy(A, 1, 2);
  var {@n_copy_dyn}NCopyDyn := Copy(Dyn, 0, 1);
  var {@n_pos}NPos := Pos('a', S);
  var {@n_trunc}NTrunc := Trunc(D);
  var {@n_round}NRound := Round(D);
  var {@n_int}NInt := Int(D);
  var {@n_frac}NFrac := Frac(D);
  var {@n_abs_i}NAbsI := Abs(I);
  var {@n_abs_q}NAbsQ := Abs(Q);
  var {@n_abs_d}NAbsD := Abs(D);
  var {@n_abs_b}NAbsB := Abs(B);
  var {@n_sqr_i}NSqrI := Sqr(I);
  var {@n_sqr_d}NSqrD := Sqr(D);
  var {@n_sqrt}NSqrt := Sqrt(4);
  var {@n_succ_enum}NSuccEnum := Succ(Col);
  var {@n_pred_b}NPredB := Pred(B);
  var {@n_succ_i}NSuccI := Succ(I);
  var {@n_succ_ch}NSuccCh := Succ(Ch);
  var {@n_hi}NHi := Hi(W);
  var {@n_lo}NLo := Lo(W);
  var {@n_swap}NSwap := Swap(W);
  var {@n_odd}NOdd := Odd(I);
  var {@n_assigned}NAssigned := Assigned(Obj);
  var {@n_default}NDefault := Default(Word);
  var {@n_typeinfo}NTypeInfo := TypeInfo(Integer);
  var {@n_addr}NAddr := Addr(I);
  var {@n_at}NAt := @I;
  var {@n_at_d}NAtD := @D;
  var {@n_upcase}NUpCase := UpCase(Ch);
  var {@n_pi}NPi := Pi;
  var {@n_cast_int}NCastInt := Integer(B);
  var {@n_cast_byte}NCastByte := Byte(I);
  var {@n_cast_i64}NCastI64 := Int64(1);
  var {@n_cast_ch}NCastCh := Char(65);
  var {@n_cast_pchar}NCastPChar := PChar(S);
  var {@n_cast_ptr}NCastPtr := Pointer(Obj);
  var {@n_cast_enum}NCastEnum := TColor(1);
  var {@n_cast_str}NCastStr := string(A);
  var {@n_idx_str}NIdxStr := S[1];
  var {@n_idx_ansi}NIdxAnsi := A[1];
  var {@n_idx_arr}NIdxArr := Arr[3];
  var {@n_idx_dyn}NIdxDyn := Dyn[0];
  var {@n_nameof}NNameOf := NameOf(I);
  var {@n_sizeof_var}NSizeOfVar := SizeOf(Q);
  var {@n_is}NIs := Obj is TThing;
  var {@n_as}NAs := Obj as TThing;
  var {@n_concat}NConcat := Concat(S, S);
  var {@n_low_int}NLowInt := Low(Integer);
  var {@n_low_short}NLowShort := Low(ShortInt);
  var {@n_high_word}NHighWord := High(Word);
  var {@n_high_card}NHighCard := High(Cardinal);
  var {@n_high_char}NHighChar := High(Char);
  var {@n_high_bool}NHighBool := High(Boolean);
end;

procedure Structured;
var
  Pt: TPoint2;
  PPt: ^TPoint2;
  Th: TThing;
  Cls: TThingClass;
  Fn: TIntFunc;
  Sets: TColors;
  Dyn: TArray<string>;
  Matrix: array[0..1, 0..2] of Single;
  Rng: TRange;
begin
  Pt.X := 1; Pt.Y := 2; PPt := @Pt; Th := TThing.Create; Cls := TThing; Fn := Twice;
  Sets := [cRed]; Dyn := ['a']; Matrix[0, 0] := 1;
  var {@s_create}SCreate := TThing.Create;
  var {@s_make}SMake := TThing.Make;
  var {@s_clsref}SClsRef := Cls.Create;
  var {@s_intf}SIntf := MakeIntf;
  var {@s_intf_call}SIntfCall := MakeIntf.Value;
  var {@s_rec}SRec := Pt;
  var {@s_fld}SFld := Pt.X;
  var {@s_deref}SDeref := PPt^;
  var {@s_deref_fld}SDerefFld := PPt.Y;
  var {@s_addr_rec}SAddrRec := @Pt;
  var {@s_gen_int}SGenInt := TUtil.Same<Integer>(1);
  var {@s_gen_inf}SGenInf := TUtil.Same(Pt);
  var {@s_gen_str}SGenStr := TUtil.Same('abc');
  var {@s_gen_arr}SGenArr := TUtil.ArrOf<Byte>(1);
  var {@s_box}SBox := MakeBox;
  var {@s_box_get}SBoxGet := MakeBox.Get;
  var {@s_box_new}SBoxNew := TBox<TPoint2>.Create;
  var {@s_box_fld}SBoxFld := SBoxNew.FItem;
  var {@s_fn_call}SFnCall := Fn(1);
  var {@s_routine}SRoutine := Twice(2);
  var {@s_set_var}SSetVar := Sets;
  var {@s_set_add}SSetAdd := Sets + [cBlue];
  var {@s_set_in}SSetIn := cRed in Sets;
  var {@s_dyn}SDyn := Dyn;
  var {@s_dyn_el}SDynEl := Dyn[0];
  var {@s_matrix_row}SMatrixRow := Matrix[0];
  var {@s_matrix_el}SMatrixEl := Matrix[0, 1];
  var {@s_rng}SRng := Rng.GetEnumerator;
  var {@s_rng_cur}SRngCur := Rng.GetEnumerator.Current;
  var {@s_cls}SCls := Cls;
  var {@s_th_next}SThNext := Th.Next;
  var {@s_th_fld}SThFld := Th.FCount;
  var {@s_chain}SChain := SCreate;
  var {@s_chain2}SChain2 := SChain.Value + 1;
  var {@s_typed}STyped: Int64 := 1;
  var {@s_typed_use}SUse := STyped;
  var {@s_arr_ctor}SArrCtor := TArray<Integer>.Create(1, 2);
  if {@s_use_create}SCreate = nil then
    SUse := {@s_use_fld}SFld + {@s_use_boxget}SBoxGet;
end;

procedure Loops;
var
  Arr: array[3..7] of Word;
  Dyn: array of Int64;
  Strs: TArray<string>;
  Pts: array[0..1] of TPoint2;
  S: string;
  A: AnsiString;
  Sets: TColors;
  Rng: TRange;
  B: Byte;
  Q: Int64;
begin
  S := 'abc'; A := 'abc'; Sets := [cRed]; Dyn := [1]; Strs := ['a']; B := 1;
  Q := 5; Arr[3] := 0; Pts[0].X := 0;
  for var {@f_lowhigh}FLowHigh := Low(Arr) to High(Arr) do begin end;
  for var {@f_lits}FLits := 0 to 255 do begin end;
  for var {@f_big}FBig := 0 to 70000 do begin end;
  for var {@f_len}FLen := 0 to Length(S) - 1 do begin end;
  for var {@f_dyn}FDyn := 0 to High(Dyn) do begin end;
  for var {@f_byte}FByte := Low(Byte) to High(Byte) do begin end;
  for var {@f_bvar}FBVar := B to 10 do begin end;
  for var {@f_qvar}FQVar := 1 to Q do begin end;
  for var {@f_enum}FEnum := cRed to cBlue do begin end;
  for var {@f_enumlh}FEnumLH := Low(TColor) to High(TColor) do begin end;
  for var {@f_char}FChar := 'a' to 'z' do begin end;
  for var {@f_down}FDown := 10 downto 1 do begin end;
  for var {@f_neg}FNeg := -1 to 1 do begin end;
  for var {@f_bool}FBool := False to True do begin end;
  for var {@in_arr}InArr in Arr do begin end;
  for var {@in_dyn}InDyn in Dyn do begin end;
  for var {@in_strs}InStrs in Strs do begin end;
  for var {@in_pts}InPts in Pts do begin end;
  for var {@in_str}InStr in S do begin end;
  for var {@in_ansi}InAnsi in A do begin end;
  for var {@in_set}InSet in Sets do begin end;
  for var {@in_setlit}InSetLit in [cRed, cBlue] do begin end;
  for var {@in_intlit}InIntLit in [1, 2, 3] do begin end;
  for var {@in_rng}InRng in Rng do begin end;
  for var {@in_strlit}InStrLit in 'abc' do begin end;
end;

end.
