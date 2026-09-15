## Purpose

Constrain Raid Replay and its public tunnel to the minimum ingress and egress connectivity required for application operation.

## ADDED Requirements

### Requirement: Web workload network isolation
The Raid Replay Web workload SHALL accept application traffic only from the Newt tunnel and SHALL allow egress only to cluster DNS, its PostgreSQL Service, `de-s3.storage.bunnycdn.com`, Warcraft Logs, and the Battle.net OAuth and European profile API endpoints over their required ports.

#### Scenario: Web connects to an approved dependency
- **WHEN** the Web workload resolves and connects to an approved database, object-storage, Warcraft Logs, or Battle.net dependency
- **THEN** the network policy permits the connection

#### Scenario: Web connects to an unapproved external destination
- **WHEN** the Web workload attempts an external connection outside its approved dependency set
- **THEN** the network policy denies the connection

### Requirement: Worker workload network isolation
The Raid Replay Worker workload SHALL accept no application ingress and SHALL allow egress only to cluster DNS, its PostgreSQL Service, `de-s3.storage.bunnycdn.com`, and Warcraft Logs over their required ports.

#### Scenario: Worker imports a report
- **WHEN** the Worker processes a Warcraft Logs import
- **THEN** the network policy permits Worker access to PostgreSQL, `www.warcraftlogs.com`, and `de-s3.storage.bunnycdn.com`

#### Scenario: Worker contacts a Battle.net endpoint
- **WHEN** the Worker attempts to connect to a Battle.net endpoint
- **THEN** the network policy denies the connection

### Requirement: Newt backend allowance is scoped
The Newt Cilium policy SHALL permit the tunnel workload to reach only the Raid Replay Web Service on its HTTP port in addition to its existing required destinations. It SHALL not permit Newt access to the Raid Replay Worker or PostgreSQL workloads.

#### Scenario: Public request is tunneled
- **WHEN** Pangolin forwards a request for `raid-dev.0x10d.tech` through Newt
- **THEN** Newt can connect to the Raid Replay Web Service on its HTTP port

#### Scenario: Tunnel targets a non-Web workload
- **WHEN** Newt attempts to connect to the Raid Replay Worker or PostgreSQL workload
- **THEN** the Cilium policy denies the connection
