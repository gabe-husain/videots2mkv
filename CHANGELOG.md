# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [1.0.1] — 2026-08-27

### Fixed
- **A partial MakeMKV failure was reported as success.** MakeMKV can fail on
  individual titles and still exit 0 having written the rest; the only record
  is its own `N titles saved, M failed` summary line. Judging success by
  "did any MKV appear" meant a feature film could go missing behind a dozen
  successful featurettes. Failures are now detected, reported in full — with
  MakeMKV's own stated reason — and the dropped titlesets are recovered with
  ffmpeg. If nothing can be recovered the run exits `8` instead of `0`.
- **Audio and subtitle tracks came out in the wrong order and untagged.**
  ffmpeg discovers VOB substreams in the order packets appear, so `0x81` could
  precede `0x80` and players defaulted to the wrong language. Track order now
  follows the disc's own IFO index, and every track carries its language.

### Added
- `--check` now reported alongside a per-disc failure summary.
- Exit code `8`: finished, but some titles could not be recovered.
- Seven more tests, including a fake `makemkvcon` that reproduces a partial
  failure, and assertions that the dropped title is recovered.

## [1.0.0] — 2026-08-27

First release.

### Added
- `videots2mkv`, converting a DVD `VIDEO_TS` folder into playable MKV files.
- Two-tier ripping: MakeMKV when it accepts the disc, an ffmpeg VOB remux when
  it does not. Some structurally damaged discs are readable by ffmpeg but
  rejected outright by MakeMKV, so the fallback is load-bearing, not cosmetic.
- CSS detection that reads `PES_scrambling_control` out of the DVD pack
  structure and refuses encrypted folders instead of writing a broken file.
- Detection of folders that are still being copied.
- `--check`, verifying every dependency including the specific ffmpeg muxer
  and demuxer the conversion needs.
- A Finder service, installed to `~/Library/Services`.
- `videots2mkv-smoke`, a 41-assertion suite running against synthesised
  DVD fixtures.
