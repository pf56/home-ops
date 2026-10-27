# Proposal

## Why

Home Assistant's certificate renewal failed while its IoT-subnet DNS requests were redirected to the router's internal resolver, and succeeded after that redirect was temporarily removed. Home Assistant needs to resolve public DNS directly for its Cloudflare DNS-01 workflow, while other IoT clients should retain the router's DNS interception and audit behavior.

## What Changes

- Restore the router's TCP and UDP port-53 redirects for IoT clients, with an exception for Home Assistant at `10.0.40.3`.
- Specify that Home Assistant's DNS queries are not redirected, while other IoT clients continue to use the router resolver.
- Include verification for both the exception and the continued redirect behavior for other IoT clients.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `iot-dns-audit`: narrow the plaintext DNS interception requirement to exclude Home Assistant while retaining it for other IoT clients.

## Impact

- `nix/hosts/router/_firewall.nix` NAT PREROUTING rules.
- Existing `iot-dns-audit` behavior and its operator verification.
- Home Assistant DNS resolution and Cloudflare certificate renewal.
