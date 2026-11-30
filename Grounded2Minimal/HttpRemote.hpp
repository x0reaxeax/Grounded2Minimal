// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2025 x0reaxeax

#ifndef _GROUNDED2_MINIMAL_HTTP_REMOTE_HPP
#define _GROUNDED2_MINIMAL_HTTP_REMOTE_HPP

namespace HttpRemote {
    // Starts a background HTTP server for phone/LAN remote control.
    // Default: enabled on port 8765. Override via G2MinimalConfig.ini:
    //   HttpRemote=0|1
    //   HttpRemotePort=8765
    bool Initialize(void);

    void Stop(void);

    bool IsRunning(void);
}

#endif // _GROUNDED2_MINIMAL_HTTP_REMOTE_HPP
