unit CcTabs;

// Class completion and the indent in force: TTabbed is indented with tabs,
// TWide with four spaces per level. New members take their neighbours' indent.

interface

type
	TTabbed = class
	private
		FOne: Integer;
		function GetOne: Integer;
	public
		{@tab}property One: Integer read GetOne;
	end;

    TWide = class
    private
        FOne: Integer;
        function GetOne: Integer;
    public
        {@wide}property One: Integer read GetOne;
    end;

implementation

{ TTabbed }

function TTabbed.GetOne: Integer;
begin
	Result := FOne;
end;

{ TWide }

function TWide.GetOne: Integer;
begin
    Result := FOne;
end;

end.
