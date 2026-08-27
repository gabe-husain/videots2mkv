# videots2mkv

Turn a DVD `VIDEO_TS` folder into a playable `.mkv` — from Finder's right-click
menu or the command line.

```
Some Movie/                        Some Movie.mkv
└── VIDEO_TS/          ────▶       (video + audio + subtitles, chapters intact)
    ├── VTS_01_1.VOB
    ├── VTS_01_2.VOB
    └── ...
```

- **Two ways to rip.** MakeMKV when it accepts the disc, an ffmpeg remux when
  it doesn't. That fallback is the whole point — see [Why two methods](#why-two-methods).
- **Lossless.** Streams are copied, never re-encoded. A rip is disk-speed
  fast, not CPU-bound: a 3 GB DVD takes about 30 seconds.
- **Refuses encrypted discs** rather than writing a broken file.
- **Never silently drops a title.** If MakeMKV fails partway, it says so and
  recovers what was lost.
- **Entirely local.** No network connections, no telemetry. See [Privacy](#privacy).

---

## Install

### One line

```bash
curl -fsSL https://raw.githubusercontent.com/gabe-husain/videots2mkv/main/install.sh | bash
```

Installs into a `bin` directory already on your `PATH` and drops the Finder
service into `~/Library/Services`. No `sudo`, nothing outside your home folder.

### Installer package

Download `videots2mkv-x.y.z.pkg` from the
[latest release](https://github.com/gabe-husain/videots2mkv/releases/latest)
and double-click it.

The package is **not notarized** (that needs a paid Apple Developer account),
so Gatekeeper will refuse the first double-click. Right-click the `.pkg` →
**Open** → **Open**, and it installs normally. If you would rather not do that,
use the one-line installer above — it has no such restriction.

### From source

```bash
git clone https://github.com/gabe-husain/videots2mkv.git
cd videots2mkv
make install
```

### Verify

```bash
videots2mkv --check
```

Checks every dependency, including whether your particular ffmpeg build has
the MPEG-PS demuxer and Matroska muxer this needs. Run it before your first rip.

---

## Requirements

| | | |
|---|---|---|
| **macOS 11+** | required | Apple silicon and Intel |
| **ffmpeg** | required | `brew install ffmpeg` — supplies `ffmpeg` and `ffprobe` |
| **python3** | required | Ships with Xcode CLT: `xcode-select --install` |
| **[MakeMKV](https://makemkv.com)** | recommended | Better title, chapter and subtitle handling. DVD support is free and does not expire. |

Without MakeMKV every disc takes the ffmpeg path. Still playable, but titles
aren't split per episode and naming is cruder.

---

## Usage

### Finder

Right-click a DVD folder → **Services** → **Rip VIDEO_TS to MKV**.

You can select several folders at once. A notification tells you when each one
finishes or why it stopped. Progress is written to
`~/Library/Logs/videots2mkv.log`.

> Finder files this under **Services** rather than the **Quick Actions**
> submenu. Both are the same right-click menu; only the grouping differs.

### Command line

```bash
videots2mkv "/Volumes/Media/Some Movie"          # the folder holding VIDEO_TS
videots2mkv "/Volumes/Media/Some Movie/VIDEO_TS" # or VIDEO_TS itself
videots2mkv /Volumes/Media/*/                    # or a batch
```

A bad folder in a batch doesn't stop the rest; the exit code reports the worst
result.

### Options

| Option | Default | |
|---|---|---|
| `--minlength SEC` | `120` | Ignore titles shorter than this. Lower it for TV discs with short episodes. |
| `--outdir DIR` | alongside the source | Where to write the MKVs. |
| `--method auto\|makemkv\|ffmpeg` | `auto` | Force one path. `auto` tries MakeMKV, then ffmpeg. |
| `--force` | off | Overwrite existing output. |
| `--dry-run` | off | Report what would happen; write nothing. |
| `--no-notify` | off | Suppress desktop notifications. |
| `--log FILE` | none | Append a transcript. Omit it and nothing is logged. |
| `-v`, `--verbose` | off | Progress on stderr. |
| `--check` | | Verify dependencies and exit. |
| `--version` | | Print the version. |

---

## Where the output goes

Beside the folder you pointed at — a sibling, not inside it.

**One title** → `<parent>/<FolderName>.mkv`

```
Movies/
├── Some Movie/          ← untouched
│   └── VIDEO_TS/
└── Some Movie.mkv       ← new
```

**Several titles** (TV discs) → a folder of numbered files. Since that path is
the DVD folder itself, they land next to `VIDEO_TS`:

```
Movies/
└── Some Series/
    ├── VIDEO_TS/
    ├── Some Series - 01.mkv
    └── Some Series - 02.mkv
```

Use `--outdir` to send output elsewhere. Ripping happens in a hidden staging
directory and only moves into place on success, so an interrupted run never
leaves fragments behind. Existing files are never overwritten without `--force`.

---

## Audio and subtitles

Every stream on the disc is copied through: all audio tracks, all subtitle
tracks, and chapter markers.

Track order and languages come from the disc's own **IFO** index rather than
from ffmpeg's discovery order. This matters: ffmpeg finds VOB substreams in
whatever order packets happen to appear, so a French track stored as `0x81`
can be discovered before the English `0x80` and end up as track 1, leaving
players defaulting to the wrong language with nothing labelled. Tracks are
emitted in disc order and tagged, so the first audio track is the disc's
first audio track.

DVD subtitles are **bitmap** images (`dvd_subtitle` / VOBSUB), not text. They
copy into the MKV as a selectable track that any player can switch on. They are
not converted to SRT — that requires OCR, which is out of scope here.

Nothing is ever downloaded. If a disc has no subtitle tracks, the output has
none; that is the disc, not the tool. Check what a disc actually carries:

```bash
ffprobe -probesize 200M -analyzeduration 200M "Some Movie/VIDEO_TS/VTS_01_1.VOB"
```

> MakeMKV applies its own track-selection preferences. If you have configured it
> to keep only certain languages, that carries over to rips that take the
> MakeMKV path. The ffmpeg fallback always takes everything.

---

## Encrypted discs

Most `VIDEO_TS` folders already on a hard drive are decrypted, because the tool
that copied them decrypted them on the way. A folder copied straight off a CSS
disc in Finder is not, and remuxing it produces a file that looks fine and plays
as noise.

`videots2mkv` detects this before doing any work. It reads the DVD pack
structure and checks `PES_scrambling_control` in the PES headers, sampling at
three points through the largest VOB so a clear leader can't mask a scrambled
body. If any scrambled packet turns up it stops with exit code `4` and writes
nothing.

The fix is to re-rip from the physical disc with MakeMKV, which decrypts as it
reads. This tool will not decrypt anything.

---

## Why two methods

MakeMKV is better when it works: it reads the IFO structure, so it knows where
titles begin and end, names tracks properly, and splits episodes.

But it refuses discs whose structure is damaged, and refuses them completely —
`Failed to open disc`, zero titles — even when every VOB is perfectly readable.
Home-burned and older pressed discs hit this often. The ffmpeg fallback ignores
the IFO files entirely and byte-concatenates the VOBs, which is exactly what
they were designed for.

So: MakeMKV first, ffmpeg when MakeMKV comes back empty.

Two details that matter if you're reading the source:

- `makemkvcon` **exits 0 even when it fails**, so success is judged by whether
  MKV files actually landed on disk.
- A VOB remux needs `-fflags +genpts`, or ffmpeg aborts with
  `Can't write packet with unknown timestamp`.

---

## Privacy

- **No network connections.** Not for updates, not for metadata, not for
  subtitles, not for telemetry. A smoke test asserts the source contains no
  network calls, so a regression fails the build.
- **No analytics** of any kind. Nothing is counted or reported.
- **Nothing leaves your machine.** Every file read and written is one you named.
- **Logging is opt-in.** Without `--log` nothing is written. The Finder service
  passes `--log ~/Library/Logs/videots2mkv.log`; that file stays local and
  contains folder paths and titles. Delete it whenever you like, or edit the
  service to drop the flag.
- **The installer** downloads only from this repository and writes only to your
  own home directory.

One caveat outside this tool's control: **MakeMKV** contacts its own servers to
check for updates and license status. That's MakeMKV's behavior, not this
tool's. Disable it in MakeMKV under *Preferences → General*, or run
`--method ffmpeg` to avoid invoking it at all.

---

## Exit codes

| | |
|---|---|
| `0` | Success |
| `1` | Usage error |
| `2` | Not a usable `VIDEO_TS` folder |
| `3` | Folder is still being copied |
| `4` | Disc is CSS-encrypted |
| `5` | All rip methods failed |
| `6` | Output exists (use `--force`) |
| `7` | Nothing longer than `--minlength` |
| `8` | Finished, but some titles could not be recovered |

---

## Limitations

- **A disc can advertise tracks it doesn't have.** If a menu offers French
  subtitles and you get English, check the disc rather than the rip:
  `videots2mkv --dry-run -v` reports what the IFO actually declares.
- **The ffmpeg fallback can't split episodes.** It produces one MKV per
  titleset. A TV disc that MakeMKV rejects comes out as a single long file with
  all episodes back to back. Splitting requires parsing PGC cell tables out of
  the IFO files.
- **DVD only.** Blu-ray `BDMV` folders are not supported.
- **No decryption**, by design.
- **Not notarized**, so the `.pkg` needs a right-click → Open the first time.

---

## Testing

```bash
make test
```

48 assertions covering path resolution, incomplete copies, CSS detection,
output naming, overwrite protection, dependency checking, partial MakeMKV
failures (via a fake `makemkvcon`) and the MakeMKV→ffmpeg fallback chain. Fixtures are real DVD-compliant MPEG-2 program
streams synthesised with ffmpeg, so the suite is hermetic and takes about a
minute. The encrypted-disc fixture is a genuine VOB with its
`PES_scrambling_control` bits flipped on.

To additionally test against a real disc — including that every audio and
subtitle track survives the remux:

```bash
videots2mkv-smoke --real "/path/to/Some Movie"
```

---

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/gabe-husain/videots2mkv/main/uninstall.sh | bash
```

or `make uninstall` from a clone. Your ripped files are left alone.

---

## Legal

For format-shifting discs you own. You are responsible for complying with the
law where you live. This tool does not circumvent copy protection: it detects
encryption and refuses to proceed.

## License

MIT — see [LICENSE](LICENSE).
