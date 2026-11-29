# Continuous Rootspan and Works terrain increment

The opening scene now extends to 12,000 world pixels. Rootspan's required path
climbs two 32-pixel root terraces into the canopy, descends to a water garden,
then rises to the Works service deck. These rises are below the measured full
jump apex (52.6 pixels). The pre-existing Warden exit gate remains authoritative;
the old boundary at 8,800 is removed only to join the authored terrain.

Stable atlas landmarks added: ROT-BRIDGE, ROT-CANOPY, ROT-GARDEN, ROT-EAST,
REL-WORK, REL-RELAY, REL-DRAIN. REL-WORK is a real rest/checkpoint at x10500.
It participates in the existing canonical nested save rather than a second ledger.

P03 at the Works has physical source and relay diverters and a receiver. Route
source to service relay, relay to footbridge receiver, then verify. Wrong receiver
tests spend no EE and change no permanent flags. Completion saves WORKS_POWER and
raises the bridge over the service channel. The lower channel has recovery stairs
on both banks. Permanent completion is reapplied after loading. The archiving
route stops at the current terrain boundary; this increment does not implement
Survey Vault, optional bosses, all Rootspan secrets, or the whole campaign.

Verified: continuous_rootspan_runner drives the real player from the post-Warden
approach through the canopy, checkpoint, incorrect circuit test, correct routing,
restored bridge, and return route without wall jumps or replacing Aster. It saves
and reloads Works power. Completion: CONTINUOUS_ROOTSPAN failures=0. The existing
37 contract tests also pass. Optional upper shelves still need a separate route
review; the main tested route does not rely on them.
