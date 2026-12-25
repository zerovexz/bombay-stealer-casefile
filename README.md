# Bombay Stealer Casefile: Notes on a Builder-Generated Windows Sample

> **What this report covers:** a static, independent reverse engineering pass over a Windows executable that I generated from a publicly reachable Bombay Stealer web panel. The suspicious Minecraft mod that led me to the panel is a **separate artifact** and is not included here. This repository contains no malware binaries, credentials, live operator configuration, or working payloads.

## Snapshot

| Item | Detail |
| --- | --- |
| Sample examined | `FortniteCheat.exe`, generated in the Bombay Stealer web builder |
| Origin of sample | Test account on the public panel; no third-party system was infected |
| Analysis method | Static decompilation in Ghidra |
| File type | PE32+ (x86-64), Windows GUI |
| Runtime fingerprints | Native C++; MSVC-compatible startup and STL implementation patterns |
| Library signature | `__scrt_common_main_seh` matched **Visual Studio 2019 Release** (single hit) |
| SHA-256 | `b900ce5426fe22e5e359d176570a9d61ce0b2f9e1d460c1e49e8fa07f561d278` |
| Network capture / full dynamic trace | None; conclusions below are static unless stated otherwise |
| Link to the `.jar` | My investigation connected the two, but the JAR and the generated EXE are not established as the same payload |

The Visual Studio library match is a runtime clue, not proof that the whole binary was produced by one exact compiler build. All addresses in this write-up are virtual addresses in **this particular image**; they should not be treated as build-independent signatures.

![Bombay Stealer dashboard with account and licence details redacted](media/panel-dashboard-redacted.png)

**Handling note:** I accessed the panel only for research. I did not use it against third-party systems. I reported the site to CERT Polska, Cloudflare, and Google Safe Browsing; those are my own submissions, and I am not claiming that any provider confirmed or completed remediation.

## How the trail started

While looking for something new to take apart, I found a Discord server calling itself **Cheat HUB | #1 Free Cheats** (the invite advertised at the time was `discord.gg/cheato`). It offered downloads for several games. In its Minecraft section the advertised names included *Litematica*, *Meteor Client*, *Iris Shaders*, and *Sodium*. Some of those names belong to legitimate Minecraft tools; their presence on an unaffiliated cheat server does not make the original projects malicious.

I picked a file presented as a **Litematica `.jar`**. The archive immediately looked odd: it held a large number of repetitive-looking modules with inconsistent obfuscation. What caught my attention was not the mod's advertised behaviour. During my initial look, loading the mod led to PowerShell, which launched an **HTA (HTML Application)**. The HTA seemed built to stay out of sight: it removed its taskbar presence, pushed its window far off-screen (around `-30000, -30000`), made it `0 × 0`, and started three VBScript files in a randomly named directory with random file names.

I left out the original launcher command and the script contents on purpose. The JAR, command-line capture, and VBS files are not part of this repository; without them I cannot document the full chain from mod load to later execution. What I can establish is how I reached the panel.

A URL observed during that investigation, opened out of curiosity in a normal browser, redirected me to a login portal branded **Bombay Stealer** rather than the generic landing page I expected. I registered with test details. The interface showed a dashboard and menu labels including **Build**, **Logs**, **Remote**, **Discord Worm**, and injection-related options. Those labels describe what the UI exposes; they are not independently confirmed capabilities.

From that panel I **generated `FortniteCheat.exe` myself** so that I would have a binary to inspect in Ghidra. That separation is important: the `.jar` is the discovery lead, while `FortniteCheat.exe` is a builder-generated test sample. I am not claiming that the Discord JAR contained this exact executable.

## Execution path at a glance

1. PE entry performs the usual MSVC security-cookie and CRT startup work.
2. The application routine `FUN_1400bf430` installs an exception filter and reaches named-object single-instance logic.
3. Runtime decoders materialise strings that are not stored as plaintext.
4. Installation and per-user persistence helpers stage a copy under `%LOCALAPPDATA%` and prepare an HKCU Run value.
5. Host information is collected and worker tasks are queued and waited on.
6. Record-processing code builds a `Brute.txt`-related artifact; a separate routine formats `Passwords.txt`-style records.

