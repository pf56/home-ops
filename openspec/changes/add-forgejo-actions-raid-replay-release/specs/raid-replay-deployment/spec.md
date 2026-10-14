## MODIFIED Requirements

### Requirement: Release prerequisites are explicit
The deployment documentation SHALL require the trusted Forgejo Actions release workflow to successfully apply the source revision's database migration bundle before it publishes images eligible for Image Updater promotion. It SHALL require migrations made before image publication to remain compatible with the currently running application until the new rollout completes. It SHALL also require a Raid Replay source release that safely processes trusted forwarded headers before public traffic is enabled.

#### Scenario: Schema-changing release is prepared
- **WHEN** an authorized release workflow prepares to publish a release with a pending database migration
- **THEN** it completes the migration successfully before publishing either Web or Worker image for Image Updater promotion

#### Scenario: Image rollout cannot complete after migration
- **WHEN** a compatible migration succeeds but Image Updater or Argo CD cannot complete the new image rollout
- **THEN** the previously running application continues to operate against the expanded schema

#### Scenario: Public tunnel is enabled
- **WHEN** an operator enables the Pangolin resource for the public origin
- **THEN** the documented procedure requires verification that forwarded HTTPS scheme and host produce the registered Battle.net and Warcraft Logs callback URLs
