unit ExecUnit;

interface

uses Windows, Forms, Dialogs, SysUtils, Classes, TypeDefs, CheckUnit, ShellApi;

function ExecCheck(const CList   : tStringList;
                   var   Comment : tCmdLineComment;
                   var   Command : tCommand) : boolean;

Procedure ExecuteFile;

implementation


uses FileUnit;
// Execute the Windows Calculator and pop up
// a message when the Calc is terminated.

var FileName, ParamStr : string;

function ExecCheck(const CList   : tStringList;
                   var   Comment : tCmdLineComment;
                   var   Command : tCommand) : boolean;
var
  PList : tStringList;
  i     : integer;
  Buf   : string;
begin
  Result  := false;
  Comment := clcArgErr;
  ParamStr := '';
  PList := tStringList.Create;
  PList.Clear;
  try
    if not NumArgsOK(CList,1,6,Comment) then exit;
    if not StateIsAllowed([psDisconnected,psConnected,psStopped],Comment)
    then exit;

    FileName  := CList[1];
    if FileName[1] = chr(149) then delete(FileName,1,1);
    if CList.Count > 2
    then begin
      Plist.Assign(CList);
      PList.Delete(0);  PList.Delete(0); // delete command and application name
      for i := 0 to (PList.Count - 1)    // fix up parameters
      do begin
        Buf := PList[i];
        if copy(Buf,1,1) = chr(149)
        then begin
          delete(Buf,1,1);
          PList[i] := Buf;
        end;
      end;
      ParamStr := PList.Text;
    end;
    if not FileExists(FileName)
    then begin
      Comment := clcFileNotFound;
      exit;
    end;
    Result    := true;                // Arguments are OK
    Comment   := clcOK;
    Command   := cmdExecuteFile;
  finally
    PList.Free;
  end;
end; // function ExecCheck

{ see http://delphi.about.com/od/windowsshellapi/a/executeprogram.htm    and
      http://tekreaders.com/blog/2011/08/03/shellexecute-in-delphi-launch-external-applications/ }
Procedure ExecuteFile;
var
  SEInfo:   TShellExecuteInfo;
  ExitCode: Cardinal;
  PList:    tStringList;
  Buf : string;
  i : integer;
begin
  PList := tStringList.Create;
  PList.Clear;
  Buf := '';
  try
    PList.Text := ParamStr;
    FillChar(SEInfo, SizeOf(SEInfo), 0) ;
    SEInfo.cbSize := SizeOf(TShellExecuteInfo) ;
    with SEInfo do begin
      fMask  := SEE_MASK_NOCLOSEPROCESS;
      Wnd    := Pointer(Application.Handle);
      lpFile := PChar(FileName) ;

// ParamStr can contain the application parameters.
      if length(ParamStr) > 0
      then begin
        for i := 0 to (PList.Count - 1)
          do Buf := Buf + '"' + DeTokenizeFileName(PList[i]) + '" ';
        lpParameters := PChar(Buf);
      end;
  {
  StartInString specifies the
  name of the working directory.
  If ommited, the current directory is used.
  }
  // lpDirectory := PChar(StartInString) ;

      nShow := SW_SHOWNORMAL;
    end;

    if not ShellExecuteEx(SEInfo)
    then begin
      ExitCode := Cardinal(PtrInt(SEInfo.hInstApp));
      ShowMessage(FileName + CRLF + 'failed with error code: ' + IntToStr(ExitCode)) ;
    end;
  finally
    PList.Free;
  end;
end; // Procedure ExecuteFile

end.