This is a reading order for the analysis, not a guarantee that every block runs unconditionally or in precisely this sequence.

## Inside the PE: startup and application entry

Ghidra's `entry` resolves to a short stub:

```c
void entry(void)
{
    FUN_140205d18();
    __scrt_common_main_seh();
    return;
}
```

`FUN_140205d18` behaves like MSVC's `__security_init_cookie`. It mixes `GetSystemTimeAsFileTime`, `GetCurrentThreadId`, `GetCurrentProcessId`, and `QueryPerformanceCounter`, keeps 48 bits of the result, and stores the complemented cookie. The default compare value is `0x2b992ddfa232`. That is compiler-generated stack protection, not a custom random-number generator or anti-sandbox trick. Ghidra also shows `_guard_dispatch_icall`; that name comes from its model of Control Flow Guard indirect calls and has nothing to do with process injection.

The CRT path hands control to `FUN_1400bf430`, which is where the sample-specific logic begins. My exported decompilation runs past 2,000 lines, so I summarised its responsibilities instead of pasting it wholesale:

| Observed evidence | Reading |
| --- | --- |
| `SetUnhandledExceptionFilter(FUN_1400a4d30)` | Registers an exception filter |
| `FUN_1400dd140(...)` plus `CreateEventA(...)` | Named-object / single-instance coordination |
| XOR loop over `DAT_14025d768` | Decodes a diagnostic string at runtime |
| `FUN_1400e7d90()` | Attempts installation and persistence |
| `GetComputerNameW` and registry reads | Collects host-identifying context |
| Repeated worker callbacks and `std::_Ref_count_obj2<std::mutex>` | Concurrent task coordination |
| `FUN_1400d0780(...)` followed by `FUN_1400d46e0(...)` | Record processing and report formatting |

### The exception filter

The handler registered by the main routine is minimal:

```c
undefined8 FUN_1400a4d30(void)
{
    return 1;
}
```

In an unhandled-exception filter callback, `1` means `EXCEPTION_CONTINUE_SEARCH` - let Windows continue looking for a handler. On its own this does not demonstrate custom recovery or anti-debugging.

### Host metadata

The same routine calls `GetComputerNameW` and reads values under `SOFTWARE\Microsoft\Windows NT\CurrentVersion`, including `ProductName`. These calls populate local system context. I have not assumed what every value is later used for without tracing the workers and reporting paths that consume it.

## Strings assembled at runtime

Much of the text in this binary is not stored as a single literal. Some strings are built from short integer writes into thread-local buffers; others are decoded from static byte arrays when needed.

The clearest example sits in `FUN_1400bf430`:

```c
// Compact, analyst-normalized form of the observed logic.
byte key = 0x33;
for (size_t i = 0; i < 0x3d; ++i) {
    destination[i] = encoded_source[i] ^ key;
    key = (key + i) & 0x7f;
}
```

The encoded source is referenced near `DAT_14025d768`. The loop writes plaintext into a **thread-local destination buffer** rather than modifying the source in place. Running the 61-byte recorded sequence from my detection notes produces:

```text
Failed to initialize syscalls - falling back to standard APIs
```

That output is passed to `FUN_1400e3800`, which appears in other message and reporting paths. The wording could be genuine diagnostics, deliberate misdirection, or both; a single string is not enough to call it sandbox deception.

Two other decoders are visible in the main function. One starts with `0x21` and works on several bytes per pass. A registry-related helper, `FUN_1400e5ed0`, uses a **16-bit XOR** beginning at `0x1c` and masking intermediate values with `0x7fff`. Those differences are implementation details, not necessarily separate cryptographic systems. In plain terms this is **runtime string obfuscation**, not meaningful encryption.

## Single-instance coordination

`FUN_1400dd140` creates a **named mutex** and tests `GetLastError()` for `0xb7` (`ERROR_ALREADY_EXISTS`):

```c
HANDLE mutex = CreateMutexA(NULL, FALSE, name);
if (mutex != NULL && GetLastError() != ERROR_ALREADY_EXISTS) {
    return mutex;
}
```

