unit NavMeth;
// Methods: virtual chains, inherited, interfaces, resolution clauses,
// delegation, properties, helpers, operators.
interface

type
  {@d_ispeak}ISpeak = interface
    ['{6A0F2F0E-6B5D-4C55-9C0B-3B8B7B8E5A01}']
    function {@d_ispeak_say}Say: Integer;
    function {@d_ispeak_other}Other: Integer;
  end;

  TAnimal = class(TInterfacedObject)
  private
    {@d_fname}FName: Integer;
    function {@d_getitem}GetItem(AIndex: Integer): Integer;
    procedure {@d_setname}SetName(AValue: Integer);
  public
    constructor {@d_animal_create}Create(AName: Integer);
    destructor {@d_animal_destroy}Destroy; override;
    function {@d_animal_sound}Sound: Integer; virtual;
    function {@d_animal_legs}Legs: Integer; virtual;
    class function {@d_animal_kind}Kind: Integer; virtual;
    property {@d_prop_name}Name: Integer read {@u_fname.propread}FName write {@u_setname.propwrite}SetName;
    property {@d_prop_items}Items[AIndex: Integer]: Integer read {@u_getitem.propread}GetItem; default;
  end;

  TDog = class(TAnimal, ISpeak)
  public
    function {@d_dog_sound}Sound: Integer; override;
    function {@d_dog_legs}Legs: Integer; override;
    function {@d_dog_say}Say: Integer;
    function {@d_dog_bark}Bark: Integer;
    // The interface's Other is satisfied by Bark.
    function ISpeak.{@u_ispeak_other.clause}Other = {@u_dog_bark.clause}Bark;
  end;

  TPuppy = class(TDog)
  public
    function {@d_puppy_sound}Sound: Integer; override;
    class function {@d_puppy_kind}Kind: Integer; override;
  end;

  // Delegation: ISpeak comes from the FSpeaker field.
  TRobot = class(TInterfacedObject, ISpeak)
  private
    {@d_fspeaker}FSpeaker: ISpeak;
  public
    constructor {@d_robot_create}Create;
    property {@d_prop_speaker}Speaker: ISpeak read {@u_fspeaker.propread}FSpeaker implements {@u_ispeak.implements}ISpeak;
  end;

  // No constructor of its own: TPlain.Create is TObject's.
  {@d_tplain}TPlain = class
    {@d_plain_tag}Tag: Integer;
  end;

  TAnimalHelper = class helper for TAnimal
    function {@d_helper_legs}Legs: Integer;
    function {@d_helper_extra}Extra: Integer;
  end;

  TIntHelper = record helper for Integer
    function {@d_int_twice}Twice: Integer;
  end;

  {@d_tvec}TVec = record
    {@d_vec_x}X: Integer;
    class operator {@d_vec_add}Add(const A, B: TVec): TVec;
    class operator {@d_vec_implicit}Implicit(A: Integer): TVec;
    class operator {@d_vec_equal}Equal(const A, B: TVec): Boolean;
  end;

function RunMeth: Int64;

implementation

constructor TAnimal.{@i_animal_create}Create(AName: Integer);
begin
  {@b_animal_create}inherited {@x_tobject_create_inherited}Create;
  FName := AName;
end;

destructor TAnimal.{@i_animal_destroy}Destroy;
begin
  {@b_animal_destroy}FName := 0;
  {@x_tobject_destroy_bareinherited}inherited;
end;

function TAnimal.GetItem(AIndex: Integer): Integer;
begin
  Result := AIndex * 2;
end;

procedure TAnimal.SetName(AValue: Integer);
begin
  FName := AValue;
end;

function TAnimal.{@i_animal_sound}Sound: Integer;
begin
  {@b_animal_sound}Result := 1;
end;

function TAnimal.Legs: Integer;
begin
  Result := 4;
end;

class function TAnimal.{@i_animal_kind}Kind: Integer;
begin
  {@b_animal_kind}Result := 1;
end;

function TDog.{@i_dog_sound}Sound: Integer;
begin
  {@b_dog_sound}Result := {@u_animal_sound.bareinherited}inherited + 1;
