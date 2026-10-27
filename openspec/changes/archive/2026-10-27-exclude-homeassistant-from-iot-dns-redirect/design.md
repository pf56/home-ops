# Design

## Context

See proposal.md for motivation. The router currently has an empty `ip nat` PREROUTING chain after the operator temporarily removed the two IoT DNS redirect rules. The prior rules matched all TCP and UDP port-53 traffic from `10.0.40.0/24`. The existing `IOT-WAN` policy permits Home Assistant's outbound traffic, so bypassing the redirect lets its DNS packets use their configured external resolver. See the spec delta for required behavior.

## Goals / Non-Goals

**Goals:**
- Restore DNS interception for IoT clients other than Home Assistant.
- Let Home Assistant (`10.0.40.3`) bypass only the router's port-53 destination NAT redirect.
- Keep the exception explicit for both UDP and TCP DNS.

**Non-Goals:**
- Change DNS policy for other IoT devices, encrypted DNS controls, router resolver behavior, or certificate configuration.
- Add a separate host-specific firewall policy or alter Home Assistant's configured resolver.

## Decisions

- Match the two restored redirect rules only when the source is in `10.0.40.0/24` and is not `10.0.40.3`. This keeps the exception scoped to the existing redirect and avoids changing unrelated NAT behavior.
- Preserve separate TCP and UDP redirect rules, as in the existing configuration, so both conventional DNS transports retain the same policy.
- Keep Home Assistant's DNS exception independent from the IoT WAN allow policy: the current policy already allows Home Assistant outbound, and the desired difference is only whether its port-53 packets are destination-NAT redirected.

## Risks / Trade-offs

- [Home Assistant may still use the router resolver if its own resolver configuration points there] -> Verify its effective resolver path and test a public DNS lookup after deployment.
- [A broad or misplaced exception could bypass interception for other IoT clients] -> Verify both TCP and UDP behavior from Home Assistant and at least one other IoT client.
- [Direct external DNS resolution relies on the configured public resolver being reachable] -> Confirm a lookup succeeds and then confirm certificate renewal succeeds.

## Migration Plan

Restore the two IoT PREROUTING redirects with the Home Assistant source excluded. Validate the generated ruleset and deploy through the repository's normal router configuration workflow. Verify that Home Assistant's DNS query to a public resolver is not redirected and renewal works; verify that another IoT client's port-53 query remains redirected and audited. To roll back, remove the restored redirect rules, returning to the temporary state where IoT clients are not intercepted.
