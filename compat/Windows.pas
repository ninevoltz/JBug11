unit Windows;
{ Linux compatibility shim standing in for the Delphi Windows unit.
  Deliberately named 'Windows' so the ported units' uses clauses are unchanged.
  Re-exports LCL types and the handful of constants JBug11 references. }
{$mode objfpc}{$H+}
interface

uses
  Classes, SysUtils, Messages, LCLType, LCLIntf, Graphics, Forms;

const
  CSIDL_PERSONAL = 5;
  CSIDL_APPDATA  = 26;

  SW_SHOWNORMAL = 1;
  SW_SHOW       = 5;
  SW_SHOWMINIMIZED = 2;
  SW_SHOWMAXIMIZED = 3;

  MB_OK              = 0;
  MB_OKCANCEL        = 1;
  MB_YESNO           = 4;
  MB_ICONINFORMATION = $40;
  MB_ICONWARNING     = $30;
  MB_ICONERROR       = $10;

  VK_ESCAPE  = $1B;
  VK_RETURN  = $0D;
  VK_BACK    = $08;
  VK_UP      = $26;
  VK_DOWN    = $28;
  VK_LEFT    = $25;
  VK_RIGHT   = $27;
  VK_TAB     = $09;
  VK_DELETE  = $2E;
  VK_INSERT  = $2D;
  VK_PRIOR   = $21;
  VK_NEXT    = $22;
  VK_HOME    = $24;
  VK_END     = $23;

type
  PItemIDList = Pointer;
  HINST = LongWord;
  HMODULE = LongWord;
  HFONT = LCLType.HFONT;
  TExecInfo = record end;

type
  VS_FIXEDFILEINFO = record
    dwSignature: LongWord;
    dwStrucVersion: LongWord;
    dwFileVersionMS: LongWord;
    dwFileVersionLS: LongWord;
    dwProductVersionMS: LongWord;
    dwProductVersionLS: LongWord;
    dwFileFlagsMask: LongWord;
    dwFileFlags: LongWord;
    dwFileOS: LongWord;
    dwFileType: LongWord;
    dwFileSubtype: LongWord;
    dwFileDateMS: LongWord;
    dwFileDateLS: LongWord;
  end;
  PVSFixedFileInfo = ^VS_FIXEDFILEINFO;

{ Version-info stand-ins: report JBug11 5.23 so the About box is truthful
  without a Win32 resource manager. }
function GetFileVersionInfoSize(lpszFilename: PChar; out lpdwHandle: LongWord): LongWord; stdcall; overload;
function GetFileVersionInfo(lpszFilename: PChar; hFile: LongWord;
                            dwHandleLen: LongWord; pvBuffer: Pointer): LongBool; stdcall;
function VerQueryValue(pBlock: Pointer; lpSubBlock: PChar;
                       var lplpBuffer: Pointer; var len: LongWord): LongBool; stdcall;
function HiWord(Value: LongWord): Word; inline;
function LoWord(Value: LongWord): Word; inline;
function GetLastError: LongWord;

const
  GWL_STYLE    = -16;
  GWL_EXSTYLE  = -20;
  WS_EX_STATICEDGE = $00020000;
  DT_EDITCONTROL   = $00002000;

function GetWindowLong(hWnd: PtrInt; nIndex: LongInt): LongInt;
procedure SetWindowLong(hWnd: PtrInt; nIndex: LongInt; dwNewLong: LongInt);

function VerLanguageName(wLang: LongWord; szLang: PChar; nSize: LongWord): LongWord; stdcall;

{ ShellExecuteEx stand-in: JBug only uses it to launch files/programs
  (help viewer, external exec command). Defined here so ExecUnit can keep
  compiling; ExecUnit is patched to call this on Linux. }
function WinShellExecuteOpen(const FileName, Params, Directory: string): Boolean;

implementation

uses
  Process, StrUtils;

function GetFileVersionInfoSize(lpszFilename: PChar; out lpdwHandle: LongWord): LongWord; stdcall;
begin
  lpdwHandle := 0;
  Result := SizeOf(VS_FIXEDFILEINFO);
end;

function GetFileVersionInfo(lpszFilename: PChar; hFile: LongWord;
                            dwHandleLen: LongWord; pvBuffer: Pointer): LongBool; stdcall;
var
  ffi : PVSFixedFileInfo absolute pvBuffer;
begin
  Result := (pvBuffer <> nil) and (dwHandleLen >= SizeOf(VS_FIXEDFILEINFO));
  if Result then
  begin
    FillChar(pvBuffer^, SizeOf(VS_FIXEDFILEINFO), 0);
    ffi^.dwSignature     := $FEEF04BD;
    ffi^.dwStrucVersion  := $00010000;
    ffi^.dwFileVersionMS := (5 shl 16) or 23;   // JBug11 5.23
    ffi^.dwFileVersionLS := 0;
    ffi^.dwProductVersionMS := (5 shl 16) or 23;
  end;
end;

function VerQueryValue(pBlock: Pointer; lpSubBlock: PChar;
                       var lplpBuffer: Pointer; var len: LongWord): LongBool; stdcall;
begin
  if (pBlock <> nil) and (lpSubBlock <> nil) and (lpSubBlock^ = '\')
     and (lpSubBlock[1] = #0) then
  begin
    lplpBuffer := pBlock;
    len := SizeOf(VS_FIXEDFILEINFO);
    Result := True;
  end
  else
  begin
    lplpBuffer := nil;
    len := 0;
    Result := False;
  end;
end;

function HiWord(Value: LongWord): Word; inline;
begin
  Result := Word(Value shr 16);
end;

function LoWord(Value: LongWord): Word; inline;
begin
  Result := Word(Value and $FFFF);
end;

function GetLastError: LongWord;
begin
  Result := 0;
end;

function GetWindowLong(hWnd: PtrInt; nIndex: LongInt): LongInt;
begin
  Result := 0;   // extended styles are meaningless in LCL
end;

procedure SetWindowLong(hWnd: PtrInt; nIndex: LongInt; dwNewLong: LongInt);
begin
  // no-op
end;

function VerLanguageName(wLang: LongWord; szLang: PChar; nSize: LongWord): LongWord; stdcall;
const
  S = 'English';
begin
  if (szLang <> nil) and (nSize > Length(S)) then
  begin
    StrCopy(szLang, S);
    Result := Length(S);
  end
  else Result := 0;
end;

function WinShellExecuteOpen(const FileName, Params, Directory: string): Boolean;
var
  p : TProcess;
  i : Integer;
begin
  Result := False;
  try
    p := TProcess.Create(nil);
    try
      if FileExists(Directory) then
      begin
        // open documents via the desktop default handler
        p.Executable := 'xdg-open';
        p.Parameters.Add(FileName);
      end
      else
      begin
        p.Executable := FileName;
        if Params <> '' then
        begin
          for i := 1 to WordCount(Params, [' ']) do
            p.Parameters.Add(ExtractWord(i, Params, [' ']));
        end;
      end;
      if Directory <> '' then p.CurrentDirectory := Directory;
      p.Execute;   // no poWaitOnExit: fire and forget
      Result := True;
    finally
      p.Free;
    end;
  except
    Result := False;
  end;
end;

end.
