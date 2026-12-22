unit ShlObj;
{ Linux stand-in for the Windows shell folders API used by FileUnit's
  GetSpecialFolder. The pidl "pointer" returned by
  SHGetSpecialFolderLocation is a heap string block that
  SHGetPathFromIDList/FreePidl understand — deliberately private to this
  stand-in. }
{$mode objfpc}{$H+}
interface

uses
  ActiveX;

const
  MAX_PATH = 260;
  CSIDL_PERSONAL       = 5;
  CSIDL_APPDATA        = 26;
  CSIDL_LOCAL_APPDATA  = 28;
  CSIDL_MYDOCUMENTS    = 15;
  S_OK       = LongInt(0);
  E_FAIL     = LongInt($80004005);

type
  HRESULT   = LongInt;
  DWORD     = LongWord;
  HWND      = PtrInt;   // LCL THandle is NativeInt; be permissive
  PItemIDList = Pointer;

function Succeeded(H: HRESULT): Boolean; inline;
function SHGetSpecialFolderLocation(hWndOwner: PtrInt; nFolder: Integer;
                                    out pidl: PItemIDList): HRESULT;
function SHGetPathFromIDList(pidl: PItemIDList; pszPath: PChar): LongBool;
procedure FreePidl(pidl: PItemIDList);
function SHGetMalloc(out alloc: IMalloc): HRESULT;

implementation

uses
  SysUtils;

function Succeeded(H: HRESULT): Boolean; inline;
begin
  Result := H >= 0;
end;

function SpecialFolderPath(nFolder: Integer): string;
var
  home : string;
begin
  home := GetEnvironmentVariable('HOME');
  case nFolder of
    CSIDL_APPDATA, CSIDL_LOCAL_APPDATA:
      Result := GetEnvironmentVariable('XDG_CONFIG_HOME');
    CSIDL_PERSONAL, CSIDL_MYDOCUMENTS:
      Result := home + '/Documents';
  else
    Result := '';
  end;
  if (Result = '') and (nFolder in [CSIDL_APPDATA, CSIDL_LOCAL_APPDATA]) then
    Result := home + '/.config';
end;

function SHGetSpecialFolderLocation(hWndOwner: PtrInt; nFolder: Integer;
                                    out pidl: PItemIDList): HRESULT;
var
  path : string;
  p    : PChar;
begin
  path := SpecialFolderPath(nFolder);
  if path = '' then
  begin
    pidl := nil;
    Exit(E_FAIL);
  end;
  GetMem(p, Length(path) + 1);
  StrCopy(p, PChar(path));
  pidl := p;
  Result := S_OK;
end;

function SHGetPathFromIDList(pidl: PItemIDList; pszPath: PChar): LongBool;
begin
  Result := pidl <> nil;
  if Result then StrCopy(pszPath, PChar(pidl));
end;

procedure FreePidl(pidl: PItemIDList);
begin
  if pidl <> nil then FreeMem(pidl);
end;

function SHGetMalloc(out alloc: IMalloc): HRESULT;
begin
  alloc := nil;
  Result := E_FAIL;    // caller's alloc-free branch is skipped
end;

end.
