# Initial technology decisions

## Desktop framework

Use WPF on .NET 10 LTS. .NET 8 and .NET 9 reached end of support in November 2026; .NET 10 is the current LTS line and is supported through November 2028.

Reference: https://dotnet.microsoft.com/en-us/platform/support/policy

## Network engine

- Wintun remains the candidate TUN driver.
- xjasonlyu/tun2socks remains the candidate packet-to-proxy engine.
- Neither dependency is bundled yet.
- No Windows routing or ICS automation has been implemented yet.

## Hotspot routing

The application must not add a host-wide default route through Wintun as a shortcut. First validate a design where ICS uses the tunnel as the hotspot's upstream while the host retains its physical default route. If that cannot be made reliable, investigate interface-scoped forwarding with Windows Filtering Platform (WFP).

## UI status

The WPF project is only a shell. It intentionally has no start/stop controls until they can be connected to a safe, transactional network-session implementation.
