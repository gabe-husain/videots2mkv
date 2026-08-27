# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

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
