# Were Sonic's spikes meant to be more dangerous?

**Research direction and contributor:** [CJ Busca (@buscachris)](https://github.com/buscachris). Analysis and drafting were assisted by OpenAI Codex. The prototype ceiling-trap behavior discussed below is my observation; the code comparison is a static reading of the linked community disassemblies. I have not independently rerun all of the described gameplay scenarios for this article.

I think the early spikes may have been designed to be exceptionally dangerous. The difference between a Marble Zone ceiling trap and ordinary spikes is a real reason to investigate: the game already has a way for a spiked hazard to respect invincibility. The code shows a specific difference in how the hazards enter the damage routine. It does **not**, by itself, tell us whether that difference was a deliberate rule, an unfinished implementation, or an oversight.

## Claim-by-claim audit

“Verified” below means the relevant control flow was traced in a pinned disassembly. It does not mean the scenario was played on a verified ROM, or that community symbol names are original Sega documentation.

| Claim | Finding | What to check |
| --- | --- | --- |
| 1. A star monitor and post-hit flashing are distinct protections. | **Verified.** The star monitor writes `v_invinc` and `invtime`; the hurt action writes `flashtime`. The general damage entry checks both before applying damage. | [Prototype monitor](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/26%2C%202E%20Monitors%20and%20Power-Ups.asm#L297-L311), [damage gates](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L279-L311), [timer write](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L322-L342). |
| 2. Ordinary Sonic 1 prototype spikes bypass both. | **Verified for an eligible contact and `FixBugs=0`.** The star and flash tests are optional additions; the spike call goes straight to `HurtSonic`. A shield or rings can still change the outcome. | [Build switch](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/main.asm#L5-L15), [spike entry](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/36%20Spikes.asm#L91-L115), [damage action](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L310-L355). |
| 3. Marble Zone's spiked child differs from ordinary spikes, and crushing differs from both. | **Verified for the chained-stomper code; specific gameplay observation remains unreplicated here.** The spike child enters general contact damage. The solid main block can call `KillSonic` separately when it meets its crush conditions. | [Spike child](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/31%20MZ%20Chained%20Stompers.asm#L80-L108), [dispatch](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L150-L163), [crush](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/31%20MZ%20Chained%20Stompers.asm#L132-L151). |
| 4. Original Sonic 1 retail added the star check but left a repeat-hit window. | **Verified for `Revision=0/1` with `FixBugs=0`.** The spike path tests the star flag and hurt routine, not the flash timer. Landing restores normal control and sets the timer to 120, so the routine gate and flash timer can disagree. | [Revision settings](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/sonic.asm#L12-L22), [spike path](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/36%20Spikes.asm#L111-L148), [landing](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/01%20Sonic.asm#L1835-L1850). |
| 5. Sonic 2 inherited the repeat-hit path, then changed it. | **Verified in the examined sources.** Nick Arcade, Simon Wai, and Beta 4 check the star state but skip the post-hit gate on ordinary spikes. The examined retail helper checks both. Simon Wai uses a shared star flag at this entry; Beta 4 and retail check the contacted player's state. | [Nick Arcade](https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/blob/2a14c39a95549d9c52679fac4d5888c13be3ae9d/s2.asm#L6984-L7003), [Simon Wai](https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/blob/b14413cb06c8649660f110be3fe2d88d9c9a189b/s2b.asm#L14629-L14651), [Beta 4](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcd0a4d875a9b8f7/objects/obj_0x36.asm#L129-L145), [retail](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L29583-L29604). |
| 6. The ordinary-spike timer check appeared by Beta 5. | **Verified from hash-matched ROMs.** Absent in Sep. 14 and Beta 4; present in Beta 5 and Beta 6-B. This establishes the transition between the checked Sep. 18 and Sep. 21 builds, not the exact edit date or the first internal build. | [Beta 4 build record](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_18%2C_1992_prototype_-_Beta_4%29), [Beta 5 build record](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_21%2C_1992_prototype_-_Beta_5%29), and the binary trace below. |
| 6a. Two stacked ordinary spike rows can behave differently in the prototype and Rev 00. | **Different code paths verified; exact setup still needs a frame trace.** The prototype upper row can cancel upward movement without calling normal spike damage. Rev 00 can mark the player grounded on the lower row, then kill directly if the upper row sees a stationary underside overlap. This is not the repeat-hit bug, and neither build has a verified dedicated impalement state in the examined routines. | [Stacked-spike comparison, example, and trace plan](#two-spike-rows-pinning-versus-a-lethal-crush). |
| 7. The prototype behavior was intentional, or Sega directed Naka's explanation. | **Not established.** Separate code paths and a later revision show different behavior, not why it was designed that way. The reported interview concerns the retail repeat-hit bug, not necessarily the prototype's star bypass. No matched contemporary directive or development note was identified. | [2012 disc catalog](https://ndlsearch.ndl.go.jp/books/R100000002-I023601118), [circulating excerpt](https://www.youtube.com/watch?v=5B-3ol8ZdgA), and the interview limits below. |

## First, two kinds of protection

The **star monitor's invincibility** is a power-up tracked by an invincibility flag. **Post-hit flashing** is a separate, temporary protection timer after damage. A hazard can respect one and bypass the other. Calling both effects “invincibility” hides an important distinction in the evidence.

| Build and hazard | Star power-up | Post-hit flashing | Evidence |
| --- | --- | --- | --- |
| Sonic 1 prototype, ordinary solid spikes, object `$36` | Its direct damage path does not check the star flag. | The same path does not check the flashing timer. | Prototype [spike object](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/36%20Spikes.asm#L90-L116) and [general damage handler](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L276-L311) (Filter011, n.d.). |
| Sonic 1 retail Rev 00 and Rev 01, ordinary spikes | The star flag is checked. | The ordinary builds do not check the flashing timer at the spike damage entry; another hurt-state check still limits when a repeat hit can happen. | Retail [spike object and revision branches](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/36%20Spikes.asm#L111-L145) (Sonic Retro, n.d.). |
| Sonic 2 Nick Arcade prototype, ordinary spikes | The star flag is checked. | The spike path does not check the flashing timer; a hurt-state check still applies. | Nick Arcade [spike routine](https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/blob/2a14c39a95549d9c52679fac4d5888c13be3ae9d/s2.asm#L6984-L7003) (AlexField442, n.d.). |
| Sonic 2 Simon Wai prototype, ordinary `$36` spikes | The shared invincibility flag is checked. | The ordinary spike helper skips the player's timer test in the general route. | [Spike helper](https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/blob/b14413cb06c8649660f110be3fe2d88d9c9a189b/s2b.asm#L14629-L14651) and [general route](https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/blob/b14413cb06c8649660f110be3fe2d88d9c9a189b/s2b.asm#L39044-L39069). |
| Sonic 2 Beta 4, ordinary `$36` spikes | The per-player star bit is checked. | The spike entry skips the post-hit timer test in the general damage entry. | [Spike branches](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7/objects/obj_0x36.asm#L102-L145) and [general vs. direct damage entries](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7/Sonic2B4.asm#L25740-L25772). |
| Sonic 2 Beta 5 and Beta 6-B, ordinary `$36` spikes | The per-player star bit is checked. | The spike helper tests the per-player post-hit timer before calling the damage action. | Verified in the archived binaries; see offsets and instructions below. |
| Sonic 2 retail disassembly, ordinary `$36` spikes | The per-player star bit is checked. | The shared spike helper also checks the per-player timer. | [Contact paths](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L29489-L29575) and [protection checks](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L29583-L29604). |

This comparison concerns the linked versions and ordinary spike object, not every spike-shaped hazard in every build. Community labels and optional fix switches help explain the code; those labels and switches are not, in themselves, original Sega design documentation.

## The crucial branch: how damage is reached

In the prototype's general collision handler, the damage entry tests both protections before execution reaches `HurtSonic`. This excerpt is shortened; follow the link for the surrounding control flow (Filter011, n.d.):

```asm
React_ChkHurt:
        tst.b   (v_invinc).w       ; star power-up
        beq.s   .damage
        ; ... return without damage ...
.damage:
        tst.w   flashtime(a0)      ; post-hit protection
        bne.s   .noDamage
        ; ... continue to HurtSonic ...
```

The [prototype spike object](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/36%20Spikes.asm#L90-L116) instead calls `HurtSonic` directly. Its checks for the star flag and flashing timer appear inside the disassembly's optional `FixBugs` blocks. In the original-behavior configuration those additions are disabled, so this call enters *after* the general handler's checks. The linked disassembly's [main configuration](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/main.asm) sets `FixBugs = 0`; a reader rebuilding a different fork should check its configuration before drawing conclusions (Filter011, n.d.).

```asm
Spikes_Hurt:
    if FixBugs
        tst.b   (v_invinc).w
        bne.s   Spikes_Display
    endif
        ; ... optional flashing check and pointer setup omitted ...
        ; Original-behavior path reaches:
        ; ...
        bsr.w   HurtSonic
```

The direct call is the mechanism behind the prototype distinction. It also explains why the absence of a check in the general handler is not the issue: the checks exist, but this object takes a different entry point.

### Control case: the later Sonic 1 reissue

The Sonic 1 disassembly labels its `Revision=2` path REVXB, a later patched reissue, not original Rev 01. With `FixBugs=0`, the [patched spike routine](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/36%20Spikes.asm#L111-L148) tests `flashtime(a0)` after the routine gate. If the timer is clear it jumps to [relocated instructions at `loc_E0`](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/sonic.asm#L125-L155), which preserve the Y-position adjustment before jumping back. Thus a patched Sonic 1 copy can legitimately fail to reproduce the retail repeat hit. This is a source-level control and is separate from the Sonic 2 binary finding.

### Contact and damage are separate decisions

The prototype's [sideways and upright contact checks](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/36%20Spikes.asm#L63-L89) can reject a contact before either protection matters. Sideways spikes look for the side-contact result from `SolidObject`; upright variants call `EdgeWall_SolidWall` and filter the return values and vertical velocity. Compare equivalent orientations rather than assuming a visual overlap is a valid hit.

On the eligible path, the spike routine subtracts signed Y velocity shifted left by eight from the player's Y position immediately before calling `HurtSonic`. That's an adjustment of the Y coordinate, not an impalement state. The [damage routine](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L310-L355) still handles shields, rings, and knockback; in normal non-debug play, arriving there unshielded and without rings can lead to `KillSonic`. The damage routine selects a separate sound for spikes, but uses the standard hurt state. The star bypass therefore means **a hit can reach normal damage handling**, not that every contact is lethal.

## The Marble Zone trap is a meaningful comparison

I observed that the prototype Marble Zone ceiling spike trap causes ordinary damage, and that star invincibility protects against it, while ordinary prototype spikes can still hurt an invincible player. That is a useful controlled question, though the observation needs a recorded, build-identified reproduction.

The code gives the comparison a plausible basis. The prototype's [chained stomper](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/31%20MZ%20Chained%20Stompers.asm) assigns a damaging collision type to its spiked part; the [sideways stomper](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/45%20MZ%20Sideways%20Stomper.asm) also uses a damage collision type. These interact with the general collision machinery rather than establishing that all spike art uses object `$36` (Filter011, n.d.). A stomper can also have a separate **crushing** path, so protection against spike contact should not be generalized to every way the trap can kill Sonic.

There is a specific chain to verify: the [chained stomper's setup](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/31%20MZ%20Chained%20Stompers.asm#L80-L108) marks the spike child with `col_80x32 | col_hurt`; the [collision dispatcher](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L150-L163) sends the `col_hurt` group to `React_ChkHurt`, which tests both protections. The [main block's crush path](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/31%20MZ%20Chained%20Stompers.asm#L132-L151) is separate: it checks whether Sonic is standing on the block when it is close enough to the ceiling and can call `KillSonic` directly. The code supports distinct predictions for contact with the spike child and for crushing; it does not identify which route a particular recording took without a trace.

This supports my argument that the game could distinguish different hazard behavior. It does not establish that the team consciously chose the `$36` exception: using separate object paths could also leave one path incomplete. A video and trace identifying the exact trap, object ID, collision type, and active flags would make the comparison stronger.

## From Sonic 1 retail to Sonic 2

The [retail spike routine](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/36%20Spikes.asm#L111-L145) checks the star flag before calling the damage routine in the ordinary Rev 00 and Rev 01 configurations. Its post-hit flashing check, however, is part of the optional bug-fix code for those configurations. The code also checks Sonic's hurt routine, so the result is **not** necessarily a new hit every frame: a repeat hit can occur after that hurt state ends while the flashing timer is still active. The disassembly's separate `Revision=2` branch represents a later patched variant, not the original Rev 01 (Sonic Retro, n.d.).

This is an important correlation: **the star-piercing behavior changed, while the repeat-hit behavior persisted across the original retail revisions**. That selective change is consistent with the idea that the cases were treated differently. It does not tell us why the remaining behavior survived, or whether anyone deliberately preserved it.

The [Sonic 2 Nick Arcade spike routine](https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/blob/2a14c39a95549d9c52679fac4d5888c13be3ae9d/s2.asm#L6984-L7003) shows a similar split. It tests the star flag and later calls `HurtSonic`, without a corresponding flashing-timer check in that spike path; it also checks the player's hurt routine (AlexField442, n.d.). Its persistence into a sequel prototype makes the development history worth examining, but inherited or unfinished code is another possible explanation.

```asm
loc_C736:
        tst.b   (Invincibility_flag).w
        bne.s   loc_C766
        ; ... set up pointers ...
        cmpi.b  #4,routine(a0)
        bcc.s   loc_C764
        ; ... position adjustment ...
        jsr     (HurtSonic).l
```

**Simon Wai: a second early checkpoint.** The three ordinary spike orientations [select a contacted player and call `Touch_ChkHurt2`](https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/blob/b14413cb06c8649660f110be3fe2d88d9c9a189b/s2b.asm#L14545-L14625). The [helper](https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/blob/b14413cb06c8649660f110be3fe2d88d9c9a189b/s2b.asm#L14629-L14651) checks the shared `Invincibility_flag`, rejects routine values at least four, and calls `HurtSonic`. The [general route](https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/blob/b14413cb06c8649660f110be3fe2d88d9c9a189b/s2b.asm#L39044-L39069) reads the player's word at `$30` before reaching the same action. The underlying distinction survives the switch to a helper that can be called for either player. This does not by itself establish multiplayer power-up behavior beyond this entry point.

The Nick Arcade comparison has the same kind of positive control: its [general touch response](https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/blob/2a14c39a95549d9c52679fac4d5888c13be3ae9d/_incObj/sub%20TouchResponse.asm#L245-L259) explicitly tests `invulnerable_time`, whereas the ordinary spike routine calls the later `HurtSonic` label. The timer existed; the problem was which entry the object used.

**Beta 4: the missing timer check is visible in code.** The [upright, sideways, and upside-down branches](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7/objects/obj_0x36.asm#L45-L125) all reach `loc_123EC`. It checks bit 1 at player offset `$2B` and rejects player routines `>= 4` before calling `Hurt_Player` directly. In the [general damage route](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7/Sonic2B4.asm#L25740-L25772), the same star-bit test occurs just before `Touch_Hurt`, and `Touch_Hurt` reads the word at `$30`. The [hurt action sets that word to `$78`](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7/Sonic2B4.asm#L25777-L25805). Together these identify the field as the post-hit timer and show why it does not gate Beta 4 spike damage: the spike route enters after the test.

**Retail Sonic 2: both protections are checked on the spike path.** The [three ordinary spike orientations](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L29489-L29575) call `Touch_ChkHurt2` for a contacted player. The [helper](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L29583-L29604) checks the star bit, `invulnerable_time`, and the hurt/dying routine before calling `HurtCharacter`. The checks use the contacted player object, not a single shared protection state.

## Binary cross-check: the fix is present in Beta 5

This pass read four 1 MiB ROM images and verified their full SHA-1 hashes against the corresponding Hidden Palace preservation records. It did not rely on the names of the downloads or the names chosen by a disassembler. All addresses below are hexadecimal **ROM file offsets** for those exact images.

| Archived build | SHA-1 | Object `$36` pointer slot → entry | Shared contact helper | Flash-timer gate on this path |
| --- | --- | --- | --- | --- |
| [Sep. 14, 1992](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_14%2C_1992_prototype%29) | `24d6451a1ac72837cc2d88b93138677b5d043ae6` | `$11CD6 → $11524` | `$116B0` | Absent |
| [Sep. 18, 1992 / Beta 4](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_18%2C_1992_prototype_-_Beta_4%29) | `66ec1392f13a6e8ed8d0837492ca32daad769900` | `$12A26 → $1225C` | `$123EC` | Absent |
| [Sep. 21, 1992 / Beta 5](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_21%2C_1992_prototype_-_Beta_5%29) | `b60f424e77be28ffa6937de3a08256ca55e6fe40` | `$14010 → $13838` | `$139C8` | Present at `$139D0` |
| [Sep. 22, 1992 / Beta 6-B](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_22%2C_1992_prototype_-_Beta_6_-_B%29) | `c9fdce433de4661e5f6f276a9b8c1b2b139b6709` | `$164A0 → $15CC0` | `$15E50` | Present at `$15E58` |

**Cross-check 1: Is this actually the ordinary spike object?** In Beta 5 the dispatcher at `$13F00–$13F08` scales the object ID by four and loads the long pointer at `$13F38 + 4 × ID`. For `$36` that is slot `$14010`, containing `$13838`. Within that object, all six contact calls (three orientations, two player slots each) target `$139C8`. The equivalent dispatcher and six call sites were traced in the other three images as well. This rules out mistaking a general damage handler or a different spike-shaped hazard for ordinary spikes.

**Cross-check 2: What did the binary add?** With an otherwise eligible contact, the two helpers differ at the gate before the hurt-routine test:

| Beta 4 | Beta 5 |
| --- | --- |
| `$123EC: btst #1,$2B(a1)` | `$139C8: btst #1,$2B(a1)` |
| `$123F2: bne.s $1241A` | `$139CE: bne.s $139FC` |
| No timer check | `$139D0: tst.w $30(a1)` |
| No corresponding branch | `$139D4: bne.s $139FC` |
| `$123F4: cmpi.b #4,$24(a1)` | `$139D6: cmpi.b #4,$24(a1)` |

The Beta 5 instruction pair has bytes `4A 69 00 30 66 26`. The branch goes to an `RTS` at `$139FC`, so a nonzero timer returns before the position adjustment and damage call. The damage action at `$3C768` writes `$78` to `$30(a0)` at `$3C7F8`. Here `a0` holds the player that was in `a1` in the spike helper. The nearby general contact path also tests the same word before entering the damage action. In Beta 4 the corresponding timer write is at `$3B74A`, even though the spike helper does not read it. These checks establish that the new condition reads the actual post-hit protection field.

**Cross-check 3: Is the community Beta 4 build bit-perfect?** No. The pinned project's checked-in build has SHA-1 `381ae8f06a75f7fe35d06d9bb157691b525cd462`, different from the preservation hash. But bytes `[$1225C,$1241C)`, covering the ordinary spike object's dispatch, contact paths, and hurt helper, match the hash-verified Beta 4 image exactly. The archived image, not the repository build, is the authority for the timeline.

### Forensics: why the rebuild was a source trap

The comparison is between the SHA-1-matched [September 18 archival image](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_18%2C_1992_prototype_-_Beta_4%29) and the **already checked-in** `Sonic2B4_Built.bin` at [the pinned community revision](https://github.com/desiresin/Sonic-2-Beta-4-Improved/tree/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7). I did not build that source and assume it recreated the historical binary. All three artifacts (original Beta 4, original Beta 5, and the rebuild) are 1,048,576 bytes and carry the same header checksum word `$264A`. That field is not a substitute for a cryptographic fingerprint of the entire file.

An equal-address diff of original Beta 4 vs. the rebuild finds **301,101 unequal byte positions in 10,505 contiguous runs**. That is not a count of changed instructions or edits: address shifts can make unchanged data look different at the same offset. Two examples separate those effects:

- **A genuinely different instruction operand:** at `$0003C0`, the original decodes as `move.l #$C0000000,$C00004.l`; the rebuild instead encodes `#$00C00000` to the same destination. That is a different immediate value, not just an address changing because a block moved. This does not, by itself, identify which assembler setting or source change caused it.
- **A real relocation:** at `$001820`, the original absolute jump targets `$0EC000`; the rebuild targets `$0EBFFE`. The first 256 bytes at the respective targets match exactly. Separately, the pointer at `$007046` changes from `$0C8310` to `$0C830E`, and the first 256 bytes at those respective targets also match. Both are verified examples of two-byte displacement; they do not explain every whole-file mismatch.

The rebuild still agrees with the original on the specific sections used for the spike argument. These are equal-address, byte-for-byte comparisons, with the right endpoint excluded:

| Original Beta 4 vs. checked-in rebuild | Range | Result |
| --- | --- | --- |
| Object dispatcher through the `$36` table slot | `[$01291C,$012A2A)` | 270 bytes identical |
| Object `$36` entry, three contact orientations, and complete shared hurt helper | `[$01225C,$01241C)` | 448 bytes identical; SHA-256 `d18e54de1c5de8a707226229f3a86dc938fa81bfd97b2f8641e87d53adef8c1a` |
| Beginning of shared damage action through its timer write | `[$03B6BA,$03B75A)` | 160 bytes identical |

So the source trap cuts both ways: **the differing hash disqualifies the rebuild as a stand-in for the whole ROM; it does not invalidate a routine whose reachable code has been checked against the archival bytes.** Use the source for labels and navigation, and the archived image to settle what ran.

### Fresh 68000 decode: isolate the six-byte change

I decoded the original bytes with Capstone 5.0.9 in 68000 big-endian mode, starting at targets recovered from the object's dispatcher and six call sites, not from a blind linear sweep. The Beta 4 helper is 48 bytes; Beta 5's is 54. Strip the new six-byte timer test/exit pair out of Beta 5, restore the earlier star branch's displacement (`$2C → $26`) and normalize the relocated absolute damage-call target (`$03C768 → $03B6BA`), and **the entire resulting helper matches Beta 4 byte for byte**. This is a localized change in the helper, not a claim that the two ROMs differ by only six bytes.

For example, given valid contact, star bit clear, player routine `2`, and a timer word of `$001E`: the Beta 4 helper passes both checks and calls the damage action. At `$0139D0` in Beta 5, `tst.w $30(a1)` clears the zero flag; the following `bne.s` takes the exit at `$0139FC`, so neither the Y-position adjustment nor damage runs. At timer zero the branch is not taken and the earlier behavior remains. This is a worked CPU-path example, not an emulator recording.

Crucially, the *general* contact path was already checking the same timer in both originals: its test is at `$03B6B2` in Beta 4 and `$03C760` in Beta 5, before their respective damage-action entry points. Beta 4 spikes jumped directly to that action and bypassed the general check. Beta 5 adds a separate copy of the check at the spike caller. The code evidence is therefore not just that the timer exists; it shows exactly **which path newly obeys it**.

[Hidden Palace's Beta 4 record](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_18%2C_1992_prototype_-_Beta_4%29) lists September 18, 1992 at 14:26:36 and [its Beta 5 record](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Sep_21%2C_1992_prototype_-_Beta_5%29) lists September 21 at 10:06:52: a gap of **2 days, 19 hours, 40 minutes, 16 seconds** using the catalog's build-date fields. Both records trace to the same archival `SONIC216.ZIP`, with separate `S2BETA4.SGD` and `S2BETA5.SGD` entries. That is unusually tight evidence for when the check became visible in a surviving build. It is not a source-control timestamp, an author attribution, or evidence of a specific QA report.

**Conclusion:** the post-hit timer gate is absent in the checked September 18 build and present in the checked September 21 build, consistent with the [CENSOR prototype chronology report](https://tcrf.tiago.zip/proto/Proto-3aSonic_the_Hedgehog_2_%28Genesis%29-2fCENSOR_Prototype). Beta 6-B is a separate September 22 build, not the other Beta 6 image. This shows when the change is visible in the examined builds, not when it was written or why. These are static binary results, not new emulator gameplay trials. No ROM images are included here.

## Intent, the interview, and the Sega question

The strongest counterevidence for an intentional **retail repeat-hit** mechanic is The Cutting Room Floor's account of a 2012 Yuji Naka interview: it reports that he described the spike bug as an oversight noticed after release (The Cutting Room Floor, n.d.). A [circulating excerpt](https://www.youtube.com/watch?v=5B-3ol8ZdgA) is attributed to the interview, and Japan's [National Diet Library catalogs the Sega program as an April 2012 release](https://ndlsearch.ndl.go.jp/books/R100000002-I023601118). The catalog supports the release's provenance, not the excerpt's translation or the scope of the answer; neither was independently verified here. I therefore treat this as a **reported recollection**, not a verified transcript, and it does not directly answer whether the earlier prototype's different **star-piercing** behavior began as a deliberate design.

I also consider whether Sega's corporate guidelines might have influenced how Naka described the issue. That is a hypothesis about motive, not a finding established by the surviving code or the interview summary. I have not found a contemporaneous directive or other direct evidence that Sega instructed him to give a contradictory explanation. A full recording, a reliable translation, contemporary development records, and evidence of the relevant communications policy could test that idea. The code can show what a path does; it cannot by itself show what its author intended or later chose to say.

## Two more cross-checks: August prototype and spike platforms

### The star check changed before the post-hit fix

I disassembled the [August 21 archival ROM](https://hiddenpalace.org/Sonic_the_Hedgehog_2_%28Aug_21%2C_1992_prototype%29), SHA-1 `c337d2f11a0630d61fc3c4f95d6e7970bb1f7910`. Its object table slot `$00CFC6` points to ordinary spikes at `$00C818`, agreeing with [the community object's table](https://github.com/Clownacy/Sonic-2-Aug-21st-Disassembly/blob/b823d58bd89d8ee23b37e62692f78be91f977fd0/sonic2alpha.asm#L11109-L11118). The upright, sideways, and inverted contact code selects player 1 or 2 and calls helper `$00C9A4`. Here are the decoded gates:

| Build | Star gate at the spike helper | Routine gate | Post-hit timer gate |
| --- | --- | --- | --- |
| Aug. 21, `$00C9A4` | `4A 38 FE 2D` = `tst.b $FFFFFE2D.w`, shared star flag | Player routine byte `$24(a1)` must be below 4 | Absent |
| Sep. 14, `$0116B0`, and Beta 4, `$0123EC` | `08 29 00 01 00 2B` = `btst #1,$2B(a1)`, contacted player's star bit | Same gate | Absent |
| Beta 5, `$0139C8` | Same per-player star bit | Same gate | Present: `tst.w $30(a1)`, then early exit if nonzero |

In August the ordinary spike helper calls the hurt action at `$02B4DE`; the [general contact entry](https://github.com/Clownacy/Sonic-2-Aug-21st-Disassembly/blob/b823d58bd89d8ee23b37e62692f78be91f977fd0/sonic2alpha.asm#L18468-L18486) checks the post-hit timer at `$02B4D6` before that entry. This establishes **two separate changes**, not one: the spike helper's star check was moved from a shared flag to player-specific state by the checked September 14 build, and a separate player-specific post-hit timer gate did not appear until the checked Beta 5 build. This traces the damage decision only, not the complete multiplayer power-up system.

### The same six-byte edit also affects object `$76`

Following callers outside ordinary spikes turned up a second affected object. The moving spike platform's side contacts select either player and call a nearby jump stub. That stub jumps to the **same** damage helper as object `$36`:

| Hash-verified build | Object `$76` slot → entry | Side-contact call sites → jump stub → shared helper |
| --- | --- | --- |
| Aug. 21 | `$00D0C6 → $01DED4` | `$01DF80 / $01DF94 → $01E04C → $00C9A4` |
| Beta 4 | `$012B26 → $024BA0` | `$024C4C / $024C60 → $024D18 → $0123EC` |
| Beta 5 | `$014110 → $0263A8` | `$026454 / $026468 → $026520 → $0139C8` |

The [August source labels the jump explicitly](https://github.com/Clownacy/Sonic-2-Aug-21st-Disassembly/blob/b823d58bd89d8ee23b37e62692f78be91f977fd0/sonic2alpha.asm#L16449-L16461); the [Beta 4 source shows both calls](https://github.com/desiresin/Sonic-2-Beta-4-Improved/blob/ab66332b488e0ab8c54c98a0bcd0a4d875a9b8f7/objects/obj_0x76.asm#L48-L69); the [retail source still routes platform side contacts through the shared helper](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L55985-L56010). An eligible platform side contact while the player is in routine 2, the star bit is clear, and the flash timer is nonzero thus reaches the damage action in Beta 4 but returns early in Beta 5. This is a code prediction, not a gameplay trial. It neither proves that every form of contact with `$76` takes that path nor implies that every spike-shaped hazard elsewhere in the game was changed.

The [retail Robotnik monitor](https://github.com/sonicretro/s2disasm/blob/dc0296d98db095af5f059a8d69fa1ec3732b8bd3/s2.asm#L25912-L25932) also branches into the same helper. That is a separate retail cross-reference; it does not date when that monitor began using it.

### What the outside records establish

The Video Game History Foundation's [Tom Payne materials](https://library.gamehistory.org/repositories/2/archival_objects/16661) and [preservation overview](https://gamehistory.org/sonic-2s-lost-stages-revealed/) give firsthand production material mainly about levels, visual concepts, and lost stages. [Mark Cerny's interview](https://www.sega-16.com/2006/12/interview-mark-cerny/) is firsthand context for STI and development, but does not identify a spike fix, its author, or a date for the code edit. I found no attributable bug ticket, changelist, or tester log in those sources. The verified build interval and the shared-helper call graph are stronger evidence for **what shipped in the prototypes** than these accounts are for **why it changed**.

## Worked examples: same contact, different branch

These are code-derived examples with deliberately chosen inputs. They are not recorded emulator runs. A valid contact means the object's pre-damage contact test has already passed.

| Example input | Expected code path and outcome |
| --- | --- |
| **Sonic 1 prototype, star on, flash 0, 10 rings, no shield.** Compare a valid `$36` hit with non-crushing contact on the chained stomper's spike child. | `$36` reaches `HurtSonic` despite the star and takes the normal ring-loss damage path if a ring-loss object slot is available. The child goes through `React_ChkHurt` and the star check blocks damage. |
| **Sonic 1 prototype, same star-on setup, but standing on the stomper block as it retracts inside the crush threshold.** | The main block calls `KillSonic` independently of the spike-child damage route. That is a crush result, not evidence that the spike child bypassed the star. Assume normal play, not active debug mode. |
| **Sonic 1 retail, star off, flash 30, no rings or shield.** First try the spike entry while the player is still in routine 4; then compare a valid contact in normal routine 2. | Routine 4 is rejected by the spike gate. Routine 2 is not, and the timer of 30 is never consulted; `HurtSonic` can take the no-rings death path. This distinguishes hurt-state immunity from flash-timer immunity. |
| **Sonic 2 Simon Wai or Beta 4 vs. retail, star off, flash 30, normal routine 2, valid `$36` contact.** | The prototype helpers reach the damage action; retail returns at the timer test. With star on, all three block at the star test. With both protections off, routine 2 reaches the damage action in all three. |

**A practical control:** on Sonic 1 retail, don't try to prove a timer bypass by staying airborne immediately after the first hit. The landing code switches back to routine 2 and reloads the timer to 120. A new eligible contact after landing, with the timer still nonzero, isolates the missing check. See the [landing routine](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/01%20Sonic.asm#L1835-L1850) and [normal display timer countdown](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/01%20Sonic.asm#L135-L148).

## Two spike rows: pinning versus a lethal crush

The reported comparison is a lower and upper row of ordinary spikes, with the player between them. Rev 00 can kill in that setup; the prototype can appear to pin the player until a jump. The source-level comparison below uses vertically oriented object `$36`, `FixBugs=0`, and original Rev 00 in the retail tree. It does not assume the objects contact in the same order or that the visible row spacing matches their collision boxes.

| Situation | Sonic 1 prototype | Sonic 1 retail Rev 00 |
| --- | --- | --- |
| Vertically oriented spikes choose a collision routine | [`Spikes_Upright`](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/36%20Spikes.asm#L77-L113) calls the simpler `EdgeWall_SolidWall`. After that call it only enters normal spike damage for vertical contact, nonzero vertical velocity, and nonnegative vertical edge displacement `d3`. | [`Spik_Upright`](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/36%20Spikes.asm#L80-L124) calls `SolidObject`. Its stock path accepts a standing flag or a vertical result; the later damage gate rejects routine 4 (already hurt) and higher. |
| Sonic moves upward into the underside of the top row | The [wall helper](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/sub%20SolidWall.asm#L63-L81) subtracts the negative displacement from Sonic's Y, pushing him downward, and zeros Y velocity. Back in `Spikes_Upright`, that zero suppresses the normal spike damage call. This is a concrete collision-without-new-damage path that can look like a pin. | [`Solid_Below`](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/sub%20SolidObject.asm#L234-L263) also corrects his position and zeros upward velocity, but the stock spike caller doesn't have the prototype's post-collision zero-velocity test. If Sonic is still in routine 4, the outer damage gate rejects this ordinary follow-up hit anyway. |
| The lower row catches Sonic as an object floor | The vertical spike path lacks the retail grounded-on-object landing/standing bookkeeping. A top overlap with downward velocity reaches the spike caller without the wall helper installing a standing state. | [`Solid_Landed` → `Solid_ResetFloor`](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/sub%20SolidObject.asm#L267-L327) seats Sonic on the lower object, zeros his Y velocity, can clear the in-air flag, and records that he's standing on it. |
| The upper row sees an already stationary player | A fresh top/bottom overlap in [`EdgeWall_SolidWall`](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/sub%20SolidWall.asm#L63-L81) with zero Y velocity can call `KillSonic` immediately; the branch does **not** test whether Sonic is airborne. This happens inside the helper, before the spike caller can skip damage. | A zero-velocity **underside** overlap enters [`Solid_Squash`](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/sub%20SolidObject.asm#L242-L264). It directly calls `KillSonic` if Sonic is **grounded**; if he is airborne, it returns without crushing him. The crush is inside `SolidObject`, before the ordinary spike damage gate, and is not the repeat-hit bug. |

**Worked comparison:** start the upper-row collision with `d3 < 0` and a negative Y velocity, for example `-$0400`. In the prototype, that contact shoves Sonic downward, sets Y velocity to zero, and returns to a caller that skips `HurtSonic` on zero. In Rev 00, a different ordering can let the lower row land Sonic first. If that leaves him grounded, stationary, and still overlapping the upper row from below when it is evaluated, the upper row's squash branch calls `KillSonic` directly. Which route is reachable depends on the actual positions, approach and update order.

**What the code does not establish:** no dedicated impalement or jump-to-release state is present in the examined stock spike and solid-wall routines. The prototype [normal jump routine](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/01%20Sonic.asm#L978-L1004) handles jump input, checks headroom, and applies jump velocity; it does not explicitly clear a spike pin. So “impalement” is a useful name for the observed effect, not a state identified in the stock code. The source also rules out “the prototype never crushes Sonic.” Until a frame trace is captured, the actual cause of the reported death could be direct squash or a normal `HurtSonic` call with no shield or rings remaining.

For a controlled check, start with rings, set two fixed `$36` objects with known Y separation, and run each orientation and object-slot order without active debug mode. Record each object's `d3` and `d4`, Sonic's raw Y and Y velocity, airborne/standing flags, routine and rings, and the caller reaching `HurtSonic` or `KillSonic`. A breakpoint at the death routine alone isn't enough: both paths can land there. The source audit above is not an emulator run.

## How to reproduce and extend this research

1. Identify each legally obtained build by revision, region, file size, and a cryptographic hash. Record the emulator and settings; do not rely only on a filename.
2. For ordinary `$36` spikes, record separate trials with the star flag active, with flashing active after a hit, and with neither active. Start with known ring and shield states. Log object ID, player routine, both protection values, contact frames, and damage.
3. Repeat for the specific Marble Zone ceiling trap and for a wall hazard. Identify each object and its collision type. Separate a spike contact from a crush event, and capture video and a frame-by-frame trace.
4. Compare Sonic 1 prototype, retail Rev 00 and Rev 01, then named Sonic 2 prototypes. For Beta 4 and Beta 5, use the hash-matched offsets above as breakpoints. The binary paths are verified; the next independent check is gameplay. Retain raw observations even if they contradict this interpretation.
5. Check the disassembly's revision and optional-fix switches before assembling or interpreting it. Record source revision and any patches. Do not distribute copyrighted ROMs as part of the research.

### Record one row per contact, not per visible flash

Use a successful no-protection hit as the positive control. For the post-hit trial, wait for the hurt routine to end **while the timer is still nonzero**, then make eligible contact again; otherwise an early-out for the hurt routine could be mistaken for a timer check. For the star trial, start with the post-hit timer at zero to isolate the power-up. Use a single recorded player and a known ring count, with debug mode off; keep crushing as a separate trial.

`build_sha256, emulator_version, frame, object_id, subtype, orientation, contact_result, player_routine, star_active, post_hit_timer, rings_before, shield_before, reached_hurt, reached_kill`

Log the flags and timer immediately before contact resolves. Save the first contact frame and the first later valid re-contact rather than inferring a repeat hit from the animation. For the Marble Zone control, log the child collision type and confirm whether the breakpoint was in `React_ChkHurt` or the block's direct crush path.

## References

AlexField442. (n.d.). *Sonic 2 Nick Arcade disassembly* [Source code]. GitHub. https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/tree/2a14c39a95549d9c52679fac4d5888c13be3ae9d

AlexField442. (n.d.). *Sonic 2 Simon Wai disassembly* [Source code, based on Esrael Neto's disassembly]. https://github.com/AlexField442/Sonic-2-Simon-Wai-Disassembly/tree/b14413cb06c8649660f110be3fe2d88d9c9a189b

Desiresin. (n.d.). *Sonic 2 Beta 4 Improved* [Community disassembly, based on Esrael and Puto's work]. https://github.com/desiresin/Sonic-2-Beta-4-Improved/tree/ab66332b488e0ab8c54c98a0bcb0a4d875a9b8f7

Filter011. (n.d.). *Sonic 1 prototype disassembly* [Source code]. GitHub. https://github.com/Filter011/s1-proto-disasm/tree/46f8d7fe6bc504bb29196a167b73181d2967efb0

Sonic Retro. (n.d.). *Sonic 1 disassembly* [Source code]. GitHub. https://github.com/sonicretro/s1disasm/tree/5f1a45e478b7f37004a0931d4ea99db713c607c8

Sonic Retro. (n.d.). *Sonic 2 disassembly* [Source code]. https://github.com/sonicretro/s2disasm/tree/dc0296d98db095af5f059a8d69fa1ec3732b8bd3

Sonic SCANF. (n.d.). *Sonic the Hedgehog 2 (бета 4)* [Sonic the Hedgehog 2 (Beta 4)]. https://info.sonicscanf.org/Sonic_the_Hedgehog_2_%28%D0%B1%D0%B5%D1%82%D0%B0_4%29

The Cutting Room Floor. (n.d.). *Bugs: Sonic the Hedgehog (Genesis).* https://tcrf.tiago.zip/bugs/Bugs-3aSonic_the_Hedgehog_%28Genesis%29
