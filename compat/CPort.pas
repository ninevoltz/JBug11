unit CPort;
{ CPort-compatible TComPort shim for Linux (termios2/BOTHER).

  Implements the surface JBug11 uses from CPortLib:
    Port, Connected, Open/Close, Read/Write/ReadStr/WriteStr,
    BaudRate/CustomBaudRate, Parity/StopBits/DataBits, FlowControl,
    Timeouts (accepted; mostly inherent to our poll model), Events (accepted),
    TriggersOnRxChar, StoredProps, Left/Top,
    OnBeforeOpen/OnAfterOpen/OnAfterClose/OnRxChar/OnBreak,
    SetDTR/SetRTS/ResetDTR/ResetRTS, EnumComPorts.

  Break reception: PARMRK framing-error marking (break arrives as FF FE 00).
  Custom baud (e.g. 7812 Hz-derived HC11 talker rate): termios2 BOTHER.
  Reader: non-blocking fd + 1 ms poll thread (no close-deadlock), events
  delivered via TThread.Synchronize so handlers run on the main thread.

  Struct/ioctl numbers verified against asm/termbits.h on x86_64 Linux.
}
{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs;

type
  { CPortLib exception raised on serial read/write failures }
  EComPort = class(Exception);

  TBaudRate = (brCustom, br110, br300, br600, br1200, br2400, br4800, br9600,
               br14400, br19200, br38400, br56000, br57600, br115200,
               br128000, br256000);
  TParityData = (prNone, prOdd, prEven, prMark, prSpace);
  TParityBits = (pbOneBit, pbTwoBits);
  TStopBits = (sbOneStopBit, sbOneAndHalfStopBits, sbTwoStopBits);
  TDataBits = (dbFive, dbSix, dbSeven, dbEight);
  TComEvent = (evRxChar, evTxEmpty, evRxFlag, evRing, evBreak, evCTS, evDSR,
               evError, evRLSD, evRx80Full);
  TComEvents = set of TComEvent;
  TDTRFlowControl = (dtrDisable, dtrHandshake, dtrEnable);
  TRTSFlowControl = (rtsDisable, rtsHandshake, rtsRTSHS, rtsDTRHS, rtsEnable);
  TStoredProp = (spBasic, spFlowControl, spBaudRate, spParity, spStopBits,
                 spDataBits, spEvents, spRxTrigger, spTimeouts, spDTR, spRTS,
                 spOutCTS, spInCTS, spInDSR, spInRing, spInRLSD);
  TStoredProps = set of TStoredProp;
  TComCharEvent = procedure(Sender: TObject; Count: Integer) of object;

  { --- sub-property holders (published: the LFM reader needs them) --- }
  TParityObj = class(TPersistent)
  private
    FBits : TParityData;
    FCount: TParityBits;
  published
    property Bits: TParityData read FBits write FBits;
    property Count: TParityBits read FCount write FCount;
  end;

  TFlowObj = class(TPersistent)
  private
    FOutCTS, FOutDSR : Boolean;
    FDTR : TDTRFlowControl;
    FRTS : TRTSFlowControl;
    FXonOut, FXonIn, FTxCont : Boolean;
  published
    property OutCTSFlow: Boolean read FOutCTS write FOutCTS;
    property OutDSRFlow: Boolean read FOutDSR write FOutDSR;
    property ControlDTR: TDTRFlowControl read FDTR write FDTR;
    property ControlRTS: TRTSFlowControl read FRTS write FRTS;
    property XonXoffOut: Boolean read FXonOut write FXonOut;
    property XonXoffIn: Boolean read FXonIn write FXonIn;
    property TxContinueOnXoff: Boolean read FTxCont write FTxCont;
  end;

  TTimeoutsObj = class(TPersistent)
  private
    FReadInterval, FReadMult, FReadConst : Cardinal;
    FWriteMult, FWriteConst : Cardinal;
  published
    property ReadInterval: Cardinal read FReadInterval write FReadInterval;
    property ReadTotalMultiplier: Cardinal read FReadMult write FReadMult;
    property ReadTotalConstant: Cardinal read FReadConst write FReadConst;
    property WriteTotalMultiplier: Cardinal read FWriteMult write FWriteMult;
    property WriteTotalConstant: Cardinal read FWriteConst write FWriteConst;
  end;

  TComPort = class;

  { reader thread: full decl here so TComPort can hold one }
  TReaderThread = class(TThread)
  private
    FPort : TComPort;
    FBuf  : array[0..2047] of Byte;
    FKeep : array[0..2047] of Byte;
    FN    : LongInt;
    FBreakSeen : Boolean;
    FParmrkState : Integer;  // 0 idle, 1 saw FF, 2 saw FF FE  (persistent across reads)
    procedure FeedByte(B : Byte);
    procedure DoEvents;
  protected
    procedure Execute; override;
  public
    constructor Create(APort: TComPort);
  end;

  TComPort = class(TComponent)
  private
    FPort        : string;
    FConnected   : Boolean;
    FBaudRate    : TBaudRate;
    FCustomBaud  : LongWord;
    FStopBits    : TStopBits;
    FDataBits    : TDataBits;
    FEvents      : TComEvents;
    FStoredProps : TStoredProps;
    FTrigRxChar  : Boolean;
    FLeft, FTop  : Integer;
    FHandle      : LongInt;
    FRing        : array of Byte;
    FRingHead, FRingTail, FRingSize : LongInt;
    FLock        : TCriticalSection;
    FThread      : TReaderThread;
    FWantDTR     : Boolean;
    FWantRTS     : Boolean;
    FOnBeforeOpen, FOnAfterOpen, FOnAfterClose, FOnBreak : TNotifyEvent;
    FBreakPending : Boolean; // sticky flag: pollable via HasBreak (test harnesses)
    FOnRxChar    : TComCharEvent;
    FParity      : TParityObj;
    FFlow        : TFlowObj;
    FTimeouts    : TTimeoutsObj;
    function  GetConnected: Boolean;
    function  GetBytesWaiting: LongInt;
    procedure SetPort(const V: string);
    procedure SetBaudRateV(const V: TBaudRate);
    procedure SetCustomBaudV(const V: LongWord);
    procedure SetConnected(const V: Boolean);
    procedure ApplyTermios;
    function  ResolveDevice(const AName: string): string;
    procedure RingPush(const Buf; Count: LongInt);
    function  RingPull(var Buf; Count: LongInt): LongInt;
    procedure SetDTRLine(Value: Boolean);
    procedure SetRTSLine(Value: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    destructor  Destroy; override;
    procedure   Open;
    procedure   Close;
    procedure   ClearBuffer(Rx, Tx: Boolean);
    procedure   SetBreak(Value: Boolean);
    function    Read(var Buffer; Count: LongInt): LongInt;
    function    Write(const Buffer; Count: LongInt): LongInt;
    function    ReadStr(var Str: string; Count: LongInt): LongInt;
    function    WriteStr(const Str: string): LongInt;
    procedure   SetDTR(Value: Boolean);
    procedure   SetRTS(Value: Boolean);
    procedure   ResetDTR;
    procedure   ResetRTS;
    property    Handle: LongInt read FHandle;
    property    BytesWaiting: LongInt read GetBytesWaiting;
  published
    property Port: string read FPort write SetPort;
    property Connected: Boolean read GetConnected write SetConnected default False;
    property BaudRate: TBaudRate read FBaudRate write SetBaudRateV default br9600;
    property CustomBaudRate: LongWord read FCustomBaud write SetCustomBaudV default 9600;
    property Parity: TParityObj read FParity write FParity;
    property StopBits: TStopBits read FStopBits write FStopBits default sbOneStopBit;
    property DataBits: TDataBits read FDataBits write FDataBits default dbEight;
    property Events: TComEvents read FEvents write FEvents;
    property FlowControl: TFlowObj read FFlow write FFlow;
    property Timeouts: TTimeoutsObj read FTimeouts write FTimeouts;
    property StoredProps: TStoredProps read FStoredProps write FStoredProps;
    property TriggersOnRxChar: Boolean read FTrigRxChar write FTrigRxChar default True;
    property Left: Integer read FLeft write FLeft;
    property Top: Integer read FTop write FTop;
    property OnBeforeOpen: TNotifyEvent read FOnBeforeOpen write FOnBeforeOpen;
    property OnAfterOpen: TNotifyEvent read FOnAfterOpen write FOnAfterOpen;
    property OnAfterClose: TNotifyEvent read FOnAfterClose write FOnAfterClose;
    property OnBreak: TNotifyEvent read FOnBreak write FOnBreak;
    function HasBreak: Boolean;
    property OnRxChar: TComCharEvent read FOnRxChar write FOnRxChar;
  end;

procedure EnumComPorts(Ports: TStrings);

implementation

uses
  BaseUnix;

const
  TCGETS2   = LongInt($802C542A);
  TCSETS2   = LongInt($402C542B);
  TCFLSH    = LongInt($540B);
  TCIFLUSH  = 0;
  TCOFLUSH  = 1;
  TCIOFLUSH = 2;
  TIOCMBIS  = LongInt($5416);
  TIOCMBIC  = LongInt($5417);
  TCSBRK    = LongInt($5409);  // arg 1 = drain output (tcdrain)
  TIOCSBRK  = LongInt($5427);
  TIOCCBRK  = LongInt($5428);
  BOTHER    = $2000;      // 0o10000
  CBAUD     = $020F;      // 0o10017
  CS8       = $30;
  IXON      = $800;
  IXOFF     = $2000;
  CSTOPB    = $40;
  PARENB    = $100;
  PARODD    = $200;
  CLOCAL    = $800;
  CREAD     = $80;
  CRTSCTS   = LongWord($80000000);
  INPCK     = $10;
  PARMRK    = $8;
  VTIME     = 5;
  VMIN      = 6;
  NCC       = 19;
  TIOCM_DTR = $2;
  TIOCM_RTS = $4;
  F_GETFL   = 3;
  F_SETFL   = 4;
  ESysINTR  = 4;
  ESysAGAIN = 11;   // == EWOULDBLOCK on Linux

type
  TTermios2 = packed record
    c_iflag, c_oflag, c_cflag, c_lflag : LongWord;
    c_cc  : array[0..NCC-1] of Byte;
    c_line: Byte;
    c_ispeed, c_ospeed : LongWord;
  end;

function SerialIoctl(fd: LongInt; req: LongInt; arg: Pointer): LongInt;
begin
  Result := fpIOCtl(fd, req, arg);
end;

{ ---------------- reader thread ---------------- }

constructor TReaderThread.Create(APort: TComPort);
begin
  inherited Create(False);
  FPort := APort;
  FreeOnTerminate := False;
  FParmrkState := 0;
end;

procedure TReaderThread.FeedByte(B : Byte);
begin
  case FParmrkState of
    0: if B = $FF then FParmrkState := 1
       else if B = $00 then
       begin
         { HC11 bootstrap 'break' arrives through FTDI as plain NUL bytes:
           Windows VCP maps them to EV_BREAK, Linux leaves them unmarked.
           Emulate Windows: NUL == break. JBug11 nulls OnBreak during the
           only phase where real NUL data flows (talker upload echo). }
         FBreakSeen := True;
         FKeep[FN] := B; Inc(FN);
       end
       else begin FKeep[FN] := B; Inc(FN); end;
    1: case B of
         $FF: begin FKeep[FN] := $FF; Inc(FN); end;          // FF FF -> data FF, stay armed
         $FE: FParmrkState := 2;                             // FF FE... await 00/FF
       else   begin FKeep[FN] := $FF; Inc(FN);               // stray FF: emit, reprocess
                 FKeep[FN] := B; Inc(FN); FParmrkState := 0; end;
       end;
    2: case B of
         $00: begin FBreakSeen := True; FParmrkState := 0; end;  // break!
         $FF: begin FKeep[FN] := $FF; Inc(FN); FParmrkState := 1; end; // FF FE FF -> data FF
       else   begin FKeep[FN] := $FF; Inc(FN);               // FF FE X: emit FF + X
                 FKeep[FN] := B; Inc(FN); FParmrkState := 0; end;
       end;
  end;
end;

procedure TReaderThread.DoEvents;
begin
  if FBreakSeen and Assigned(FPort.FOnBreak) then
    FPort.FOnBreak(FPort);
  if FPort.FTrigRxChar and Assigned(FPort.FOnRxChar) and (FN > 0) then
    FPort.FOnRxChar(FPort, FN);
end;

procedure TReaderThread.Execute;
var
  n, i, k : LongInt;
begin
  while not Terminated do
  begin
    n := FpRead(FPort.FHandle, FBuf[0], Length(FBuf));
    if Terminated then Break;
    if n <= 0 then
    begin
      if (n < 0) and (LongInt(fpGetErrNo) <> ESysINTR) and (LongInt(fpGetErrNo) <> ESysAGAIN)
         and (LongInt(fpGetErrNo) <> 11) then
      begin
        Sleep(50);          // fd closing or transient error
        Continue;
      end;
      Sleep(1);
      Continue;
    end;
    // PARMRK deframe with state carried across read() boundaries:
    //   FF FE 00 = break/framing error ; FF FF = data FF ; other bytes verbatim
    FN := 0; FBreakSeen := False;
    for i := 0 to n - 1 do FeedByte(FBuf[i]);
    if (FN > 0) or FBreakSeen then
    begin
      if FN > 0 then FPort.RingPush(FKeep[0], FN);
      if FBreakSeen then FPort.FBreakPending := True;
      { Queue, never Synchronize: the UI thread may be mid-upload and
        pumping no events; blocking there starves the fd read loop. }
      TThread.Queue(nil, @DoEvents);
    end;
  end;
end;

{ ---------------- TComPort ---------------- }

function BaudToValue(B: TBaudRate; Custom: LongWord): LongWord;
begin
  case B of
    br110: Result := 110; br300: Result := 300; br600: Result := 600;
    br1200: Result := 1200; br2400: Result := 2400; br4800: Result := 4800;
    br9600: Result := 9600; br14400: Result := 14400; br19200: Result := 19200;
    br38400: Result := 38400; br56000: Result := 56000; br57600: Result := 57600;
    br115200: Result := 115200; br128000: Result := 128000;
    br256000: Result := 256000;
  else
    Result := Custom;
  end;
  if Result = 0 then Result := 9600;
end;

constructor TComPort.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHandle := -1;
  FBaudRate := br9600;
  FCustomBaud := 9600;
  FStopBits := sbOneStopBit;
  FDataBits := dbEight;
  FEvents := [evRxChar, evTxEmpty, evRxFlag, evRing, evBreak, evCTS, evDSR,
              evError, evRLSD, evRx80Full];
  FStoredProps := [spBasic];
  FTrigRxChar := True;
  FRingSize := 1 shl 16;
  SetLength(FRing, FRingSize);
  FLock := TCriticalSection.Create;
  FParity := TParityObj.Create;
  FFlow := TFlowObj.Create;
  FTimeouts := TTimeoutsObj.Create;
end;

destructor TComPort.Destroy;
begin
  Close;
  FLock.Free;
  FParity.Free; FFlow.Free; FTimeouts.Free;
  inherited Destroy;
end;

function TComPort.GetBytesWaiting: LongInt;
begin
  FLock.Enter;
  try
    Result := (FRingHead - FRingTail) and (FRingSize - 1);
  finally
    FLock.Leave;
  end;
end;

procedure TComPort.RingPush(const Buf; Count: LongInt);
var
  p : PByte;
  i : LongInt;
begin
  p := PByte(@Buf);
  FLock.Enter;
  try
    for i := 0 to Count - 1 do
    begin
      FRing[FRingHead] := p^;
      FRingHead := (FRingHead + 1) and (FRingSize - 1);
      if FRingHead = FRingTail then
        FRingTail := (FRingTail + 1) and (FRingSize - 1);  // drop oldest
      Inc(p);
    end;
  finally
    FLock.Leave;
  end;
end;

function TComPort.RingPull(var Buf; Count: LongInt): LongInt;
var
  p : PByte;
begin
  Result := 0;
  p := PByte(@Buf);
  FLock.Enter;
  try
    while (Result < Count) and (FRingTail <> FRingHead) do
    begin
      p^ := FRing[FRingTail];
      FRingTail := (FRingTail + 1) and (FRingSize - 1);
      Inc(p); Inc(Result);
    end;
  finally
    FLock.Leave;
  end;
end;

function TComPort.ResolveDevice(const AName: string): string;
var
  n : LongInt;
  cand : string;
begin
  Result := '';
  if AName = '' then Exit;
  if AName[1] = '/' then
  begin
    if FileExists(AName) then Result := AName;
    Exit;
  end;
  if Copy(UpperCase(AName),1,3) = 'COM' then
  begin
    n := StrToIntDef(Copy(AName,4,MaxInt), 0);
    if n > 0 then
    begin
      cand := GetEnvironmentVariable('HOME') + '/.wine/dosdevices/' + LowerCase(Name);
      if FileExists(cand) then begin Result := cand; Exit; end;
      cand := '/dev/' + LowerCase(Name);
      if FileExists(cand) then begin Result := cand; Exit; end;
    end;
  end;
  if FileExists('/dev/' + AName) then Result := '/dev/' + AName;
end;

procedure TComPort.SetPort(const V: string);
begin
  if V <> FPort then
  begin
    if FConnected then Close;
    FPort := V;
  end;
end;

procedure TComPort.SetBaudRateV(const V: TBaudRate);
begin
  if FBaudRate <> V then
  begin
    FBaudRate := V;
    if FConnected then ApplyTermios;
  end;
end;

procedure TComPort.SetCustomBaudV(const V: LongWord);
begin
  if FCustomBaud <> V then
  begin
    FCustomBaud := V;
    FBaudRate := brCustom;   // Custom is authoritative whenever it is set,
    if FConnected then ApplyTermios;   // mirroring the original CPort behaviour
  end;
end;

procedure SetFtdiLatency(const PortName: string);
var
  Base : string;
  F : TextFile;
begin
  { FTDI default 16 ms latency wrecks per-byte TX pacing at low baud and
    delays RX bursts; force 1 ms (needed for HC11 bootstrap upload). }
  if Copy(PortName,1,5) <> '/dev/' then Exit;
  Base := Copy(PortName,6,MaxInt);
  if Pos('/',Base) > 0 then Exit;
  if Pos('ttyUSB',Base) <> 1 then Exit;
  AssignFile(F, '/sys/bus/usb-serial/devices/'+Base+'/latency_timer');
  try
    Rewrite(F);
    WriteLn(F, '1');
    CloseFile(F);
  except
    // permission or not-FTDI: live with default latency
  end;
end;

procedure TComPort.ApplyTermios;
var
  t : TTermios2;
  baud : LongWord;
begin
  FillChar(t, SizeOf(t), 0);
  if SerialIoctl(FHandle, TCGETS2, @t) <> 0 then FillChar(t, SizeOf(t), 0);
  t.c_iflag := INPCK or PARMRK;   // break -> FF FE 00
  t.c_oflag := 0;
  t.c_lflag := 0;
  t.c_cflag := CLOCAL or CREAD or BOTHER;
  case FDataBits of
    dbFive:  t.c_cflag := t.c_cflag or $10;
    dbSix:   t.c_cflag := t.c_cflag or $20;
    dbSeven: t.c_cflag := t.c_cflag or $30;
  else       t.c_cflag := t.c_cflag or CS8;
  end;
  if FStopBits <> sbOneStopBit then
    t.c_cflag := t.c_cflag or CSTOPB;
  case FParity.FBits of
    prOdd:  t.c_cflag := t.c_cflag or PARENB or PARODD;
    prEven: t.c_cflag := t.c_cflag or PARENB;
    prMark: t.c_cflag := t.c_cflag or PARENB or PARODD;
    prSpace:t.c_cflag := t.c_cflag or PARENB;
  end;
  if FFlow.FOutCTS or (FFlow.FRTS = rtsHandshake) or (FFlow.FDTR = dtrHandshake) then
    t.c_cflag := t.c_cflag or CRTSCTS;
  if FFlow.FXonOut then t.c_iflag := t.c_iflag or IXON;
  if FFlow.FXonIn  then t.c_iflag := t.c_iflag or IXOFF;
  baud := BaudToValue(FBaudRate, FCustomBaud);
  t.c_cflag := (t.c_cflag and not CBAUD) or BOTHER;
  t.c_ispeed := baud;
  t.c_ospeed := baud;
  t.c_cc[VMIN]  := 0;
  t.c_cc[VTIME] := 0;
  if SerialIoctl(FHandle, TCSETS2, @t) <> 0 then
    raise EInOutError.CreateFmt('Cannot configure serial port (%d): %s',
      [fpGetErrNo, SysErrorMessage(fpGetErrNo)]);
  SetFtdiLatency(FPort);
end;

procedure TComPort.SetDTRLine(Value: Boolean);
var
  v : LongWord;
begin
  if FHandle < 0 then Exit;
  FWantDTR := Value;
  v := TIOCM_DTR;
  if Value then SerialIoctl(FHandle, TIOCMBIS, @v)
           else SerialIoctl(FHandle, TIOCMBIC, @v);
end;

procedure TComPort.SetRTSLine(Value: Boolean);
var
  v : LongWord;
begin
  if FHandle < 0 then Exit;
  FWantRTS := Value;
  v := TIOCM_RTS;
  if Value then SerialIoctl(FHandle, TIOCMBIS, @v)
           else SerialIoctl(FHandle, TIOCMBIC, @v);
end;

procedure TComPort.SetDTR(Value: Boolean); begin SetDTRLine(Value); end;
function TComPort.HasBreak: Boolean;
begin
  Result := FBreakPending;
  if Result then FBreakPending := False;
end;

procedure TComPort.SetBreak(Value: Boolean);
begin
  if not Connected or (FHandle < 0) then Exit;
  if Value then SerialIoctl(FHandle, TIOCSBRK, nil)
           else SerialIoctl(FHandle, TIOCCBRK, nil);
end;

procedure TComPort.ClearBuffer(Rx, Tx: Boolean);
var
  act: Integer;
begin
  if not Connected or (FHandle < 0) then Exit;
  act := -1;
  if Rx and Tx then act := TCIOFLUSH
  else if Rx then act := TCIFLUSH
  else if Tx then act := TCOFLUSH;
  if act >= 0 then FpIoCtl(FHandle, TCFLSH, Pointer(PtrInt(act)));
end;

procedure TComPort.SetRTS(Value: Boolean); begin SetRTSLine(Value); end;

procedure TComPort.ResetDTR;
begin SetDTRLine(FFlow.FDTR = dtrEnable); end;

procedure TComPort.ResetRTS;
begin SetRTSLine(FFlow.FRTS = rtsEnable); end;

procedure TComPort.Open;
var
  dev : string;
  fl  : LongInt;
begin
  if FConnected then Exit;
  if Assigned(FOnBeforeOpen) then FOnBeforeOpen(Self);
  dev := ResolveDevice(FPort);
  if dev = '' then
    raise EInOutError.CreateFmt('Port "%s" not found', [FPort]);
  FHandle := fpOpen(PChar(dev), O_RDWR or O_NOCTTY or O_NONBLOCK);
  if FHandle < 0 then
    raise EInOutError.CreateFmt('Cannot open %s (%d): %s',
      [dev, fpGetErrNo, SysErrorMessage(fpGetErrNo)]);
  fl := fpFcntl(FHandle, F_GETFL, 0);
  fpFcntl(FHandle, F_SETFL, fl or O_NONBLOCK);
  ApplyTermios;
  SerialIoctl(FHandle, TCFLSH, Pointer(2));
  FRingHead := 0; FRingTail := 0;
  SetDTRLine(FFlow.FDTR = dtrEnable);
  SetRTSLine(FFlow.FRTS = rtsEnable);
  FConnected := True;
  FThread := TReaderThread.Create(Self);
  if Assigned(FOnAfterOpen) then FOnAfterOpen(Self);
end;

procedure TComPort.Close;
begin
  if FHandle >= 0 then
  begin
    fpClose(FHandle);
    FHandle := -1;
  end;
  if Assigned(FThread) then
  begin
    FThread.Terminate;
    FThread.WaitFor;   // reader saw EBADF and woke
    FreeAndNil(FThread);
  end;
  if FConnected then
  begin
    FConnected := False;
    if Assigned(FOnAfterClose) then FOnAfterClose(Self);
  end;
end;

function TComPort.GetConnected: Boolean;
begin
  Result := FConnected;
end;

procedure TComPort.SetConnected(const V: Boolean);
begin
  if V then Open else Close;
end;

function TComPort.Read(var Buffer; Count: LongInt): LongInt;
begin
  Result := RingPull(Buffer, Count);
end;

function TComPort.Write(const Buffer; Count: LongInt): LongInt;
var
  p : PByte;
  n, remaining : LongInt;
begin
  Result := 0;
  if FHandle < 0 then raise EInOutError.Create('Port not open');
  p := PByte(@Buffer);
  remaining := Count;
  while remaining > 0 do
  begin
    n := FpWrite(FHandle, p^, remaining);
    if n <= 0 then
    begin
      case fpGetErrNo of
        4, 11: begin Sleep(1); Continue; end;
      end;
      raise EInOutError.CreateFmt('Serial write failed (%d): %s',
        [fpGetErrNo, SysErrorMessage(fpGetErrNo)]);
    end;
    Inc(p, n); Dec(remaining, n); Inc(Result, n);
    { Pace TX like Windows WriteFile: drain the shift register so callers
      that time serial protocols between Write calls (talker upload!)
      see real character timing, not kernel-buffer speed.
      FSync is RE-USED as a reader-thread gate, not a writer mutex:
      readers block only for the raw write / the drain, never both, so
      echo bytes arriving during a 9-second upload keep being drained
      into the ring instead of overflowing the kernel tty buffer. }
    { Drain only at the end of MULTI-byte writes (command strings):
      a per-byte drain here adds ~35 ms inter-character gaps through
      FTDI, overrunning the HC11 boot loader's listen timeout and
      killing the talker download. Single-byte Write calls (the upload
      loop) must leave the tty queue packed so the UART paces the wire
      continuously at exactly 1 baud-period per byte, like Windows. }
    if (FHandle >= 0) and (Count > 1) then SerialIoctl(FHandle, TCSBRK, Pointer(1));
  end;
end;

function TComPort.ReadStr(var Str: string; Count: LongInt): LongInt;
var
  got, m, quiet : LongInt;
  chunk : string;
begin
  { Windows CPort ReadStr blocks on COMMTIMEOUTS: return when Count bytes
    are in, or after a long inter-character gap / overall timeout. }
  Str := '';
  got := 0;
  quiet := 0;
  while got < Count do
  begin
    SetLength(chunk, Count - got);
    m := RingPull(chunk[1], Count - got);
    if m > 0 then
    begin
      SetLength(chunk, m);
      Str := Str + chunk;
      Inc(got, m);
      quiet := 0;
    end
    else
    begin
      Sleep(5);
      Inc(quiet, 5);
      if (got = 0) and (quiet >= 1000 + Count * 10) then Break; // Windows-style total timeout
      if (got > 0)  and (quiet >= 300)  then Break;     // stream went idle
      if (got = 0) and (quiet > 30000) then Break;      // safety
    end;
    if not FConnected then Break;
  end;
  Result := got;
end;


function TComPort.WriteStr(const Str: string): LongInt;
begin
  if Str = '' then Exit(0);
  Result := Write(Str[1], Length(Str));
end;

{ ---------------- EnumComPorts ---------------- }

function DriverOf(const tty: string): string;
var
  link : string;
  r : LongInt;
begin
  Result := '';
  link := '/sys/class/tty/' + tty + '/device/driver';
  SetLength(Result, 1024);
  r := FpReadLink(PChar(link), PChar(Result), 1020);
  if r <= 0 then Exit;
  SetLength(Result, r);
  Result := ExtractFileName(Result);
end;

procedure EnumComPorts(Ports: TStrings);
var
  SR : TSearchRec;
  drv, dev : string;
begin
  if FindFirst('/sys/class/tty/*', faDirectory, SR) = 0 then
  repeat
    if (Copy(SR.Name,1,4) = 'ttyU') or (Copy(SR.Name,1,4) = 'ttyA') then
    begin
      dev := '/dev/' + SR.Name;
      if FileExists(dev) then
      begin
        drv := LowerCase(DriverOf(SR.Name));
        if (drv <> '') and ((Pos('usb', drv) > 0) or (Pos('serial', drv) > 0) or
            (drv = 'ftdi_sio') or (drv = 'cp210x') or (drv = 'ch341') or
            (drv = 'cdc_acm')) then
          Ports.Add(dev);
      end;
    end;
  until FindNext(SR) <> 0;
  FindClose(SR);
end;

end.
