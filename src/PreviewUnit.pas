unit PreviewUnit;

interface

uses Windows, SysUtils, Classes, Graphics, Forms, Controls, StdCtrls, 
  Buttons, ExtCtrls, Registry, TypeDefs;

type
  TPreviewForm = class(TForm)
    BitBtn1: TBitBtn;
    Memo1: TMemo;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  PreviewForm : TPreviewForm;

implementation

{$R *.lfm}

end.


