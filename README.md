# Bombay Stealer — Starter Notes

Original analysis notes on **Bombay Stealer**, a stealer distributed through a Discord
game-cheat community and operated behind a branded panel.

Written from public reporting and sample-level reasoning; original summary, not a copy
of any existing write-up. Sources credited at the bottom.

## Family snapshot

| Field | Value |
|---|---|
| Type | Infostealer |
| Distribution | Discord game-cheat community |
| Operator tooling | Branded "Bombay Stealer" panel |
| Notable techniques | Persistence, API resolution, string obfuscation, credential processing |

## Execution chain (summary)

1. **Distribution:** the stealer is surfaced through a **Discord server offering game
   cheats**, a common low-friction channel for targeting gamers.
2. **Operator panel:** samples were generated through a panel branded **Bombay Stealer**,
   indicating a builder/config-driven MaaS-style operation rather than a single binary.
3. **Behavior:** analysis of generated samples covers **persistence**, **API resolution**,
   **string obfuscation**, and **credential processing**.

## Repo map

- `notes/known-facts.md` — detailed behavior and technique breakdown
- `notes/indicators.md` — indicators and detection surface
- `rules/bombaystealer_starter.yar` — starter YARA rule

## Sources

- https://github.com/an0n1c/bombay-stealer-analysis (referenced, not copied)
- General MaaS stealer patterns (builder/panel, credential processing) used as framing.

> Note: public reporting on Bombay Stealer is thinner than for SilentNet/WeedHack.
> Claims below marked *inferred* are reasonable MaaS-stealer patterns, not confirmed
> sample facts. Re-derive from your own generated samples.

> Archived starter notes from the initial commit; later commits replace this file with the full write-up.
