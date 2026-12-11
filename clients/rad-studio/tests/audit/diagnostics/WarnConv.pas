unit WarnConv;

interface

procedure RunConv;

implementation

procedure TakeA(const S: AnsiString); begin end;
procedure TakeU(const S: string); begin end;
procedure TakePA(P: PAnsiChar); begin end;
procedure TakePW(P: PWideChar); begin end;
procedure Chk(V: Boolean); begin end;

procedure Strings;
var
  A: AnsiString;
  U: string;
  W: WideString;
  Sh: ShortString;
  U8: UTF8String;
  R: RawByteString;
  AC: AnsiChar;
  WC: Char;
  PA: PAnsiChar;
  PW: PWideChar;
begin
  A := 'lit'; U := 'lit'; W := 'lit'; Sh := 'lit'; U8 := 'lit'; R := 'lit';
  AC := 'a'; WC := 'w';
  U := {@c1}A; // W1057
  A := {@c2}U; // W1058
  W := {@c3}U; // none
  U := {@c4}W; // none
  W := {@c5}A; // W1057
  A := {@c6}W; // W1058
  Sh := {@c7}U; // W1058
  U := {@c8}Sh; // W1057
  Sh := {@c9}A; // none
  A := {@c10}Sh; // none
  U8 := {@c11}U; // W1057
  U := {@c12}U8; // W1057
  R := {@c13}A; // none
  R := {@c14}U; // W1058
  U := {@c15}R; // W1057
  U := {@c16}AC; // W1057
  A := {@c17}WC; // W1058
  A := {@c18}AC; // none
  U := {@c19}WC; // none
  U := U {@c20}+ A; // W1057
  Chk(U {@c21}= A); // W1057
  Chk(A {@c22}= 'x'); // none
  TakeA({@c23}U); // W1058
  TakeU({@c24}A); // W1057
  A := AnsiString{@c25}(U); // none
  U := string{@c26}(A); // none
  TakePA(PAnsiChar{@c27}(A)); // none
  TakePW(PChar{@c28}(U)); // none
  PA := PAnsiChar{@c29}(U); // W1044
  PW := PWideChar{@c30}(A); // W1044
  U := {@c31}PA; // W1057
  A := {@c32}PW; // W1058
  U := {@c33}PW; // none
  A := {@c34}PA; // none
  Chk(WC {@c35}in ['a', 'b']); // W1050
  Chk(AC {@c36}in ['a', 'b']); // none
  U := Copy{@c37}(A, 1, 2); // W1057
  WC := {@c38}U[1]; // none
  AC := AnsiChar{@c39}(WC); // none
  Writeln(A, U, W, Sh, PA, PW, AC, WC);
end;

procedure Integers;
var
  B: Byte;
  C: Cardinal;
  I: Integer;
  S: ShortInt;
  W: Word;
  U: UInt64;
  L: Int64;
  Sm: 1..10;
begin
  B := 5; C := 5; I := -5; S := 5; W := 5; U := 5; L := 5; Sm := 5;
  Chk(B {@n1}>= 0); // W1022
  Chk(B {@n2}< 0); // W1021
  Chk(C {@n3}>= 0); // W1022
  Chk(B {@n4}> 255); // W1021
  Chk(B {@n5}<= 255); // W1022
  Chk(B {@n6}< 255); // none
  Chk(S {@n7}> 127); // W1021
  Chk(W {@n8}< 65536); // W1022
  Chk(I {@n9}>= 0); // none
  Chk(B {@n10}= 300); // W1021
  Chk(I {@n11}> C); // W1023
  Chk(I {@n12}= C); // W1023
  Chk(C {@n13}> L); // none
  Chk(Sm {@n14}> 10); // none
  Chk(Sm {@n15}>= 1); // none
  L := I {@n16}+ C; // W1024
  I := I {@n17}+ 1; // none
  C := C {@n18}+ 1; // none
  U := U {@n19}+ I; // W1073
  I := {@n20}C; // none
  Writeln(B, C, I, S, W, U, L, Sm);
end;

procedure RunConv;
begin
  Strings;
  Integers;
end;

end.
