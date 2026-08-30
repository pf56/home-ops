## ADDED Requirements

### Requirement: Internal Forgejo Git source
The self-managing Argo CD Application, root Application, and root ApplicationSets SHALL use the `home-ops` repository through the internal Forgejo SSH endpoint at `git.internal.paulfriedrich.me` on port 2222. The Argo CD SSH known-host configuration SHALL trust that endpoint's host key.

#### Scenario: Home Argo chart is rendered after migration
- **WHEN** the home Argo chart is rendered after the Forgejo cutover
- **THEN** its self-managing and root Applications reference the Forgejo SSH repository endpoint
- **THEN** its SSH known-host configuration identifies Forgejo at port 2222

#### Scenario: Root ApplicationSets are generated after migration
- **WHEN** the root application source is rendered after the Forgejo cutover
- **THEN** the infrastructure and application ApplicationSets use the Forgejo SSH repository endpoint for discovery and generated application sources
