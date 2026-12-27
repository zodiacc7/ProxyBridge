# ICS feasibility probe

## Why this probe exists

Microsoft's documented ICS API supports choosing one public connection and one or more private connections. Microsoft's shared-connection guidance explicitly lists NCM_TUNNEL as a potentially shareable media type, provided the connection does not have the NCCF_INCOMING_ONLY characteristic. This makes a Wintun-backed ICS public connection a testable hypothesis, not a proven behavior.

References:
- https://learn.microsoft.com/en-us/previous-versions/windows/desktop/ics/shared-connections
- https://learn.microsoft.com/en-us/windows/win32/api/netcon/ne-netcon-netcon_mediatype
- https://learn.microsoft.com/en-us/windows/win32/api/netcon/ne-netcon-netcon_characteristic_flags
- https://learn.microsoft.com/en-us/windows/win32/api/netcon/nf-netcon-inetsharingconfiguration-enablesharing

## Read-only inventory

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\ics-probe.ps1
```

The script reads:
- Network adapters and interface GUIDs.
- IPv4 and IPv6 default routes.
- ICS connection names, media types, characteristics, and current sharing state.
- Whether a connection appears eligible under Microsoft's documented media-type and incoming-only checks.

It does not enable/disable ICS, change routes, modify DNS, change firewall rules, or start/stop Mobile Hotspot. Run it before any prototype mutation. The initial inventory can be collected without deliberately changing the network; if COM access is denied, rerun in an elevated PowerShell window and report that fact.

## Prototype sequence

1. Save the read-only inventory as the baseline.
2. Confirm that the Wintun adapter is enumerated by the ICS COM API.
3. Confirm its media type and characteristics. Do not assume it is NCM_TUNNEL until observed.
4. Confirm the Wi-Fi Direct / Mobile Hotspot private interface is enumerated and identify it by GUID.
5. In a separate, explicitly approved mutation test, configure Wintun as the sole public connection and the hotspot interface as private.
6. Verify that the host's IPv4 and IPv6 default routes remain unchanged.
7. Verify that only hotspot-client traffic appears on the TUN interface.
8. Test DNS forwarding and fail-closed behavior before enabling general client access.
9. Disable only the ICS state created by the test and compare the post-test inventory with the baseline.

## Stop conditions

Stop immediately and restore the baseline if:
- The host's default route changes.
- The host loses ordinary physical connectivity.
- Client traffic escapes through the physical adapter.
- The test cannot identify which ICS connection it owns.
- Cleanup cannot prove that the original sharing state was restored.

## Interpretation

A successful eligibility check only means the adapter passes the documented ICS metadata checks. It does not prove that the current Windows Mobile Hotspot implementation will forward client packets through that adapter. End-to-end packet capture and real client tests are required.
