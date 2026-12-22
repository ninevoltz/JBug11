unit ClearUnit;

interface

uses Forms, ComCtrls, Graphics, TypeDefs;

procedure ClearOutputWindow;
procedure ClearHistoryWindow;
procedure ClearTerminalWindows;
procedure ClearAllWindows;

implementation

uses Main,CmdUnit,TermUnit;

procedure ClearOutputWindow;
begin
  with MainForm.OWEdit do
  begin
    Clear;
    DefAttributes.Color := clBlack;
  end;
end; // procedure ClearOutputWindow

procedure ClearHistoryWindow;
begin
  MainForm.CHEdit.Clear;
end; // ClearHistoryWindow;

procedure ClearTerminalWindows;
begin
  with TermForm do
  begin
    if visible
    then begin
      AsciiEdit.Clear;
      AsciiEdit.DefAttributes.Color := clBlack;
      HexEdit.Clear;
      HexEdit.DefAttributes.Color := clBlack;
    end;
  end;
end; // procedure ClearTerminalWindows

procedure ClearAllWindows;
begin
  ClearOutputWindow;
  ClearHistoryWindow;
  ClearTerminalWindows;
end; // procedure ClearAllWindows

end.
