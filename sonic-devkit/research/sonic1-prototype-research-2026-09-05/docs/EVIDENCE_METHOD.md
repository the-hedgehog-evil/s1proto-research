# Evidence method

Every claim uses one or more evidence labels:

- **Public:** reported by an accessible public source.
- **Binary:** confirmed by reading the exact ROM or following its code/data
  references.
- **Experiment:** observed in a controlled child, emulator run, or debugger
  session.
- **Inference:** a technical explanation supported by the preceding evidence
  but not yet accepted by a complete test.

Evidence is kept in layers:

```text
source/bytes -> build/hash -> debugger path -> visible frame -> audio/hardware
```

A source definition does not prove that a route is reachable. A clean build
does not prove that a sprite, collision surface, menu, transition, or sound
works. A screenshot proves what was visible at one moment. A debugger record
proves only the path and state it sampled.

Every emulator or debugger record should include:

1. exact ROM path or release identifier;
2. size and SHA-1;
3. emulator/debugger version and command;
4. test inputs or injected state, if any;
5. observed result;
6. limitations and unverified layers.

## Release boundary

The repository should release original definitions, functions, patches,
synthetic fixtures, hashes, screenshots, and documentation. Do not commit the
complete commercial ROM or unlicensed extracted assets. If a public source is
adapted, preserve its attribution and license or replace it with an
independently authored equivalent.
