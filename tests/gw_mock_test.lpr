program GWMockTest;

{$mode objfpc}{$H+}

uses
  SysUtils, FloppyTransport, FloppyTransportMock, FloppyGWProtocol;

procedure Check(Condition: Boolean; const Msg: string);
begin
  if not Condition then raise Exception.Create(Msg);
end;

function SampleResponse: TBytes;
begin
  { Mock of firmware 1.6, GW V4.1, 216 MHz, 224 KiB SRAM.
    Wire format: two-byte ACK + 32-byte GET_INFO payload. }
  Result := TBytes.Create(
    0, 0,
    1, 6, 1, 22,
    $00, $36, $6E, $01,
    4, 1, 0, 3,
    $D8, 0, $E0, 0, $80, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
  );
end;

procedure TestGetInfo;
var
  Mock: TMockTransport;
  GW: TGWProtocol;
  Info: TGWFirmwareInfo;
  Sent: TBytes;
begin
  Mock := TMockTransport.Create(SampleResponse, 3); // partial USB reads
  try
    GW := TGWProtocol.Create(Mock);
    try
      Info := GW.GetFirmwareInfo;
      Check((Info.Major = 1) and (Info.Minor = 6), 'Firmware version');
      Check(Info.IsMainFirmware, 'Main firmware flag');
      Check((Info.HardwareModel = 4) and (Info.HardwareSubmodel = 1), 'HW model');
      Check(Info.McuMHz = 216, 'MCU MHz');
      Check(Info.McuSramKB = 224, 'MCU SRAM');
      Check(Info.UsbBufferKB = 128, 'USB buffer');
      Check(Mock.BytesRemaining = 0, 'Unread data');
      Sent := Mock.Written;
      Check((Length(Sent) = 3) and (Sent[0] = 0) and
        (Sent[1] = 3) and (Sent[2] = 0), 'GET_INFO command bytes');
    finally
      GW.Free;
    end;
  finally
    Mock.Free;
  end;
end;

procedure ExpectProtocolError(const Response: TBytes);
var
  Mock: TMockTransport;
  GW: TGWProtocol;
  Raised: Boolean;
begin
  Raised := False;
  Mock := TMockTransport.Create(Response);
  try
    GW := TGWProtocol.Create(Mock);
    try
      try
        GW.GetFirmwareInfo;
      except
        on EGWProtocol do Raised := True;
      end;
    finally
      GW.Free;
    end;
  finally
    Mock.Free;
  end;
  Check(Raised, 'Expected protocol error');
end;

begin
  try
    TestGetInfo;
    ExpectProtocolError(TBytes.Create(0, 2)); // firmware says NO_INDEX
    ExpectProtocolError(TBytes.Create(12, 0)); // wrong command echo
    ExpectProtocolError(TBytes.Create(0, 0, 1, 6)); // truncated payload
    ExpectProtocolError(TBytes.Create(0)); // truncated ACK
    Writeln('PASS: GET_INFO framing, partial reads, decode, error paths');
  except
    on E: Exception do
    begin
      Writeln(StdErr, 'FAIL: ', E.Message);
      Halt(1);
    end;
  end;
end.
