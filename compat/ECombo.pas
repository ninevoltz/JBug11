unit ECombo;
{ TEComboBox: the author's helper combo (editable combo that accepts typed
  text) — the original ECombo unit (Tory's extended combo, v1.05) was not in
  the source zip. LCL TComboBox already does everything used here (Items,
  Text, ItemIndex, OnKeyPress, csDropDown); Tory's OnDropUp ("user finished a
  drop-down selection") is remapped onto LCL's OnSelect, which fires at the
  same moment for this use. }
{$mode objfpc}{$H+}
interface

uses
  Classes, SysUtils, StdCtrls;

type
  TEComboBox = class(TComboBox)
  private
    FOnDropUp: TNotifyEvent;
    procedure ComboSelect(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Items;
    property Text;
    property ItemIndex;
    property Style;
    property OnKeyPress;
    property OnChange;
    property OnDropDown;
    property OnDropUp: TNotifyEvent read FOnDropUp write FOnDropUp;
    property OnCloseUp;
    property OnClick;
  end;

implementation

constructor TEComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  inherited OnSelect := @ComboSelect;
end;

procedure TEComboBox.ComboSelect(Sender: TObject);
begin
  if Assigned(FOnDropUp) then FOnDropUp(Self);
end;

end.
