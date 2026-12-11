unit HvSizes;

// Types whose SizeOf / InstanceSize the hover card states. Every number a
// scenario expects was printed by an exe dcc built from this unit (Win32 and
// Win64). A marker sits before each type's name.

interface

type
  // ---- records
  {@TRecEmpty}TRecEmpty = record
  end;

  {@TRecMethOnly}TRecMethOnly = record
    procedure Run;
  end;

  {@TRecByteInt}TRecByteInt = record
    B: Byte;
    I: Integer;
  end;

  {@TRecPacked}TRecPacked = packed record
    B: Byte;
    I: Integer;
  end;

  {@TRecByteInt64}TRecByteInt64 = record
    B: Byte;
    Q: Int64;
  end;

  {@TRecByteDouble}TRecByteDouble = record
    B: Byte;
    D: Double;
  end;

  {@TRecTail}TRecTail = record
    I: Integer;
    B: Byte;
  end;

  {@TRecWordByte}TRecWordByte = record
    W: Word;
    B: Byte;
  end;

  {@TRecNested}TRecNested = record
    B: Byte;
    R: TRecByteInt64;
    C: Byte;
  end;

  {@TRecManaged}TRecManaged = record
    S: string;
    B: Byte;
    I: IInterface;
    A: array of Integer;
    V: Variant;
  end;

  {@TRecVariant}TRecVariant = record
    Tag: Byte;
    case Integer of
      0: (I: Integer);
      1: (D: Double);
      2: (B: array[0..2] of Byte);
  end;

  {@TRecVariantTagged}TRecVariantTagged = record
    case Kind: Boolean of
      False: (W: Word);
      True: (Q: Int64; X: Byte);
  end;

  {@TRecExtended}TRecExtended = record
    B: Byte;
    E: Extended;
  end;

  {@TRecPtr}TRecPtr = record
    B: Byte;
    P: Pointer;
  end;

  {@TRecShort}TRecShort = record
    S: string[10];
    W: Word;
  end;

  {@TRecCurr}TRecCurr = record
    B: Byte;
    C: Currency;
  end;

  {@TGuidLike}TGuidLike = record
    D1: Cardinal;
    D2: Word;
    D3: Word;
    D4: array[0..7] of Byte;
  end;

  {@TRecAlign16}TRecAlign16 = record
    B: Byte;
    I: Integer;
  end align 16;

  {@TRecMethodPtr}TRecMethodPtr = record
    B: Byte;
    M: procedure of object;
  end;

