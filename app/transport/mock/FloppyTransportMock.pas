unit FloppyTransportMock;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, FloppyTransport;

type
  { Strict deterministic byte stream. No hardware and no operating-system APIs.
    Load a response, then verify the exact bytes transmitted by the client. }
  TMockTransport = class(TFloppyTransport)
  private
    FResponse: TBytes;
    FWritten: TBytes;
    FPosition: Integer;
    FMaxReadChunk: Integer;
  public
    constructor Create(const Response: TBytes; MaxReadChunk: Integer = 0);
    procedure WriteBytes(const Data: TBytes); override;
    function ReadBytes(Count: Integer): TBytes; override;
    property Written: TBytes read FWritten;
    function BytesRemaining: Integer;
  end;

implementation

constructor TMockTransport.Create(const Response: TBytes; MaxReadChunk: Integer);
begin
  inherited Create;
  FResponse := Copy(Response, 0, Length(Response));
  FMaxReadChunk := MaxReadChunk;
  FPosition := 0;
end;

procedure TMockTransport.WriteBytes(const Data: TBytes);
var
  OldLen, N: Integer;
begin
  OldLen := Length(FWritten);
  N := Length(Data);
  SetLength(FWritten, OldLen + N);
  if N > 0 then
    Move(Data[0], FWritten[OldLen], N);
end;

function TMockTransport.ReadBytes(Count: Integer): TBytes;
var
  N: Integer;
begin
  if Count < 0 then
    raise EFloppyTransport.Create('Negative read size');
  N := Length(FResponse) - FPosition;
  if N > Count then N := Count;
  if (FMaxReadChunk > 0) and (N > FMaxReadChunk) then
    N := FMaxReadChunk;
  Result := Copy(FResponse, FPosition, N);
  Inc(FPosition, N);
end;

function TMockTransport.BytesRemaining: Integer;
begin
  Result := Length(FResponse) - FPosition;
end;

end.
