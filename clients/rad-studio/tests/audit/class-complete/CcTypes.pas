unit CcTypes;

// Class completion across kinds of type: nested, generic, forward-declared,
// declared in the implementation section, namesakes. A case types a member
// at a marker; the body's qualifier is what dcc accepts for that type.

interface

type
  TForward = class;

  TOuter = class
  public
    type
      TInner = class
      public
        type
          TDeep = class
          public
            {@deep}procedure DeepMiddle;
          end;
      public
        {@inner}procedure InnerMiddle;
      end;
  private
    FInner: TInner;
  public
    {@outer}procedure OuterMiddle;
  end;

  TBox<T> = class
  private
    FValue: T;
  public
    {@box}procedure BoxMiddle;
  end;

  TMap<K, V: class, constructor> = class
  public
    type
      TEntry = record
        Key: K;
        {@entry}procedure EntryMiddle;
      end;
      TNode<N> = class
      public
        {@node}procedure NodeMiddle;
      end;
  public
    {@map}procedure MapMiddle;
  end;

  TDict<K; V: record> = record
    {@dict}procedure DictMiddle;
  end;

  TForward = class
  private
    FNext: TForward;
  public
    {@fwd}procedure FwdMiddle;
  end;

  TTwinA = class
  public
    procedure Jump;
    {@twina}procedure Run;
  end;

  TTwinB = class
  public
    {@twinb}procedure Run;
  end;

  // A plain class and a generic one of the same name are two types.
  TSameName = class
  public
    procedure Shared;
    {@same}procedure PlainMiddle;
  end;

  TSameName<T> = class
  public
    {@samegen}procedure GenMiddle;
  end;

  IDispatched = dispinterface
    ['{6F1E0B5C-3C0A-4B51-9C39-0E6B6B1D5A03}']
    {@disp}property Caption: WideString dispid 1;
    property Count: Integer readonly dispid 2;
  end;

  IShape = interface
    ['{6F1E0B5C-3C0A-4B51-9C39-0E6B6B1D5A01}']
    {@intf}procedure Draw;
  end;

  ILonely = interface
    ['{6F1E0B5C-3C0A-4B51-9C39-0E6B6B1D5A02}']
    {@lonely}procedure Touch;
  end;

  TShape = class(TInterfacedObject, IShape)
  public
    {@shape}procedure Draw;
  end;

procedure Run;

implementation

type
  THidden = class
  public
    {@hidden}procedure HiddenMiddle;
  end;

  TBodiless = class
  public
    Value: Integer;
    {@bodiless}
  end;

procedure Run;
begin
end;

{ TOuter.TInner.TDeep }

procedure TOuter.TInner.TDeep.DeepMiddle;
begin
end;

{ TOuter.TInner }

procedure TOuter.TInner.InnerMiddle;
begin
end;

{ TOuter }

procedure TOuter.OuterMiddle;
begin
  FInner := nil;
end;

{ TBox<T> }

procedure TBox<T>.BoxMiddle;
begin
  FValue := Default(T);
end;

{ TMap<K, V>.TEntry }

procedure TMap<K, V>.TEntry.EntryMiddle;
begin
end;

{ TMap<K, V>.TNode<N> }

procedure TMap<K, V>.TNode<N>.NodeMiddle;
begin
end;

{ TMap<K, V> }

procedure TMap<K, V>.MapMiddle;
begin
end;

{ TDict<K, V> }

procedure TDict<K, V>.DictMiddle;
begin
end;

{ TForward }

procedure TForward.FwdMiddle;
begin
  FNext := nil;
end;

{ TTwinA }

procedure TTwinA.Jump;
begin
end;

procedure TTwinA.Run;
begin
end;

{ TTwinB }

procedure TTwinB.Run;
begin
end;

{ TSameName }

procedure TSameName.PlainMiddle;
begin
end;

procedure TSameName.Shared;
begin
end;

{ TSameName<T> }

procedure TSameName<T>.GenMiddle;
begin
end;

{ TShape }

procedure TShape.Draw;
begin
end;

{ THidden }

procedure THidden.HiddenMiddle;
begin
end;

end.
