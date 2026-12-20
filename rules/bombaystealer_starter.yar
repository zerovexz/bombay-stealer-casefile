/* Archived starter rule: rules/bombaystealer_starter.yar */
rule BombayStealer_Panel
{
    meta:
        description = "Starter rule for Bombay Stealer-style panel/builder artifacts (Discord-distributed stealer)"
        author = "zerovexz"
        reference = "Original analysis; built from public reporting. Tune against your own samples before production use."
        family = "BombayStealer"
    strings:
        $s1 = "bombay" nocase
        $s2 = "stealer" nocase
        $s3 = "discord" nocase
        $s4 = "credential" nocase
    condition:
        ($s1 and $s2) or ($s1 and $s3) or ($s2 and $s4 and $s3)
}
