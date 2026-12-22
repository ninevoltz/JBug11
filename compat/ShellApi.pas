unit ShellApi;
{ Linux stand-in for shell32 ShellExecuteEx as used by ExecUnit. }
{$mode objfpc}{$H+}
interface

const
  SEE_MASK_NOCLOSEPROCESS = $00000040;
  SE_ERR_FNF   = 2;
  SE_ERR_PNF   = 3;
  SE_ERR_ACCESSDENIED = 5;
  SE_ERR_OOM   = 8;
  SE_ERR_DLLNOTFOUND = 32;
  SE_ERR_FAIL  = 31;
  SE_ERR_NOASSOC = 31;

type
  TShellExecuteInfo = record
    cbSize: LongWord;
    fMask: LongWord;
    Wnd: Pointer;
    lpVerb: PChar;
    lpFile: PChar;
    lpParameters: PChar;
    lpDirectory: PChar;
    nShow: Integer;
    hInstApp: Pointer;
    lpIDList: Pointer;
    lpClass: PChar;
    hkeyClass: Pointer;
    dwHotKey: LongWord;
    hProcess: Pointer;
  end;
  PSHELLExecuteInfo = ^TShellExecuteInfo;

const
  SHCNE_ASSOCCHANGED = $08000000;
  SHCNF_IDLIST       = $0000;
  SHCNF_FLUSH        = $0400;

procedure SHChangeNotify(wEventID: LongWord; uFlags: LongWord;
                         dwItem1, dwItem2: Pointer);

function ShellExecuteEx(var lpExecInfo: TShellExecuteInfo): LongBool;

implementation

uses
  SysUtils, Classes, Process;

procedure SHChangeNotify(wEventID: LongWord; uFlags: LongWord;
                         dwItem1, dwItem2: Pointer);
begin
  // no desktop shell notification on Linux
end;

function ShellExecuteEx(var lpExecInfo: TShellExecuteInfo): LongBool;
var
  p : TProcess;
  args : TStringList;
  i : Integer;
begin
  Result := False;
  lpExecInfo.hInstApp := nil;
  if (lpExecInfo.lpFile = nil) or (lpExecInfo.lpFile^ = #0) then Exit;
  p := TProcess.Create(nil);
  try
    // if parameters were supplied, we run lpFile directly; otherwise treat
    // an existing file as something to open with xdg-open
    p.Executable := StrPas(lpExecInfo.lpFile);
    if lpExecInfo.lpParameters <> '' then
    begin
      args := TStringList.Create;
      try
        args.Delimiter := ' ';
        args.StrictDelimiter := True;
        args.DelimitedText := StrPas(lpExecInfo.lpParameters);
        for i := 0 to args.Count - 1 do
          if args[i] <> '' then
            p.Parameters.Add(StringReplace(args[i], '"', '', [rfReplaceAll]));
      finally
        args.Free;
      end;
    end
    else if FileExists(StrPas(lpExecInfo.lpFile)) then
    begin
      p.Parameters.Add(StrPas(lpExecInfo.lpFile));
      p.Executable := 'xdg-open';
    end;
    if lpExecInfo.lpDirectory <> '' then
      p.CurrentDirectory := StrPas(lpExecInfo.lpDirectory);
    p.Execute;                    // detached by default
    lpExecInfo.hProcess := Pointer(PtrInt(p.ProcessID));
    Result := True;
  except
    lpExecInfo.hInstApp := Pointer(SE_ERR_FAIL);
    Result := False;
  end;
  p.Free;
end;

end.
