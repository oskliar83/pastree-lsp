unit DemoClassCompleteSemi;

{
  Fixture for LspClientSmoke 5g: the ONE repair class completion makes to a
  buffer it cannot parse. `property XX: Integer` has no terminating `;` yet -
  the shape the key is pressed on - and an unterminated property swallows the
  rest of the class, so generating from that tree produces nonsense. The `;`
  is written as an edit, the file is parsed again, and only the clean tree is
  used.
}

interface

type
  TSemi = class
  private
    FA: Integer;
  public
    procedure Done;
    property XX: Integer
  end;

  { The same shape, but the bare property is the LAST member of its section.
    The specifiers and the semicolon land at ONE position, and their order is
    the test (an unstable sort wrote `procedure SetYY(const Value: Integer);
    read GetYY write SetYY;` on a live run, 2026-08-23); the new members go
    above the property, since a field below one is E2169. }
  TLast = class
  private
    FB: Integer;
    property YY: Integer
  end;

implementation

procedure TSemi.Done;
begin
end;

end.
