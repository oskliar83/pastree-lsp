// Included by StructTok.pas, at the end of its implementation section.

function IncUser(AWidget: {@incType}TWidget): {@incEnum}TKind;
begin
  Result := {@incParam}AWidget.Kind;
end;
