# Were Sonic's spikes meant to be more dangerous?

**Research direction and contributor:** [CJ Busca (@buscachris)](https://github.com/buscachris). Analysis and drafting were assisted by OpenAI Codex. The prototype ceiling-trap behavior discussed below is my observation; the code comparison is a static reading of the linked community disassemblies. I have not independently rerun all of the described gameplay scenarios for this article.

I think the early spikes may have been designed to be exceptionally dangerous. The difference between a Marble Zone ceiling trap and ordinary spikes is a real reason to investigate: the game already has a way for a spiked hazard to respect invincibility. The code shows a specific difference in how the hazards enter the damage routine. It does **not**, by itself, tell us whether that difference was a deliberate rule, an unfinished implementation, or an oversight.

## First, two kinds of protection

The **star monitor's invincibility** is a power-up tracked by an invincibility flag. **Post-hit flashing** is a separate, temporary protection timer after damage. A hazard can respect one and bypass the other. Calling both effects “invincibility” hides an important distinction in the evidence.

| Build and hazard | Star power-up | Post-hit flashing | Evidence |
| --- | --- | --- | --- |
| Sonic 1 prototype, ordinary solid spikes, object `$36` | Its direct damage path does not check the star flag. | The same path does not check the flashing timer. | Prototype [spike object](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/36%20Spikes.asm#L90-L116) and [general damage handler](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/Sonic%20ReactToItem.asm#L276-L311) (Filter011, n.d.). |
| Sonic 1 retail Rev 00 and Rev 01, ordinary spikes | The star flag is checked. | The ordinary builds do not check the flashing timer at the spike damage entry; another hurt-state check still limits when a repeat hit can happen. | Retail [spike object and revision branches](https://github.com/sonicretro/s1disasm/blob/5f1a45e478b7f37004a0931d4ea99db713c607c8/_incObj/36%20Spikes.asm#L111-L145) (Sonic Retro, n.d.). |
| Sonic 2 Nick Arcade prototype, ordinary spikes | The star flag is checked. | The spike path does not check the flashing timer; a hurt-state check still applies. | Nick Arcade [spike routine](https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/blob/2a14c39a95549d9c52679fac4d5888c13be3ae9d/s2.asm#L6984-L7003) (AlexField442, n.d.). |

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

## The Marble Zone trap is a meaningful comparison

I observed that the prototype Marble Zone ceiling spike trap causes ordinary damage, and that star invincibility protects against it, while ordinary prototype spikes can still hurt an invincible player. That is a useful controlled question, though the observation needs a recorded, build-identified reproduction.

The code gives the comparison a plausible basis. The prototype's [chained stomper](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/31%20MZ%20Chained%20Stompers.asm) assigns a damaging collision type to its spiked part; the [sideways stomper](https://github.com/Filter011/s1-proto-disasm/blob/46f8d7fe6bc504bb29196a167b73181d2967efb0/obj/45%20MZ%20Sideways%20Stomper.asm) also uses a damage collision type. These interact with the general collision machinery rather than establishing that all spike art uses object `$36` (Filter011, n.d.). A stomper can also have a separate **crushing** path, so protection against spike contact should not be generalized to every way the trap can kill Sonic.

This supports my argument that the game could distinguish different hazard behavior. It does not establish that the team consciously chose the `$36` exception: using separate object paths could also leave one path incomplete. A video and trace identifying the exact trap, object ID, collision type, and active flags would make the comparison stronger.

## Retail Rev 01 and the Sonic 2 connection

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

Later chronology needs more work. Sonic SCANF reports the spike bug present in the September 18, 1992 Beta 4, while another account places its correction at Beta 5; the available reports should not be treated as a substitute for a matched build-by-build test (Sonic SCANF, n.d.; The Cutting Room Floor, n.d.). A precise fix date and the behavior of each revision remain unverified here.

## Intent, the interview, and the Sega question

The strongest counterevidence for an intentional **retail repeat-hit** mechanic is The Cutting Room Floor's account of a 2012 Yuji Naka interview: it reports that he described the spike bug as an oversight noticed after release (The Cutting Room Floor, n.d.). I found a clip identified as an excerpt from that interview, but I have not independently verified the translation or the full interview context. I therefore treat this as a **reported recollection**, not a verified transcript, and it does not directly answer whether the earlier prototype's different **star-piercing** behavior began as a deliberate design.

I also consider whether Sega's corporate guidelines might have influenced how Naka described the issue. That is a hypothesis about motive, not a finding established by the surviving code or the interview summary. I have not found a contemporaneous directive or other direct evidence that Sega instructed him to give a contradictory explanation. A full recording, a reliable translation, contemporary development records, and evidence of the relevant communications policy could test that idea. The code can show what a path does; it cannot by itself show what its author intended or later chose to say.

## How to reproduce and extend this research

1. Identify each legally obtained build by revision, region, file size, and a cryptographic hash. Record the emulator and settings; do not rely only on a filename.
2. For ordinary `$36` spikes, record separate trials with the star flag active, with flashing active after a hit, and with neither active. Start with known ring and shield states. Log object ID, player routine, both protection values, contact frames, and damage.
3. Repeat for the specific Marble Zone ceiling trap and for a wall hazard. Identify each object and its collision type. Separate a spike contact from a crush event, and capture video and a frame-by-frame trace.
4. Compare Sonic 1 prototype, retail Rev 00 and Rev 01, then named Sonic 2 prototypes. For Beta 4 and Beta 5, inspect the exact spike paths as well as gameplay; retain the raw observations even if they contradict this interpretation.
5. Check the disassembly's revision and optional-fix switches before assembling or interpreting it. Record source revision and any patches. Do not distribute copyrighted ROMs as part of the research.

## References

AlexField442. (n.d.). *Sonic 2 Nick Arcade disassembly* [Source code]. GitHub. https://github.com/AlexField442/Sonic-2-Nick-Arcade-Disassembly/tree/2a14c39a95549d9c52679fac4d5888c13be3ae9d

Filter011. (n.d.). *Sonic 1 prototype disassembly* [Source code]. GitHub. https://github.com/Filter011/s1-proto-disasm/tree/46f8d7fe6bc504bb29196a167b73181d2967efb0

Sonic Retro. (n.d.). *Sonic 1 disassembly* [Source code]. GitHub. https://github.com/sonicretro/s1disasm/tree/5f1a45e478b7f37004a0931d4ea99db713c607c8

Sonic SCANF. (n.d.). *Sonic the Hedgehog 2 (бета 4)* [Sonic the Hedgehog 2 (Beta 4)]. https://info.sonicscanf.org/Sonic_the_Hedgehog_2_%28%D0%B1%D0%B5%D1%82%D0%B0_4%29

The Cutting Room Floor. (n.d.). *Bugs: Sonic the Hedgehog (Genesis).* https://tcrf.tiago.zip/bugs/Bugs-3aSonic_the_Hedgehog_%28Genesis%29
