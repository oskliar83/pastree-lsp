unit NavRtl;
// What needs the RTL: TObject's members, generics from
// System.Generics.Collections, exceptions, FreeAndNil, built-ins.
interface

uses
  System.SysUtils, {@x_uses_classes}System.Classes, System.Generics.Collections;

type
  {@d_titem}TItem = class
    {@d_item_id}Id: Integer;
  end;

  {@d_towner}TOwner = class
  private
    {@d_fitems}FItems: TObjectList<TItem>;
  public
    constructor {@d_owner_create}Create;
    destructor Destroy; override;
  end;

  {@d_enaverror}ENavError = class(Exception);

function RunRtl: Integer;

implementation

constructor TOwner.Create;
begin
  // TOwner's ancestor is TObject: this is TObject.Create, not TOwner's own.
  inherited {@x_inherited_create}Create;
  FItems := TObjectList<TItem>.{@x_objlist_create}Create(True);
end;

destructor TOwner.Destroy;
begin
  FItems.{@x_free}Free;
  {@x_bare_inherited}inherited;
end;

// Overloads told apart by TObject, which only the RTL declares in full.
function {@d_take_int}Take(A: Integer): Integer; overload;
begin
  Result := 1;
end;

function {@d_take_obj}Take(A: TObject): Integer; overload;
begin
  Result := 2;
end;

function RunRtl: Integer;
var
  LList: TList<Integer>;
  {@d_litem}LItem, {@d_lother}LOther: {@u_titem.var}TItem;
  {@d_lowner}LOwner: TOwner;
  {@d_lstrings}LStrings: {@x_tstringlist}TStringList;
  LText: string;
begin
  LList := TList<Integer>.Create;
  try
    LList.{@x_list_add}Add(1);
    Result := LList.{@x_list_count}Count + {@x_length}Length(LText) + {@x_high}High(Byte);
    {@x_inc}Inc(Result);
  finally
    LList.Free;
  end;
  LItem := {@c_titem.first}TItem.Create;
  LOther := {@c_titem.second}TItem.Create;
  LOwner := {@c_towner.only}TOwner.{@u_owner_create.call}Create;
  LItem.Id := {@u_take_obj.call}Take(LItem) * {@u_take_int.call}Take(1);
  LOwner.FItems.Add(LItem);
  // Through a specialisation the element type is TItem.
  Result := Result + LOwner.FItems[0].{@u_item_id.viaindex}Id + LOwner.FItems.First.{@u_item_id.viafirst}Id;
  try
    raise {@u_enaverror.raise}ENavError.Create('xyz');
  except
    on {@d_exc}E: ENavError do
      Result := Result + Length({@u_exc.use}E.{@x_message}Message);
    on {@d_exc2}E: Exception do
      Result := {@u_exc2.use}E.HelpContext;
  end;
  {@f_towner.free}LOwner.Free;
  FreeAndNil({@f_titem.freeandnil}LOther);
  LStrings := TStringList.Create;
  LStrings.{@x_strings_add}Add('ab');
  LText := LStrings.{@x_strings_prop}Strings[0] + LStrings{@x_bracket}[0] + {@x_inttostr}IntToStr(1);
  Result := Result * 10 + Length(LText);
  {@f_tstringlist.destroy}LStrings.Destroy;
end;

end.