{$A1}
  {@TRecA1}TRecA1 = record
    B: Byte;
    Q: Int64;
    W: Word;
  end;
{$A2}
  {@TRecA2}TRecA2 = record
    B: Byte;
    Q: Int64;
    W: Word;
  end;
{$A4}
  {@TRecA4}TRecA4 = record
    B: Byte;
    Q: Int64;
    W: Word;
  end;
{$A8}
  {@TRecA8}TRecA8 = record
    B: Byte;
    Q: Int64;
    W: Word;
  end;

  // ---- static arrays
  {@TArr10Int}TArr10Int = array[0..9] of Integer;
  {@TArrNeg}TArrNeg = array[-5..5] of Word;
  {@TArr2D}TArr2D = array[1..3, 1..4] of Byte;
  {@TArrRec}TArrRec = array[0..2] of TRecByteInt64;
  {@TArrBool}TArrBool = array[Boolean] of Integer;
  {@TArrChar}TArrChar = array[AnsiChar] of Byte;
  {@TArrPackedRec}TArrPackedRec = array[0..2] of TRecPacked;
  {@TDynArr}TDynArr = array of Int64;

  // ---- enums
  {@TEnum3}TEnum3 = (eA, eB, eC);
  {@TEnumAssigned}TEnumAssigned = (xOne = 1, xFive = 5, xSix, xThousand = 1000);
  {@TEnumNeg}TEnumNeg = (nMinus = -1, nZero, nPlus);
  {@TEnumBig}TEnumBig = (
    b000, b001, b002, b003, b004, b005, b006, b007, b008, b009,
    b010, b011, b012, b013, b014, b015, b016, b017, b018, b019,
    b020, b021, b022, b023, b024, b025, b026, b027, b028, b029,
    b030, b031, b032, b033, b034, b035, b036, b037, b038, b039,
    b040, b041, b042, b043, b044, b045, b046, b047, b048, b049,
    b050, b051, b052, b053, b054, b055, b056, b057, b058, b059,
    b060, b061, b062, b063, b064, b065, b066, b067, b068, b069,
    b070, b071, b072, b073, b074, b075, b076, b077, b078, b079,
    b080, b081, b082, b083, b084, b085, b086, b087, b088, b089,
    b090, b091, b092, b093, b094, b095, b096, b097, b098, b099,
    b100, b101, b102, b103, b104, b105, b106, b107, b108, b109,
    b110, b111, b112, b113, b114, b115, b116, b117, b118, b119,
    b120, b121, b122, b123, b124, b125, b126, b127, b128, b129,
    b130, b131, b132, b133, b134, b135, b136, b137, b138, b139,
    b140, b141, b142, b143, b144, b145, b146, b147, b148, b149,
    b150, b151, b152, b153, b154, b155, b156, b157, b158, b159,
    b160, b161, b162, b163, b164, b165, b166, b167, b168, b169,
    b170, b171, b172, b173, b174, b175, b176, b177, b178, b179,
    b180, b181, b182, b183, b184, b185, b186, b187, b188, b189,
    b190, b191, b192, b193, b194, b195, b196, b197, b198, b199,
    b200, b201, b202, b203, b204, b205, b206, b207, b208, b209,
    b210, b211, b212, b213, b214, b215, b216, b217, b218, b219,
    b220, b221, b222, b223, b224, b225, b226, b227, b228, b229,
    b230, b231, b232, b233, b234, b235, b236, b237, b238, b239,
    b240, b241, b242, b243, b244, b245, b246, b247, b248, b249,
    b250, b251, b252, b253, b254, b255, b256, b257, b258, b259);
{$Z4}
  {@TEnumZ4}TEnumZ4 = (zA, zB);
{$Z2}
  {@TEnumZ2}TEnumZ2 = (yA, yB);
{$Z1}
  {@TEnumZ1}TEnumZ1 = (wA, wB);

  // ---- subranges
  {@TSubByte}TSubByte = 0..255;
  {@TSubShort}TSubShort = -128..127;
  {@TSubWord}TSubWord = 0..256;
  {@TSubSmall}TSubSmall = -129..0;
  {@TSubLong}TSubLong = 0..65536;
  {@TSubCard}TSubCard = 0..4294967295;
  {@TSubInt64}TSubInt64 = 0..4294967296;
  {@TSubEnum}TSubEnum = eB..eC;
  {@TSubChar}TSubChar = 'a'..'z';
  {@TSubAssigned}TSubAssigned = xFive..xThousand;

  // ---- sets
  {@TSet3}TSet3 = set of TEnum3;
  {@TSet8}TSet8 = set of 0..7;
  {@TSet9}TSet9 = set of 0..8;
  {@TSet16}TSet16 = set of 0..15;
  {@TSet17}TSet17 = set of 0..16;
  {@TSet24}TSet24 = set of 0..23;
  {@TSet25}TSet25 = set of 0..24;
  {@TSet32}TSet32 = set of 0..31;
  {@TSet33}TSet33 = set of 0..32;
  {@TSet64}TSet64 = set of 0..63;
  {@TSet65}TSet65 = set of 0..64;
  {@TSetByte}TSetByte = set of Byte;
  {@TSetChar}TSetChar = set of AnsiChar;
  {@TSetHigh}TSetHigh = set of 100..103;
  {@TSet7to9}TSet7to9 = set of 7..9;
  {@TSet250}TSet250 = set of 250..255;
  {@TSet15to16}TSet15to16 = set of 15..16;
  {@TSet31to32}TSet31to32 = set of 31..32;
  {@TSet8to31}TSet8to31 = set of 8..31;
  {@TSetAssigned}TSetAssigned = set of xOne..xSix;
  {@TSetBool}TSetBool = set of Boolean;
  {@TSetSubEnum}TSetSubEnum = set of TSubEnum;

  // ---- pointers, strings, simple aliases
  {@PRecEmpty}PRecEmpty = ^TRecEmpty;
  {@TShort10}TShort10 = string[10];
  {@TShort255}TShort255 = string[255];
  {@TMyShortString}TMyShortString = ShortString;
  {@TMyString}TMyString = string;
  {@TMyAnsi}TMyAnsi = AnsiString;
  {@TMyWide}TMyWide = WideString;
  {@TMyInt64}TMyInt64 = Int64;
  {@TMyExtended}TMyExtended = Extended;
  {@TMyVariant}TMyVariant = Variant;
  {@TMyOleVariant}TMyOleVariant = OleVariant;
  {@TMyCurrency}TMyCurrency = Currency;
  {@TMyComp}TMyComp = Comp;
  {@TMyReal}TMyReal = Real;
  {@TMySingle}TMySingle = Single;
  {@TMyNativeInt}TMyNativeInt = NativeInt;
  {@TMyByteBool}TMyByteBool = ByteBool;
  {@TMyWordBool}TMyWordBool = WordBool;
  {@TMyLongBool}TMyLongBool = LongBool;
  {@TMyBoolean}TMyBoolean = Boolean;
  {@TMyChar}TMyChar = Char;
  {@TMyAnsiChar}TMyAnsiChar = AnsiChar;
  {@TMyPChar}TMyPChar = PChar;
  {@TDistinctInt}TDistinctInt = type Integer;
  {@TMyTextFile}TMyTextFile = TextFile;
  {@TMyFile}TMyFile = file of Integer;

  // ---- procedural types
  {@TProc}TProc = procedure(A: Integer);
  {@TFunc}TFunc = function: Integer;
  {@TMeth}TMeth = procedure(A: Integer) of object;
  {@TRefProc}TRefProc = reference to procedure(A: Integer);

  // ---- interfaces and classes
  {@IPlain}IPlain = interface
    procedure Run;
  end;

  {@IOther}IOther = interface
    ['{6E3B3C7A-0B7D-4A5B-9C4E-2F5E1D0A7B11}']
    procedure Stop;
  end;

  {@TEmptyClass}TEmptyClass = class
  end;

  {@TOneByte}TOneByte = class
    B: Byte;
  end;

  {@TByteInt64}TByteInt64 = class
    B: Byte;
    Q: Int64;
  end;

  {@TDerived}TDerived = class(TOneByte)
    C: Byte;
    I: Integer;
  end;

  {@TDerived2}TDerived2 = class(TDerived)
    D: Double;
    S: string;
  end;

  {@TWithIntf}TWithIntf = class(TInterfacedObject, IPlain)
    B: Byte;
    procedure Run;
  end;

  {@TWithTwoIntf}TWithTwoIntf = class(TInterfacedObject, IPlain, IOther)
    B: Byte;
    procedure Run;
    procedure Stop;
  end;

  {@TIntfChild}TIntfChild = class(TWithIntf, IOther)
    W: Word;
    procedure Stop;
  end;

  {@TWithClassVar}TWithClassVar = class
    class var Count: Int64;
    var B: Byte;
    class procedure Reset; static;
  end;

  {@TWithRec}TWithRec = class
    B: Byte;
    R: TRecByteInt64;
    E: Extended;
  end;

  {@TWithVirtual}TWithVirtual = class
    W: Word;
    procedure Run; virtual;
  end;

  {@TPackedFields}TPackedFields = class
    A: Byte;
    B: Word;
    C: Byte;
    D: Int64;
    E: Byte;
  end;

  {@TClassRef}TClassRef = class of TEmptyClass;

  {@TOldObject}TOldObject = object
    B: Byte;
    I: Integer;
  end;

  // ---- generics
  {@TGenRec}TGenRec<T> = record
    B: Byte;
    Value: T;
  end;

  {@TGenFixed}TGenFixed<T> = record
    I: Integer;
    P: ^T;
  end;

  {@TGenClass}TGenClass<T> = class
    B: Byte;
    Value: T;
  end;

  {@TGenClassPtr}TGenClassPtr<T: class> = class
    B: Byte;
    Value: T;
  end;

  {@TGenInt}TGenInt = TGenRec<Integer>;
  {@TGenI64}TGenI64 = TGenRec<Int64>;
  {@TGenClsByte}TGenClsByte = TGenClass<Byte>;
  {@TGenClsI64}TGenClsI64 = TGenClass<Int64>;

var
  VRec: {@useRec}TRecByteInt64;
  VInt: {@useInteger}Integer;
  VGen: {@useGen}TGenRec<Int64>;
  VObj: {@useCls}TDerived2;

implementation

procedure TRecMethOnly.Run;
begin
end;

procedure TWithIntf.Run;
begin
end;

procedure TWithTwoIntf.Run;
begin
end;

procedure TWithTwoIntf.Stop;
begin
end;

procedure TIntfChild.Stop;
begin
end;

class procedure TWithClassVar.Reset;
begin
  Count := 0;
end;

procedure TWithVirtual.Run;
begin
end;

end.
