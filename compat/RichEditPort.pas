unit RichEditPort;
{ Port bridge for the single TRichEdit on the main form (Output Window) plus
  Win32 edit-control message helpers (EM_LINEFROMCHAR / EM_LINEINDEX /
  EM_CHARFROMPOS) that MacroUnit and Main used via SendMessage.

  V1 behaviour: the Output Window is a plain TMemo; SelAttributes colours are
  accepted and dropped (no per-line colouring without RichMemo), DefAttributes
  maps to the control font so the 8/10/12pt menu still works globally. }
{$mode objfpc}{$H+}
interface

uses
  Classes, SysUtils, Graphics, Controls, StdCtrls, Forms, LCLType, Math;

type
  TEditAttrProxy = class;

  { paragraph formatting stand-in: stores tab stops, never rendered }
  TParaObj = class(TPersistent)
  private
    FTabs : array[0..31] of Integer;
    FTabCount : Integer;
    function get_tab(Index: Integer): Integer;
    procedure write_tab(Index: Integer; const V: Integer);
  published
    property TabCount: Integer read FTabCount write FTabCount;
  public
    property Tab[Index: Integer]: Integer read get_tab write write_tab;
  end;

  TRichEdit = class(TMemo)
  private
    FSelAttr : TEditAttrProxy;
    FDefAttr : TEditAttrProxy;
    FPara    : TParaObj;
    FHideScrollBars: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ClearUndo; // no-op: plain-memo backend has no undo ring
  published
    property Paragraph: TParaObj read FPara;
  published
    property HideScrollBars: Boolean read FHideScrollBars write FHideScrollBars;
    property SelAttributes: TEditAttrProxy read FSelAttr;
    property DefAttributes: TEditAttrProxy read FDefAttr;
  end;

  TEditAttrProxy = class(TPersistent)
  private
    FOwner : TRichEdit;
    FColor : TColor;
    procedure SetColor(const V: TColor);
    function  GetColor: TColor;
    procedure SetSize(const V: LongInt);
    function  GetSize: LongInt;
    procedure SetName(const V: string);
    function  GetName: string;
  public
    constructor CreateOwner(AOwner: TRichEdit);
  private
    function get_style: TFontStyles;
    procedure set_style(const V: TFontStyles);
  published
    property Color: TColor read GetColor write SetColor;
    property Size: LongInt read GetSize write SetSize;
    property Name: string read GetName write SetName;
    property Style: TFontStyles read get_style write set_style;
  end;

{ Win32 edit-message replacements for TMemo-based call sites }
function LineFromChar(Memo: TCustomMemo; CharIndex: Integer): Integer;
function LineIndexOf(Memo: TCustomMemo; Row: Integer): Integer;
function CharIndexByPos(Memo: TCustomMemo; X, Y: Integer): Integer;

implementation

{ TParaObj }

function TParaObj.get_tab(Index: Integer): Integer;
begin
  if (Index >= 0) and (Index <= 31) then Result := FTabs[Index]
                                    else Result := 0;
end;

procedure TParaObj.write_tab(Index: Integer; const V: Integer);
begin
  if (Index >= 0) and (Index <= 31) then FTabs[Index] := V;
end;

{ TEditAttrProxy }

constructor TEditAttrProxy.CreateOwner(AOwner: TRichEdit);
begin
  inherited Create;
  FOwner := AOwner;
  FColor := clBlack;
end;

procedure TEditAttrProxy.SetColor(const V: TColor);
begin
  FColor := V;   // accepted, not rendered in the TMemo-backed V1
end;

function TEditAttrProxy.GetColor: TColor;
begin
  if FOwner <> nil then Result := FOwner.Font.Color
                   else Result := FColor;
end;

procedure TEditAttrProxy.SetSize(const V: LongInt);
begin
  if FOwner <> nil then FOwner.Font.Size := V;
end;

function TEditAttrProxy.GetSize: LongInt;
begin
  if FOwner <> nil then Result := FOwner.Font.Size
                   else Result := 0;
end;

procedure TEditAttrProxy.SetName(const V: string);
begin
  if FOwner <> nil then FOwner.Font.Name := V;
end;

function TEditAttrProxy.GetName: string;
begin
  if FOwner <> nil then Result := FOwner.Font.Name
                   else Result := '';
end;

function TEditAttrProxy.get_style: TFontStyles;
begin
  if FOwner <> nil then Result := FOwner.Font.Style
                   else Result := [];
end;

procedure TEditAttrProxy.set_style(const V: TFontStyles);
begin
  if FOwner <> nil then FOwner.Font.Style := V;
end;

{ TRichEdit }

constructor TRichEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSelAttr := TEditAttrProxy.CreateOwner(Self);
  FDefAttr := TEditAttrProxy.CreateOwner(Self);
  FPara := TParaObj.Create;
end;

procedure TRichEdit.ClearUndo;
begin
  // no-op
end;

destructor TRichEdit.Destroy;
begin
  FSelAttr.Free;
  FDefAttr.Free;
  FPara.Free;
  inherited Destroy;
end;

{ edit-message helpers }

function LineFromChar(Memo: TCustomMemo; CharIndex: Integer): Integer;
var
  i, acc : Integer;
begin
  Result := 0;
  if Memo = nil then Exit;
  acc := 0;
  for i := 0 to Memo.Lines.Count - 1 do
  begin
    if CharIndex <= acc + Length(Memo.Lines[i]) then Exit(i);
    acc := acc + Length(Memo.Lines[i]) + 1;   // +1 for the line break
  end;
  Result := Max(0, Memo.Lines.Count - 1);
end;

function LineIndexOf(Memo: TCustomMemo; Row: Integer): Integer;
var
  i : Integer;
begin
  Result := 0;
  if Memo = nil then Exit;
  if Row >= Memo.Lines.Count then
    Row := Memo.Lines.Count - 1;
  for i := 0 to Row - 1 do
    Inc(Result, Length(Memo.Lines[i]) + 1);
  if Row < 0 then Result := 0;
end;

function CharIndexByPos(Memo: TCustomMemo; X, Y: Integer): Integer;
var
  row, col, i : Integer;
  lineH : Integer;
  chW : Double;
  bmp : TBitmap;
begin
  Result := 0;
  if Memo = nil then Exit;
  bmp := TBitmap.Create;
  try
    bmp.Canvas.Font.Assign(Memo.Font);
    lineH := bmp.Canvas.TextHeight('W');
    chW   := bmp.Canvas.TextWidth('W');
  finally
    bmp.Free;
  end;
  if lineH <= 0 then lineH := 1;
  if chW <= 0 then chW := 1;
  row := Trunc(Y / lineH);
  if row < 0 then row := 0;
  if row >= Memo.Lines.Count then row := Memo.Lines.Count - 1;
  col := Round(X / chW);
  if col < 0 then col := 0;
  if col > Length(Memo.Lines[row]) then col := Length(Memo.Lines[row]);
  Result := LineIndexOf(Memo, row) + col;
end;

initialization
  RegisterClass(TRichEdit);

finalization
  UnRegisterClass(TRichEdit);

end.
