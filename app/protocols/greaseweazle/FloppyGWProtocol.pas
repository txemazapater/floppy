unit FloppyGWProtocol;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, FloppyTransport;

type
  EGWProtocol = class(Exception);

  TGWFirmwareInfo = record
    Major, Minor: Byte;
    IsMainFirmware: Boolean;
    MaxCommand: Byte;
    SampleFrequency: Cardinal;
    HardwareModel, HardwareSubmodel: Byte;
    UsbSpeed, McuId: Byte;
    McuMHz, McuSramKB, UsbBufferKB: Word;
  end;

  { Non-owning reference to a ready-to-use transport.
    Only read-only GET_INFO is implemented in this first increment. }
  TGWProtocol = class
  private
    FTransport: TFloppyTransport;
    function ReadExact(Count: Integer): TBytes;
  public
    constructor Create(ATransport: TFloppyTransport);
    function GetFirmwareInfo: TGWFirmwareInfo;
  end;

implementation

const
  CMD_GET_INFO = 0;
  GETINFO_FIRMWARE = 0;
  ACK_OKAY = 0;

function U16LE(const B: TBytes; Offset: Integer): Word;
begin
  Result := Word(B[Offset]) or (Word(B[Offset + 1]) shl 8);
end;

function U32LE(const B: TBytes; Offset: Integer): Cardinal;
begin
  Result := Cardinal(B[Offset]) or (Cardinal(B[Offset + 1]) shl 8)
     or (Cardinal(B[Offset + 2]) shl 16)
     or (Cardinal(B[Offset + 3]) shl 24);
end;

constructor TGWProtocol.Create(ATransport: TFloppyTransport);
begin
  inherited Create;
  if ATransport = nil then
    raise EGWProtocol.Create('Transport is required');
  FTransport := ATransport;
end;

function TGWProtocol.ReadExact(Count: Integer): TBytes;
var
  Part: TBytes;
  Offset, N: Integer;
begin
  if Count < 0 then raise EGWProtocol.Create('Invalid response length');
  SetLength(Result, Count);
  Offset := 0;
  while Offset < Count do
  begin
    Part := FTransport.ReadBytes(Count - Offset);
    N := Length(Part);
    if (N = 0) or (N > Count - Offset) then
      raise EGWProtocol.CreateFmt('Incomplete response (%d/%d bytes)', [Offset, Count]);
    Move(Part[0], Result[Offset], N);
    Inc(Offset, N);
  end;
end;

function TGWProtocol.GetFirmwareInfo: TGWFirmwareInfo;
var
  Ack, Data: TBytes;
begin
  { Firmware spec: command, length, info-page; ACK (command, code),
    then 32-byte payload in little-endian layout. No pipelining. }
  FTransport.WriteBytes(TBytes.Create(CMD_GET_INFO, 3, GETINFO_FIRMWARE));
  Ack := ReadExact(2);
  if Ack[0] <> CMD_GET_INFO then
    raise EGWProtocol.CreateFmt('Unexpected command echo: %d', [Ack[0]]);
  if Ack[1] <> ACK_OKAY then
    raise EGWProtocol.CreateFmt('Greaseweazle ACK error: %d', [Ack[1]]);
  Data := ReadExact(32);
  Result.Major := Data[0];
  Result.Minor := Data[1];
  Result.IsMainFirmware := Data[2] <> 0;
  Result.MaxCommand := Data[3];
  Result.SampleFrequency := U32LE(Data, 4);
  Result.HardwareModel := Data[8];
  Result.HardwareSubmodel := Data[9];
  Result.UsbSpeed := Data[10];
  Result.McuId := Data[11];
  Result.McuMHz := U16LE(Data, 12);
  Result.McuSramKB := U16LE(Data, 14);
  Result.UsbBufferKB := U16LE(Data, 16);
end;

end.
