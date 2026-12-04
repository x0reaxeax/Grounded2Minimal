// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2025 x0reaxeax

#ifndef _GROUNDED2_MINIMAL_HTTP_REMOTE_HPP
#define _GROUNDED2_MINIMAL_HTTP_REMOTE_HPP

namespace HttpRemote {
    // Starts a background HTTP server for phone/LAN remote control.
    // Serves editable UI files from remote-web/ next to the DLL
    // (repo layout: tools/remote-web). Optional override: [HttpRemote] UiRoot=
    // alongside /api/* so http://HOST:PORT/?t=TOKEN works without serve.ps1.
    // Default: enabled on port 8765. Override via G2MinimalConfig.ini:
    //   [HttpRemote] Enabled=0|1
    //   [HttpRemote] Port=8765
    //   [HttpRemote] UiRoot=   (optional; leave empty for auto-discover)
    bool Initialize(void);

    void Stop(void);

    bool IsRunning(void);
}

#endif // _GROUNDED2_MINIMAL_HTTP_REMOTE_HPP
