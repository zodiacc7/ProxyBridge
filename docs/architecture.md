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
    | ICS private connection
    v
ICS NAT / forwarding
    |
    | ICS public connection
    v
Wintun TUN adapter
    |
    v
tun2socks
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

The preferred experiment is to make the TUN adapter the *public connection used by ICS for the hotspot*, while the hotspot's Wi-Fi interface is the private connection. The host's physical default route must remain untouched.

Microsoft's documented ICS API exposes public/private connection selection. Its shared-connections guidance lists NCM_TUNNEL as a potentially shareable media type, provided the connection does not have the NCCF_INCOMING_ONLY characteristic. Wintun may or may not be exposed by Windows as an eligible NCM_TUNNEL connection on a particular system; this must be measured, not assumed.

The repository includes a read-only inventory script at `tools/ics-probe.ps1`. See [ICS feasibility probe](ics-prototype.md). It inspects adapter metadata, default routes, and ICS connection state without changing the network.

This documented API path is promising but does not prove that Mobile Hotspot will forward client traffic through Wintun on every supported Windows build. The next step is a reversible, real-machine prototype with packet capture and before/after route checks.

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

The `NetworkOperatorTetheringManager` API is restricted to mobile operator apps and specially privileged UWP apps; it must not be assumed available to an ordinary desktop WPF application.

The practical implementation will evaluate the documented ICS COM API for selecting the public and private connections. Hotspot start/stop, SSID/password configuration, and client enumeration remain separate compatibility questions and must be tested on Windows 10/11.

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
- ICS shared connections: https://learn.microsoft.com/en-us/previous-versions/windows/desktop/ics/shared-connections
- ICS API overview: https://learn.microsoft.com/en-us/previous-versions/windows/desktop/ics/internet-connection-sharing-and-internet-connection-firewall-interfaces
- WFP overview: https://learn.microsoft.com/en-us/windows/win32/fwp/about-windows-filtering-platform

## Decision log

| Decision | Current position | Status |
|---|---|---|
| UI | C# / WPF | Proposed |
| TUN driver | Wintun | Candidate |
| Packet engine | xjasonlyu/tun2socks | Candidate |
| Hotspot control | ICS COM API + Windows Mobile Hotspot | Feasibility prototype required |
| Routing | ICS public connection = TUN; no host-wide default route | Mandatory constraint |
| TCP | Required | Not implemented |
| UDP | Desired; capability-dependent | Not implemented |
| DNS leak prevention | Required | Not implemented |
| Kill switch | Required | Not implemented |