The real function has more branches. When the mutex already exists, it tries `OpenEventA` and signals a named event through `SetEvent`, then enters a bounded retry loop capped at `0x28` (40) passes. This coordinates multiple instances of the sample; the 40 retries are local loop iterations, not 40 network attempts. I did not recover the exact mutex or event names. Logging text such as `Single-instance mutex unavailable` supports the same reading, though the API calls are the stronger evidence.

## Staging and persistence

This is the part of the behavioural analysis best supported by the static evidence.

### Checking whether the sample is already in place

`FUN_1400e2180` calls `GetModuleFileNameW` and builds this suffix:

```text
\WindowsRecovery\Update.exe
```

It compares the **tail** of the current executable path against that suffix using a case-insensitive comparison helper. That is not the same as confirming the file is under `%LOCALAPPDATA%`.

The comparison changes a loop bound back in `FUN_1400bf430`: one branch runs **10** iterations, the other **36**. These bound an initialisation loop; they are not evidence of 10 or 36 network connection attempts.

### Staging the executable

`FUN_1400e7d90` assembles these paths:

```text
%LOCALAPPDATA%\WindowsRecovery\
%LOCALAPPDATA%\WindowsRecovery\Update.exe
```

The imports and calls involved include `CreateDirectoryW`, `SetFileAttributesW`, `DeleteFileW`, and `MoveFileExW`. The observed `MoveFileExW` call passes flags `9`, which combine `MOVEFILE_REPLACE_EXISTING | MOVEFILE_COPY_ALLOWED`. The operation may move the file or fall back to copy-and-delete across volumes, so describing it as a guaranteed copy would be wrong.

The `SetFileAttributesW` argument is `0x80` (`FILE_ATTRIBUTE_NORMAL`), **not** a hidden attribute. My earlier note that the installer hides the file was too strong and has been corrected here. Because the code has conditional branches and failure paths, static review confirms an **attempted installation routine**, not that it succeeded on a given host.

### Registering the Run value

`FUN_1400e5ed0` builds the subkey:

```text
Software\Microsoft\Windows\CurrentVersion\Run
```

It passes `0x80000001` (`HKEY_CURRENT_USER`), and its caller supplies the value name `WindowsRecovery`. The helper puts quotes around the staged path before sending it through the registry-write path. The resulting indicator set is:

