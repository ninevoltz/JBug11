unit Unit1;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Buttons;

type
  TBoldColorDialog = class(TForm)
    BitBtn1: TBitBtn;
    BitBtn2: TBitBtn;
    BitBtn3: TBitBtn;
    ColorDialog1: TColorDialog;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  BoldColorDialog: TBoldColorDialog;

implementation

{$R *.lfm}

end.
