unit FloppyTransport;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  EFloppyTransport = class(Exception);

  { An already-open byte stream. A read may return fewer bytes than requested.
    A zero-length read signals timeout/disconnect and must be treated as failure.
    Transport owns neither protocol framing nor disk semantics. }
  TFloppyTransport = class
  public
    procedure WriteBytes(const Data: TBytes); virtual; abstract;
    function ReadBytes(Count: Integer): TBytes; virtual; abstract;
  end;

implementation
end.
