unit HvRtl;

// Hover over RTL declarations and over variables whose inferred type comes
// from the RTL. Needs the RTL sources ("rtl": true). The inferred types were
// printed by a program generated from this unit (truth-infer.js HvRtl.pas).

interface

uses
  {@u_sysutils}System.SysUtils, System.Classes{@u_classes},
  System.Generics.Collections;

type
  [{@at_attr}Volatile]
  TMarked = class(TComponent)
  private
    FList: TList<Integer>;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Touch;
  end;

  TOwnerMap = TDictionary<string, TList<Integer>>;

procedure RunRtl;

implementation

constructor TMarked.Create(AOwner: TComponent);
begin
  {@r_inh_ctor}inherited {@r_inh_create}Create(AOwner);
  FList := TList<Integer>.Create;
end;

destructor TMarked.Destroy;
begin
  FList.Free;
  inherited;
end;

procedure TMarked.Touch;
begin
  var {@r_self}VSelf := {@r_self_use}Self;
  var {@r_name}VName := Name;
  var {@r_owner}VOwner := Owner;
  var {@r_count}VCount := {@r_complist}ComponentCount;
  if VSelf = nil then
    Writeln(VName, VOwner.Name, VCount);
end;

procedure RunRtl;
var
  List: TList<Integer>;
  Strs: TStringList;
  Dict: TDictionary<string, TList<Integer>>;
  ObjList: TObjectList<TMarked>;
  Map: TOwnerMap;
  S: string;
  Guid: TGUID;
  Bytes: TBytes;
begin
  List := TList<Integer>.{@r_list_create}Create;
  Strs := {@r_tstringlist}TStringList.Create;
  Dict := TDictionary<string, TList<Integer>>.Create;
  ObjList := TObjectList<TMarked>.Create;
  Map := nil;
  S := 'x';
  Bytes := [1];
  List.{@r_add}Add(1);
  Strs.{@r_strs_add}Add('a');
  Dict.Add('k', List);
  ObjList.Add(TMarked.Create(nil));
  var {@r_list_item}VItem := List[0];
  var {@r_list_count}VListCount := List.Count;
  var {@r_list_first}VFirst := List.First;
  var {@r_list_arr}VArr := List.ToArray;
  var {@r_strs_item}VStr := Strs[0];
  var {@r_strs_text}VText := Strs.Text;
  var {@r_strs_obj}VObj := Strs.Objects[0];
  var {@r_dict_item}VDictItem := Dict['k'];
  var {@r_dict_count}VDictCount := Dict.Count;
  var {@r_dict_keys}VKeys := Dict.Keys;
  var {@r_obj_item}VMarked := ObjList[0];
  var {@r_inttostr}VIntToStr := IntToStr(1);
  var {@r_format}VFormat := Format('%d', [1]);
  var {@r_strtoint}VStrToInt := StrToInt('1');
  var {@r_now}VNow := Now;
  var {@r_trim}VTrim := S.Trim;
  var {@r_len}VLen := S.Length;
  var {@r_upper}VUpper := UpperCase(S);
  var {@r_bytes}VBytes := TEncoding.UTF8.GetBytes(S);
  var {@r_exc}VExc := Exception.Create('e');
  var {@r_guid}VGuid := TGUID.NewGuid;
  var {@r_fileexists}VExists := FileExists(S);
  var {@r_strlist}VSL := TStringList.Create;
  var {@r_pos}VPos := Pos('a', S);
  var {@r_bytes_len}VBytesLen := Length(Bytes);
  var {@r_bytes_el}VBytesEl := Bytes[0];
  for var {@r_in_list}InList in List do begin end;
  for var {@r_in_strs}InStrs in Strs do begin end;
  for var {@r_in_dict}InDict in Dict do begin end;
  for var {@r_in_keys}InKeys in Dict.Keys do begin end;
  for var {@r_in_values}InValues in Dict.Values do begin end;
  for var {@r_in_objs}InObjs in ObjList do begin end;
  for var {@r_in_bytes}InBytes in Bytes do begin end;
  for var {@r_for_count}ForCount := 0 to List.Count - 1 do begin end;
  Guid := VGuid;
  if (Map = nil) and (Guid.D1 = 0) and VExists then
    S := {@r_sys_copy}System.Copy(S, 1, 1) + {@r_sysutils_q}System.SysUtils.{@r_q_trim}Trim(S);
  {@r_freeandnil}FreeAndNil(VSL);
  VExc.{@r_free}Free;
  Writeln({@r_use_dict}Dict.{@r_dict_trygetvalue}ContainsKey('k'), {@r_maptype}Map = nil);
end;

end.
