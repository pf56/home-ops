# Spec Delta

## MODIFIED Requirements

### Requirement: The router SHALL capture plaintext DNS sent to external resolvers
The router SHALL redirect TCP and UDP destination port 53 traffic arriving from `10.0.40.0/24` to its local resolver before it can be forwarded toward the WAN, except traffic originating from the Home Assistant host at `10.0.40.3`. Redirected requests SHALL retain their client source IPv4 address for audit attribution. Home Assistant DNS requests SHALL follow their configured resolver path without this router redirect.

#### Scenario: IoT client uses a hard-coded public resolver
- **WHEN** an IoT client other than Home Assistant sends a TCP or UDP DNS query on port 53 to an external resolver address
- **THEN** the router resolves the request locally and Loki contains an audit record with the IoT client's source IPv4 address and requested FQDN

#### Scenario: Home Assistant uses a public resolver for DNS-01 zone discovery
- **WHEN** Home Assistant at `10.0.40.3` sends a TCP or UDP DNS query on port 53 to an external resolver address
- **THEN** the router does not redirect the query, allowing it to follow the configured resolver path

#### Scenario: Home Assistant DNS requests the router directly
- **WHEN** Home Assistant at `10.0.40.3` sends a TCP or UDP DNS query directly to the router's resolver
- **THEN** the router resolver handles the request normally
