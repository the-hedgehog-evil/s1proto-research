# s1proto-research
I document technical research on the Sonic 1 prototype: ROM verification, 68000 disassembly, retail and Sonic 2 comparisons, and controlled engine tests. This work examines prototype-specific data, code, timing, and resource constraints affecting the game's behavior.

## Research

- [Spikes, invincibility, and development history](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md) — my investigation of the prototype's star-piercing spikes, retail revisions, later Sonic 2 prototypes, and what the surviving evidence does and does not establish about developer intent. Research direction and contributor: [@buscachris](https://github.com/buscachris); analysis and drafting assisted by OpenAI Codex.

### Spike collision findings

| Finding | Evidence |
| --- | --- |
| **Sonic 1 prototype:** ordinary spikes (`$36`) bypass star invincibility and the post-hit timer on valid contact. The Marble Zone chained stomper's spike child checks both; crushing takes a separate path. | [Damage entry points](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#the-crucial-branch-how-damage-is-reached), [Marble Zone comparison](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#the-marble-zone-trap-is-a-meaningful-comparison) |
| **Original Sonic 1 retail:** the star protects against ordinary spikes, but the post-hit timer doesn't. When Sonic lands, his hurt routine ends while the timer is still active. A later reissue adds the timer check. | [Retail code and later reissue](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#control-case-the-later-sonic-1-reissue), [Worked examples](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#worked-examples-same-contact-different-branch) |
| **Early Sonic 2:** the August 21 build checks a shared star flag. By the September 14 build, ordinary spikes check the contacted player's star bit instead. The post-hit timer is still bypassed in Beta 4. | [August-to-September trace](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#the-star-check-changed-before-the-post-hit-fix) |
| **Sonic 2 Beta 5:** the original ROM adds six bytes (`4A 69 00 30 66 26`) to test the post-hit timer and return early if it is nonzero. The original Beta 4 and Beta 5 archive timestamps are 2 days, 19 hours, 40 minutes, 16 seconds apart. Beta 6-B retains the change. | [Archived hashes and addresses](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#binary-cross-check-the-fix-is-present-in-beta-5), [Fresh 68000 disassembly](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#fresh-68000-decode-isolate-the-six-byte-change) |
| **Moving spike platforms:** object `$76` calls the same helper as ordinary spikes for side contact, so the Beta 5 edit protects against those hits too. | [Both objects' call paths](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#the-same-six-byte-edit-also-affects-object-76) |
| **Rebuild trap:** the community Beta 4 rebuild differs from the archived original at 301,101 file offsets, but the 448-byte ordinary-spike section matches byte for byte. A match for one routine does not establish a match for the entire ROM. | [Original-versus-rebuild comparison](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#forensics-why-the-rebuild-was-a-source-trap) |

The archived code establishes what changed, not who wrote the change or why. The gameplay examples are code-derived predictions, not new emulator recordings. See the [claim audit](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#claim-by-claim-audit), [outside development records](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#what-the-outside-records-establish), and [reproduction checklist](sonic-devkit/research/SPIKE_COLLISION_RESEARCH.md#how-to-reproduce-and-extend-this-research).
