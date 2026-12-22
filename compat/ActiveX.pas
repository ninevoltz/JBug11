unit ActiveX;
{ Minimal ActiveX stand-ins for the Linux port (IMalloc reference only). }
{$mode objfpc}{$H+}
interface

type
  IMalloc = interface(IInterface)
    ['{00000002-0000-0000-C000-000000000046}']
    function Free(pv: Pointer): Int64; stdcall;
  end;

implementation

end.
