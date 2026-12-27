# Roadmap

## Phase 0 — Architecture and Windows feasibility

- [x] Create repository and document core requirements.
- [x] Identify the host-default-route regression as a critical design risk.
- [x] Confirm from Microsoft documentation that ICS can select public/private connections and that NCM_TUNNEL is among the potentially shareable media types.
- [x] Add a read-only ICS/network inventory probe.
- [ ] Run the inventory on the target Windows 11 machine and identify the actual Wintun and hotspot interfaces.
- [ ] Prototype whether Windows ICS / Mobile Hotspot can use a Wintun adapter as its upstream without changing the host default route.
- [ ] Confirm supported desktop control surfaces for hotspot configuration and client enumeration.
- [ ] Confirm tun2socks SOCKS5 TCP and UDP behavior, process lifecycle, and redistribution terms.
- [ ] Write a reversible network-state capture/restore prototype.

## Phase 1 — Minimal TCP prototype

- [ ] Create WPF application shell and configuration model.
- [ ] Validate SOCKS5 endpoint and optional credentials.
- [ ] Create and configure a dedicated Wintun adapter.
- [ ] Start tun2socks with an explicit physical egress interface.
- [ ] Connect hotspot/ICS traffic to the tunnel without changing the host default route.
- [ ] Verify client TCP traffic and DNS.
- [ ] Implement reliable stop and rollback.

## Phase 2 — Safety and usability

- [ ] Add fail-closed firewall enforcement scoped to hotspot traffic.
- [ ] Add proxy/tunnel health monitoring and recovery.
- [ ] Persist settings securely where credentials are involved.
- [ ] Add clear diagnostics and exportable logs.
- [ ] Show connected clients where supported by Windows.

## Phase 3 — UDP and packaging

- [ ] Validate SOCKS5 UDP ASSOCIATE against multiple proxy implementations.
- [ ] Add UDP support or clearly report limitations.
- [ ] Build self-contained Windows x64 package.
- [ ] Add installer, signed binaries where required, and license notices.
- [ ] Run Windows 10 and Windows 11 end-to-end test matrix.

## Release gate

No release should be marked functional until a physical Windows 10/11 test confirms: host connectivity is unchanged, hotspot clients are proxied, DNS does not leak, tunnel failure does not allow direct traffic, and stop restores the original network state.
