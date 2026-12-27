# ProxyBridge

ProxyBridge is a Windows 10/11 application that shares an existing local SOCKS5 proxy connection with devices connected to Windows Mobile Hotspot. Client devices should not need individual proxy configuration.

## Planned user experience

- Enter the local SOCKS5 port; the host defaults to `127.0.0.1`.
- Optionally configure SOCKS5 credentials in Advanced settings.
- Set the hotspot SSID and password.
- Test the proxy before starting the hotspot.
- Start and stop the complete sharing session from one application.
- Show tunnel, proxy, DNS, and hotspot status, plus connected clients where Windows exposes that information.

## Important design constraint

A SOCKS5 proxy is not an IP gateway. ProxyBridge must provide a TUN-based packet-to-proxy path and correctly connect that path to Windows Internet Connection Sharing (ICS) / Mobile Hotspot. Merely enabling ICS or setting a system proxy is not sufficient.

The host computer's own default route must remain unchanged. The design must also prevent hotspot client traffic from escaping directly when the proxy or tunnel fails.

## Current development status

This repository is at the architecture and prototype-planning stage. No working tunnel, hotspot controller, installer, or release has been implemented yet. Network behavior will not be described as supported until it has been tested on Windows 10 and Windows 11.

See [Architecture](docs/architecture.md), [Roadmap](docs/roadmap.md), and the [ICS feasibility probe](docs/ics-prototype.md). The read-only inventory script is [tools/ics-probe.ps1](tools/ics-probe.ps1).

## Target platform

- Windows 10 and Windows 11
- x64 first; ARM64 can be evaluated later
- .NET 10 LTS / WPF for the desktop application

## Development principles

1. Preserve the host's normal network connectivity.
2. Keep the hotspot subnet and tunnel subnet separate.
3. Save and restore every network setting changed by the application.
4. Fail closed: loss of the tunnel must not expose direct client internet access.
5. Verify cleanup after normal stop, errors, and forced process termination.
6. Bundle required runtime components so users do not need Python or a separate proxy client.

## License

Not selected yet. Third-party components will be reviewed for license and redistribution requirements before packaging.