| Field | Value |
| --- | --- |
| Hive | `HKEY_CURRENT_USER` |
| Subkey | `Software\Microsoft\Windows\CurrentVersion\Run` |
| Value name | `WindowsRecovery` |
| Executable | `%LOCALAPPDATA%\WindowsRecovery\Update.exe` |
| ATT&CK | [T1547.001 - Registry Run Keys / Startup Folder](https://attack.mitre.org/techniques/T1547/001/) |

This is Run-key persistence for the current user, **not** a Windows service.

## Resolving Windows APIs at runtime

The global pointer `DAT_140317b08` led me to `FUN_140074a00`. That initializer reconstructs `advapi32.dll` as UTF-16 text, calls `GetModuleHandleW`, and falls back to `LoadLibraryW` when necessary. It then builds API names and resolves each with `GetProcAddress`.

The key assignment is:

```c
DAT_140317b08 = GetProcAddress(moduleHandle, "RegSetValueExW");
```

I followed that pointer into `FUN_140075380`, a six-argument wrapper that calls the saved address. This ties the persistence helper to **`RegSetValueExW`** instead of leaving it as an unidentified registry-like function.

Other names resolved by the same routine:

| Purpose | API names |
| --- | --- |
| Registry | `RegOpenKeyExA`, `RegOpenKeyExW`, `RegQueryValueExA`, `RegQueryValueExW`, `RegCloseKey`, `RegCreateKeyExW`, `RegSetValueExW` |
| Tokens | `OpenProcessToken`, `LookupPrivilegeValueW`, `AdjustTokenPrivileges` |
| Security descriptors | `InitializeSecurityDescriptor`, `SetSecurityDescriptorDacl` |
| Identity | `GetUserNameW` |

`DAT_140317ad0` is set to `1` only after every expected entry resolves; otherwise it ends at `0`. None of this means those APIs appear as direct imports in the PE import table. Runtime name assembly and `GetProcAddress` make naive string/import scanning harder, but that fact alone does not prove EDR evasion.

There are also two comparison paths worth noting. `FUN_1402161e0` contains an ASCII-style case-insensitive comparison loop, while another path calls `FUN_140216250`, which uses CRT locale mapping tables. Ghidra displayed the first export with a `void` return type even though callers use its result - a reminder that decompiler signatures are hypotheses to verify against call sites and assembly.

## File access and the `BND!` trailer

`FUN_1400e3d50` prepares Unicode paths with `RtlInitUnicodeString` and calls several internal native-API-like wrappers. When expected state or function pointers are missing it falls back to `FUN_1400dcc40`. That fallback is a straightforward read-only mapping sequence:

```c
CreateFileW(..., GENERIC_READ, ..., OPEN_EXISTING, ...);
GetFileSizeEx(...);
CreateFileMappingW(..., PAGE_READONLY, ...);
MapViewOfFile(..., FILE_MAP_READ, ...);
```

It checks the file size before mapping and keeps the handles, view, and size in an internal structure. This confirms the **Win32 file-mapping fallback**; it does not confirm that the other path uses custom direct syscalls. For that I would need to inspect the native wrappers themselves.

### Appended-data marker

A nearby branch in `FUN_1400e7d90` looks at a file-associated buffer for a four-byte marker:

```text
BND!
```

As a little-endian 32-bit value that is `0x21444e42`. The code also reads what appears to be a trailing length field. It is consistent with a structured trailer or appended-data format, but I have not recovered the layout, the builder's format, or a complete parser. Calling it an extracted configuration would be speculation.

## Workers, timeouts, and the credential pipeline

`FUN_1400bf430` is the orchestrator. It queues a number of tasks with `FUN_1402164ec`, passing callbacks such as `FUN_1400b4af0`, `FUN_1400b4b70`, and `FUN_1400b4d70`. The decompilation also shows reference-counted C++ objects, `std::_Ref_count_obj2<std::mutex>`, and atomic counter updates. Together these support **concurrent tasks with shared state**, but the static view does not tell me exactly what every worker does. I have not labelled a callback as a browser extractor, uploader, or remote-control task without tracing its implementation.

Two bounded waits appear in the main routine. Both read `GetTickCount64` and watch an outstanding-work counter:

```c
// Simplified form of the observed waiting condition.
while (pending_count > 0 && GetTickCount64() - start < 900000) {
    // Wait for outstanding work.
}
```

The limits are **900,000 ms (15 minutes)** and then **120,000 ms (2 minutes)**. A later branch emits a timeout message if work is still pending. These are execution limits, not proof of sandbox evasion. On waiting paths the binary also resolves `Sleep` dynamically from `kernelbase.dll`.

Nearby in the same main routine, two calls happen in order:

```c
FUN_1400d0780(&local_288, local_5b8 + 0xc, local_5b8, local_698);
FUN_1400d46e0(&local_4b8, local_5b8 + 0xc, local_5b8);
```

They are adjacent calls, but their inputs and outputs differ. The first builds a deduplicated **Brute.txt-related** artifact; the second formats structured records into a **Passwords.txt-related** report. I do not assume the password report consumes the first routine's deduplicated result.

## Credential records: two separate routines

### `FUN_1400d0780` - ordered set and `Brute.txt`

I first looked at this function because the size and layout of its allocations suggested a C++ red-black tree. The full decompilation was much more informative. It allocates a **`0x40`-byte (64-byte)** node and points three pointer fields back at the node itself:

```c
plVar7 = (longlong *)FUN_1402051a8(0x40);
*plVar7    = (longlong)plVar7;
plVar7[1] = (longlong)plVar7;
plVar7[2] = (longlong)plVar7;
*(undefined2 *)(plVar7 + 3) = 0x101;
```

That looks like the header/sentinel node of the MSVC STL red-black tree. The node offsets line up as follows:

| Offset | Reconstructed field | Evidence |
| --- | --- | --- |
| `+0x00` | Left-child pointer | Node access and traversal |
| `+0x08` | Parent pointer | Node access and traversal |
| `+0x10` | Right-child pointer | Node access and traversal |
| `+0x18` | Colour and sentinel metadata | Byte accesses and `0x0101` initial value |
| `+0x20` | Embedded string-like value | Copy, comparison, and destruction |
| Total | `0x40` bytes | Allocation and deallocation size |

The container behaves like **`std::set<std::string>`**. The original template type cannot be read from symbols, so this is a high-confidence reconstruction rather than an observed declaration.

The loop walks records with a `0xC0`-byte stride. Depending on a field at `+0x70`, it picks a candidate string from either `+0x40` or `+0x60`, and skips candidates with zero length. The same selection pattern shows up in the password-report serializer. To look up a candidate, the code compares it with an existing node's string using `memcmp` over the shorter length, then uses length equality and ordering branches:

```c
_Size = uVar12;
if (uVar16 < uVar12) {
    _Size = uVar16;
}
iVar5 = memcmp(plVar14, puVar8, _Size);
```

Traversal and conditional insertion through `FUN_14003c610` are what I would expect from an ordered set with unique keys. That supports deduplication of string values - not necessarily whole credential records or every field. It also says nothing about `memcmp` being used as a security check; here it is ordinary string ordering.

If the tree is empty, the function branches to code mentioning `brute_txt`. Otherwise it walks the populated tree, writes the string values to a stream, pulls the accumulated text through `FUN_1400d7c40`, and passes the output to downstream helpers under **`Brute.txt`** and the identifier `brute_txt`. I could not verify what the packaging helper `FUN_14003e440` does in detail. The evidence supports **building and packaging a named text artifact**, not sending it anywhere.

Afterwards the nodes are destroyed and memory is freed:

```c
FUN_14003cd60(plVar11 + 4);
FUN_1402051e4(plVar11, 0x40);
```

The first call fits destruction of the stored string object and the second heap deallocation. I found **no sign of secure wiping** before release, so this is ordinary cleanup rather than anti-memory forensics.

### `FUN_1400d46e0` - indexing and the `Passwords.txt` format

`FUN_1400d46e0` is a separate serialiser. It walks records of the same `0xC0`-byte (192-byte) class and produces an indexed text report. The evidence here is not a function name; it is the assembled field labels, fallback strings, and stream-formatting calls.

| Record offset | Interpretation | Confidence |
| --- | --- | --- |
| `+0x00` | Username-associated string | High |
| `+0x20` | Password-associated string | High |
| `+0x40` or `+0x60` | Alternative string chosen via the condition at `+0x70` | High for selection; purpose unclear |
| `+0x70` | Controls which alternative string is selected | High for use; exact type unclear |
| `+0x80` | Browser or source label | High |
| `+0xA0` | Profile or extra context label | Moderate |
| `+0xC0` | Record stride | High |

This is a list of accessed offsets, **not** a recovered C++ struct. I have not named the conditional `+0x40`/`+0x60` field because its origin and meaning remain unknown.

Missing fields are replaced with visible defaults:

- `N/A` for empty username and password fields;
- `Unknown` for an empty browser/source label;
- `Default` for an empty profile/context label.

Those substitutions are directly in `FUN_1400d46e0`; they are not inferred from what the panel displays.

The formatter starts a counter at **1**, writes a bracketed index, appends the selected fields, and increments for each record. Labels such as `Username:`, `Password:`, and `Browser:` are assembled from short fragments in thread-local storage. A **synthetic** example of the layout looks like this:

```text
[1]
    Username: demo_user
    Password: example_only_not_a_real_password
    Browser: ExampleBrowser (Default)

[2]
    Username: another_demo_user
    Password: synthetic_value
    Browser: ExampleBrowser (Profile 1)
```

These are made-up values for showing field order; this is not a dump from a victim machine, and minor spacing may differ from the real stream output. The loop uses stream helpers including `FUN_1400c9560`, `FUN_1400ca9c0`, and `FUN_1400c9f50`. Once the stream is complete, `FUN_1400d7c40` retrieves its contents and `FUN_14003e440` attaches the buffer to the output name **`Passwords.txt`** and internal identifier **`passwords_txt`**.

What this does and does not show: it is strong evidence of **credential-record formatting and in-memory report construction**, and it marks a useful boundary to follow when tracing the rest of the binary. It does **not** by itself reveal a destination domain, protocol, upload call, or successful exfiltration. Without a verified downstream network path or traffic capture, I am not claiming any of those.

## Detection notes

These come from static analysis and should be correlated with process, file, and registry telemetry. Several are not unique on their own.

| Type | Candidate indicator | Caveat |
| --- | --- | --- |
| Staged file | `%LOCALAPPDATA%\WindowsRecovery\Update.exe` | Strongly supported intended path; other software could reuse the name |
| Staging folder | `%LOCALAPPDATA%\WindowsRecovery` | Intended destination; not proof by itself |
| Autorun value | `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` -> `WindowsRecovery` | Backed by the helper and API resolver |
| Encoded bytes | 61-byte sequence near `DAT_14025d768` | Specific static candidate; test against the EXE |
| Decoded string | `Failed to initialize syscalls - falling back to standard APIs` | Built at runtime; may never appear in plaintext on disk |
| Other strings | `Backend initialization retry...`, `Single-instance mutex unavailable` | Contextual only, not unique signatures |
| Trailer marker | `BND!` | Meaning and prevalence unconfirmed |

In an authorized investigation I would prioritise the process tree around the launched image and its installation attempt, the resolved `WindowsRecovery` file path, creation or modification of the matching `HKCU` Run value, and any network activity nearby. An exact filename by itself is not enough to declare a host compromised.

### Defensive cleanup helper

The repository includes [`cleanup/Invoke-BombayStealerCleanup.ps1`](cleanup/Invoke-BombayStealerCleanup.ps1), a defensive script for checking and removing the specific persistence artifacts documented above. Run it without arguments to scan, use `-Remove` to remove matching artifacts, and add `-WhatIf` to preview removal. It targets `%LOCALAPPDATA%\WindowsRecovery\Update.exe` and the `WindowsRecovery` value under `HKCU:\Software\Microsoft\Windows\CurrentVersion\Run`; as with any cleanup tool, review it before use and do not treat a negative scan as proof that a host is clean.

## Open questions (not conclusions)

1. **NOX lineage.** Old working notes called Bombay a NOX Stealer rebrand. I do not have a source-code comparison or independently verified attribution, so I treat that as **unconfirmed** and keep it out of the title.
2. **Dual-hooking.** A free builder does **not** prove that generated files send data to both a customer and the service operator. That would need configuration or traffic evidence, neither of which is here.
3. **Network exfiltration.** The record serialisation is visible; a demonstrated send path and destination are not.
4. **Mod-to-builder link.** I found the panel through the suspicious JAR, but I have not shown that the JAR delivers the exact `FortniteCheat.exe` generated in the builder.
5. **The `BND!` trailer.** Its format and meaning are unknown.
6. **Compiler attribution.** The Visual Studio 2019 Release library match is one useful clue, not full provenance.
7. **Persistence success at runtime.** The code attempts staging and registry modification; confirming success needs a dynamic trace.

## Closing assessment

This began with a suspicious Minecraft download, moved through a malware-branded web panel, and ended with a Windows executable I generated myself for analysis. The Ghidra pass shows a fairly ordinary native C++ architecture wrapped around runtime-built strings, dynamically resolved APIs, concurrency, named-object coordination, file-mapping fallbacks, and a clear user-level persistence attempt.

The defensible takeaways are the **MSVC-style startup**, **mutex/event coordination**, the **XOR-decoded diagnostic string**, the constructed **`%LOCALAPPDATA%\WindowsRecovery\Update.exe`** path, the **HKCU Run registration path backed by a resolved `RegSetValueExW` pointer**, and the **ordered record-processing and report-formatting calls**. The full record routines also support **red-black-tree string deduplication**, **`Brute.txt`-related artifact construction**, and **indexed `Passwords.txt` report serialisation**. All of that is reproducible from the pseudocode in this write-up. Claims about actual theft, family lineage, dual-hooking, or anti-forensic intent need more evidence.

I am publishing these notes so others can recognise the same implementation patterns and see how the conclusions were reached - without redistributing malware or presenting guesses as facts.

---

*Tooling: Ghidra for static reverse engineering of a test build generated from the observed panel. Screenshots and code excerpts are limited to non-operational analysis; the dashboard image is redacted to remove account and licence details.*

## Contributors

- [zerovexz](https://github.com/zerovexz)
- [btc3000iq](https://github.com/btc3000iq)

---

See [CHANGELOG.md](CHANGELOG.md) for release notes and revision history.