end;

function TDog.Legs: Integer;
begin
  // The helper for TAnimal hides TAnimal.Legs here too: dcc binds this
  // `inherited Legs` to the helper (TDog.Legs answers 109, not 14).
  Result := inherited {@u_helper_legs.inherited}Legs + 10;
end;

function TDog.Say: Integer;
begin
  Result := 7;
end;

function TDog.Bark: Integer;
begin
  Result := 8;
end;

function TPuppy.Sound: Integer;
begin
  // The nearest ancestor implementation: TDog's.
  Result := inherited {@u_dog_sound.inherited}Sound + 1;
end;

class function TPuppy.Kind: Integer;
begin
  Result := 3;
end;

constructor TRobot.Create;
begin
  inherited Create;
  FSpeaker := TDog.Create(1);
end;

function TAnimalHelper.Legs: Integer;
begin
  Result := 99;
end;

function TAnimalHelper.Extra: Integer;
begin
  // Inside a helper a bare name is a member of the helped class.
  Result := {@u_fname.inhelper}FName + {@u_animal_sound.inhelper}Sound;
end;

function TIntHelper.Twice: Integer;
begin
  Result := {@x_self_inthelper}Self * 2;
end;

class operator TVec.{@i_vec_add}Add(const A, B: TVec): TVec;
begin
  {@b_vec_add}Result.X := A.X + B.X;
end;

class operator TVec.Implicit(A: Integer): TVec;
begin
  Result.X := A;
end;

class operator TVec.Equal(const A, B: TVec): Boolean;
begin
  Result := A.X = B.X;
end;

function RunMeth: Int64;
var
  {@d_local_lanimal}LAnimal: TAnimal;
  LDog: TDog;
  LSpeak: ISpeak;
  LPlain: TPlain;
  LVecA, LVecB: TVec;
  LInt: Integer;
begin
  // TPuppy has no Create: the constructor is TAnimal's.
  LDog := TPuppy.{@u_animal_create.viadescendant}Create(5);
  LAnimal := LDog;
  // Statically TAnimal.Sound (TPuppy's runs: 3).
  Result := LAnimal.{@u_animal_sound.viabase}Sound;
  // Statically TDog.Sound.
  Result := Result * 10 + LDog.{@u_dog_sound.viadog}Sound;
  // A helper's member hides the class's own: 99, not 14.
  Result := Result * 100 + LAnimal.{@u_helper_legs.call}Legs;
  Result := Result * 10 + LAnimal.{@u_helper_extra.call}Extra;
  // The property, its backing field through it, the default array property.
  LAnimal.{@u_prop_name.write}Name := 2;
  Result := Result * 10 + LAnimal.{@u_prop_name.read}Name;
  Result := Result * 10 + {@u_local_lanimal.index}LAnimal{@x_bracket}[3] + LAnimal.{@u_prop_items.named}Items[1] - 2;
  // Class methods, through the class and through an instance.
  Result := Result * 10 + TPuppy.{@u_puppy_kind.viaclass}Kind + TAnimal.{@u_animal_kind.viaclass}Kind - 1;
  // The interface: a call through it is the interface's method.
  LSpeak := TRobot.{@u_robot_create.call}Create;
  Result := Result * 10 + LSpeak.{@u_ispeak_say.call}Say;
  Result := Result * 10 + LSpeak.{@u_ispeak_other.call}Other;
  LSpeak := nil;
  LPlain := {@u_tplain.ctor}TPlain.{@x_tobject_create_viaplain}Create;
  LPlain.{@u_plain_tag.write}Tag := 1;
  LPlain.{@x_tobject_free_call}Free;
  // Operators and the record helper of an intrinsic type.
  LVecA := 4;
  LVecB.X := 5;
  LVecA := LVecA {@x_plus}+ LVecB;
  if LVecA {@x_eq}= LVecB then
    Result := -1;
  LInt := 3;
  Result := Result * 100 + LVecA.{@u_vec_x.read}X + LInt.{@u_int_twice.call}Twice;
  LDog.{@u_animal_destroy.viadog}Destroy;
end;

end.
