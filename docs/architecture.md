# Architecture and network design

## Goal

Forward IP traffic from Wi-Fi hotspot clients through a SOCKS5 proxy already listening on the Windows host, normally at `127.0.0.1:<port>`. The host itself should continue using its ordinary physical/default network connection.

## Proposed data path

```text
Phone / client
    |
    | Wi-Fi
    v
Windows Mobile Hotspot
    |
    | ICS / forwarding
    v
Dedicated upstream path for hotspot traffic
    |
    v
TUN adapter + tun2socks
    |
    | SOCKS5 CONNECT / UDP ASSOCIATE (if supported)
    v
Local proxy client on 127.0.0.1:<port>
    |
    v
Remote network
```

This is a target architecture, not a verified implementation.

## Critical routing decision

Do not install a system-wide default route through the TUN adapter as the first implementation. Standard tun2socks Windows examples show assigning an address to Wintun and adding a default route through it. That is useful for a full-device VPN, but it can capture the host's own traffic and recreate the failure observed in an earlier prototype.

The preferred experiment is to make the TUN adapter the *upstream interface used by ICS for the hotspot*, while leaving the host's physical default route untouched. This must be validated on real Windows 10/11 systems: Mobile Hotspot's selected upstream adapter, ICS behavior with a TUN interface, packet forwarding, DNS, and teardown are all potential compatibility risks.

If Windows ICS cannot reliably use the TUN adapter as the upstream, evaluate a WFP-based per-interface forwarding design before considering any global route changes. Do not silently fall back to routing all host traffic through the tunnel.

## Components under evaluation

### Desktop application

- C# / WPF
- Runs unelevated for UI where possible and requests elevation only for network operations.
- A session coordinator owns startup, health monitoring, and reverse-order cleanup.
- Configuration is validated before any system changes are made.

### TUN interface

Wintun is the leading candidate. It is a Layer 3 TUN driver for Windows and is distributed as a side-by-side DLL. Its architecture, supported Windows versions, signing, and redistribution terms must be checked for the exact release used.

### Packet-to-proxy engine

The first candidate is `xjasonlyu/tun2socks`. Its documentation describes forwarding TCP/UDP packets from a TUN device to a proxy and documents a Windows Wintun mode. Its SOCKS5 UDP behavior must be tested against real proxy clients; UDP support depends on the upstream SOCKS5 server supporting UDP ASSOCIATE or a compatible encapsulation.

### Hotspot and ICS

The Windows `NetworkOperatorTetheringManager` API exposes tethering controls and client information, but Microsoft documents important access restrictions: the API is intended for mobile operator apps and specially privileged UWP apps. It must not be assumed available to an ordinary desktop WPF application.

The practical implementation must compare supported Windows controls (including documented command-line/system interfaces and ICS COM APIs) and verify that it can select the intended upstream adapter, set SSID/password, enumerate clients, and reliably stop/restore sharing.

### DNS

DNS from hotspot clients must follow the tunnel path. The design must avoid sending client DNS queries directly over the physical interface. Test both ordinary UDP DNS and TCP fallback, and account for DNS-over-HTTPS behavior in client applications.

### Fail-closed behavior

- If the SOCKS5 endpoint fails its health check, do not start sharing.
- If the tunnel process exits or the proxy becomes unavailable, block hotspot forwarding until recovery or explicit stop.
- Do not apply a broad firewall rule that blocks the host's own traffic.
- Record original interface, route, DNS, firewall, and ICS state before changing anything.
- Cleanup must restore only settings owned by this application and must be safe to run more than once.

## Required validation scenarios

1. Start and stop with a working local SOCKS5 endpoint.
2. Verify host browsing remains on the physical connection.
3. Verify a hotspot client reaches an IP test endpoint through the proxy.
4. Verify DNS resolution from the client and check for DNS leaks.
5. Stop the proxy while a client is connected; direct fallback must not occur.
6. Kill the app and tunnel process; verify fail-closed behavior and recoverable cleanup.
7. Test sleep/resume, Wi-Fi adapter reconnect, and hotspot restart.
8. Test SOCKS5 authentication.
9. Test UDP separately and report unsupported behavior clearly.
10. Verify no stale routes, DNS settings, firewall rules, or ICS configuration remain after stop.

## References

- Wintun: https://github.com/WireGuard/wintun
- tun2socks documentation: https://xjasonlyu.github.io/tun2socks/docs/
- tun2socks Windows example: https://xjasonlyu.github.io/tun2socks/docs/getting-started/examples/
- tun2socks releases: https://github.com/xjasonlyu/tun2socks/releases
- Microsoft tethering API namespace and restrictions: https://learn.microsoft.com/en-us/uwp/api/windows.networking.networkoperators
- Microsoft tethering access point configuration: https://learn.microsoft.com/en-us/uwp/api/windows.networking.networkoperators.networkoperatortetheringaccesspointconfiguration

## Decision log

| Decision | Current position | Status |
|---|---|---|
| UI | C# / WPF | Proposed |
| TUN driver | Wintun | Candidate |
| Packet engine | xjasonlyu/tun2socks | Candidate |
| Hotspot control | ICS / Mobile Hotspot integration | Needs Windows prototype |
| Routing | Per-hotspot upstream; no host-wide default route | Mandatory constraint |
| TCP | Required | Not implemented |
| UDP | Desired; capability-dependent | Not implemented |
| DNS leak prevention | Required | Not implemented |
| Kill switch | Required | Not implemented |
