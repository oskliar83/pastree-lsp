unit ValidLow;

interface

function RunLow: Integer;
function StrLen2(P: PChar): Integer;
procedure FillBytes(var Buf; Count: Integer; Value: Byte);
function ExternalTick: Cardinal; stdcall; external 'kernel32.dll' name 'GetTickCount';
function FormatLike(Fmt: PAnsiChar): Integer; cdecl; varargs; external 'msvcrt.dll' name 'printf';

implementation

type
  PInt = ^Integer;
  PRec = ^TRec;
  TRec = record
    A, B: Integer;
    Next: PRec;
  end;
  TBytes4 = array[0..3] of Byte;

var
  GlobalInt: Integer = 42;
  GlobalAlias: Integer absolute GlobalInt;
  Uninit: array[0..7] of Byte;

function StrLen2(P: PChar): Integer;
begin
  Result := 0;
  if P = nil then
    Exit;
  while P^ <> #0 do
  begin
    Inc(P);
    Inc(Result);
  end;
end;

procedure FillBytes(var Buf; Count: Integer; Value: Byte);
var
  P: PByte;
  I: Integer;
begin
  P := @Buf;
  for I := 0 to Count - 1 do
  begin
    P^ := Value;
    Inc(P);
  end;
end;

{$POINTERMATH ON}
function SumInts(P: PInt; Count: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Inc(Result, P[I]);
  Inc(Result, (P + 1)^);
end;
{$POINTERMATH OFF}

function Overlay(Value: Integer): Byte;
var
  Bytes: TBytes4 absolute Value;
begin
  Result := Bytes[0];
end;

function RunLow: Integer;
var
  Ints: array[0..3] of Integer;
  R: TRec;
  PR: PRec;
  P: Pointer;
  PC: PChar;
  S: string;
  A: AnsiString;
  I64: Int64;
  U64: UInt64;
  C: Cardinal;
  B: Byte;
  W: Word;
  Sh: ShortInt;
  Sg: Single;
  Db: Double;
  Cu: Currency;
  Bl: Boolean;
  LB: LongBool;
  NI: NativeInt;
begin
  Result := GlobalAlias;
  Ints[0] := 1; Ints[1] := 2; Ints[2] := 3; Ints[3] := 4;
  Inc(Result, SumInts(@Ints[0], 4));
  FillBytes(Uninit, SizeOf(Uninit), 1);
  Inc(Result, Uninit[7] + Overlay($0102));
  R.A := 1;
  R.B := 2;
  R.Next := nil;
  PR := @R;
  Inc(Result, PR^.A + PR.B);
  New(PR);
  try
    PR^.A := 5;
    PR.Next := @R;
    Inc(Result, PR.Next.B);
  finally
    Dispose(PR);
  end;
  GetMem(P, 16);
  try
    PInt(P)^ := 9;
    Inc(Result, PInt(P)^);
    Inc(Result, Integer(PByte(NativeUInt(P) + 0)^));
  finally
    FreeMem(P);
  end;
  S := 'hello';
  PC := PChar(S);
  Inc(Result, StrLen2(PC) + Ord(PC[1]) + Ord((PC + 2)^));
  A := AnsiString('ansi');
  Inc(Result, Length(A) + Ord(A[1]));
  I64 := High(Int64);
  U64 := High(UInt64);
  C := High(Cardinal);
  if (I64 > 0) and (U64 > 0) and (C > 0) then
    Inc(Result);
  I64 := Int64(C) * 2;
  Inc(Result, Integer(I64 shr 32));
  B := $FF;
  W := B shl 8 or B;
  Sh := -5;
  Inc(Result, W and $F + Abs(Sh) + (B xor $F0) + B div 16 + B mod 7);
  Sg := 1.5;
  Db := Sg * 2.0E3 + 1 / 3;
  Cu := 12.34;
  Inc(Result, Round(Db) + Trunc(Cu));
  Bl := (Result > 0) xor (Db < 0);
  LB := Bl;
  if LB and not Bl or (Result = 0) then
    Inc(Result);
  NI := SizeOf(Pointer) + SizeOf(NativeInt);
  Inc(Result, NI);
  if Assigned(P) and (@R <> nil) then
    Inc(Result, Integer(ExternalTick and 0));
end;

initialization
  GlobalInt := 43;

finalization
  GlobalInt := 0;

end.
