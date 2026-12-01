# Floppy architecture — experimental native controller

## Goal

Keep the existing Lazarus GUI and `gw.exe` integration operational while a
native, **userspace** Greaseweazle controller is developed and verified.
No Greaseweazle board is needed for the initial protocol tests.

This work does **not** implement a Windows kernel driver or replace the
Greaseweazle firmware. The board remains responsible for real-time floppy
signals. Windows 10/11 normally exposes Greaseweazle via the built-in
`usbser.sys` CDC driver.

## Source boundaries

- `app/gui/`: future LCL forms/frames (the legacy forms remain at app root).
- `app/services/`: application operations such as capture and verify.
- `app/core/`: hardware-neutral contracts and disk data models.
- `app/formats/`: images, flux encodings, filesystems.
- `app/protocols/greaseweazle/`: protocol framing, ACKs, firmware metadata.
- `app/transport/`: byte streams; `mock/` is hardware-free.
- `app/infrastructure/`: configuration, process bridge, logging (later).

These are responsibility boundaries, not a mandatory strictly linear pipeline.
An image-only operation must not require USB or a floppy drive.

## Slice 1: GET_INFO without hardware

Implemented:
- Abstract byte transport: `app/transport/FloppyTransport.pas`.
- Deterministic fake stream: `app/transport/mock/FloppyTransportMock.pas`.
- Read-only `GET_INFO` firmware page (command 0, length 3, page 0):
  `app/protocols/greaseweazle/FloppyGWProtocol.pas`.
- Tests: `tests/gw_mock_test.lpr`.

Test on a machine with Free Pascal 3.x installed (no board needed):

```powershell
cd tests
fpc -Fu../app/transport -Fu../app/transport/mock -Fu../app/protocols/greaseweazle gw_mock_test.lpr
./gw_mock_test
```

This initial increment has **not** been hardware-validated. The mock tests
verify framing and decoding but cannot establish serial electrical, timeout,
firmware initialization, or physical-drive correctness.

## Next steps

1. Run mock tests locally and capture compile/runtime outcomes.
2. Add a Windows COM transport with explicit timeouts and lifecycle semantics.
3. Validate a *read-only* GET_INFO result on hardware, comparing `gw info`.
4. Only then add drive selection, motor, seek, flux and write operations.
5. Extract old GUI code gradually without changing its tested behavior.

## Primary protocol references

- https://github.com/keirf/greaseweazle-firmware/blob/master/inc/cdc_acm_protocol.h
- https://github.com/keirf/greaseweazle/blob/master/src/greaseweazle/usb.py

Never issue a new protocol command until the previous command and all its
response bytes have been consumed. The original CLI remains a fallback until
the native implementation reaches verified parity.
