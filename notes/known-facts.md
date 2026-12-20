# Bombay Stealer — Starter Notes

> Public reporting on this family is limited. Facts sourced from the public analysis are
> marked; reasonable MaaS-stealer patterns are marked *inferred*.

## 1. Distribution channel

Bombay Stealer was encountered through a **Discord server offering game cheats**
(sourced). Gam targeted communities are a high-yield, low-friction distribution channel:
the audience already trusts cheat tooling, so payloads ride alongside it. This mirrors the
delivery logic of the Minecraft MaaS families but over a social channel instead of SEO.

## 2. Operator tooling (panel / builder)

Samples were generated through a panel branded **Bombay Stealer** (sourced). A branded
panel implies a **builder/config-driven** operation: the operator sets collection targets,
C2, and branding, and the builder emits per-customer samples. *Inferred:* this is the
same MaaS pattern as WeedHack/SilentNet, even if the public record is thinner.

## 3. Technique breakdown

- **Persistence** (sourced): the stealer establishes persistence so collection survives
  reboot. *Inferred:* commonly a Registry Run key or Startup folder entry; confirm from
  your generated samples.
- **API resolution** (sourced): the sample resolves Windows/API symbols dynamically rather
  than linking statically. This is an anti-analysis and compatibility technique — dynamic
  resolution hides intent from static import views.
- **String obfuscation** (sourced): strings are obfuscated to blunt static string mining
  (C2 URLs, registry paths, target names). Common forms: XOR, encoding, or runtime
  construction.
- **Credential processing** (sourced): the stealer processes credentials — collection and
  likely staging/exfil of credential material. *Inferred:* browser saved passwords and
  cookies are the typical target set for this class.

## 4. Detection notes

See `rules/bombaystealer_starter.yar`. Strong signals:
- A cheat-tool-adjacent binary that resolves APIs dynamically and writes persistence.
- Obfuscated strings decoding to C2/registry/credential paths at runtime.
- Discord-distributed binaries with builder-style config (per-sample branding/config).

## 5. Open questions

- Exact persistence mechanism, C2 transport, and credential targets were not confirmed
  here; re-derive from your own generated samples.
- Whether the panel exposes a customer dashboard (like WeedHack) needs confirmation.

> Archived starter notes from the initial commit; later commits replace this file with the full write-up.
