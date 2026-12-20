# Bombay Stealer — Starter Notes

> Sourced facts are marked; *inferred* items are reasonable MaaS-stealer patterns to
> confirm against your own samples.

## Behavioral / structural indicators

| Type | Value | Notes |
|---|---|---|
| Distribution | Discord game-cheat server | Sourced |
| Operator tooling | Branded "Bombay Stealer" panel | Sourced |
| Persistence | Registry/Startup (mechanism TBC) | Sourced (technique), *inferred* (mechanism) |
| API resolution | Dynamic symbol resolution | Sourced |
| String obfuscation | Obfuscated strings (XOR/encoding TBC) | Sourced |
| Credential processing | Collects/stages credential material | Sourced; *inferred* browser passwords/cookies |

## Sample indicators (fill from your collection)

| Type | Value | Source |
|---|---|---|
| SHA256 | _<add from generated sample>_ | local |
| Panel URL | _<observed panel address>_ | local |
| C2 | _<observed C2>_ | local |

## Detection ideas

- **Host:** cheat-adjacent binaries with dynamic API resolution + persistence writes.
- **Host:** obfuscated strings decoding to C2/registry/credential paths at runtime.
- **Network:** Discord-distributed binaries contacting builder-configured C2.
- **YARA:** see `rules/bombaystealer_starter.yar`.

> Archived starter notes from the initial commit; later commits replace this file with the full write-up.
