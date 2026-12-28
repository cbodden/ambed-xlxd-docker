# Changelog

Notable changes to the images in this repository. Versions follow the git tags: `vX.Y.Z` is the xlxd release
the images are built from, `-N` counts the releases of this repository on top of it. Pushing a `vX.Y.Z[-N]` tag
publishes the `:X.Y.Z[-N]` images and a GitHub release whose notes are that version's section below, so add the
section before tagging (see [Building and releasing](./README.md#building-and-releasing)).

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).


## [Unreleased]


## [2.7.2-1] - 2026-12-28

### Changed
- `nxdnreflector` / `p25reflector`: built from [nostar/DVReflectors](https://github.com/nostar/DVReflectors) `8b10868` instead of the last g4klx NXDNClients / P25Clients commits that had the reflectors - same G4KLX code (version 20210912) plus the `Log.cpp` buffer fix (501 -> 540 bytes, DVReflectors #16): a log line over ~473 characters overflowed the buffer
- upstream check: tracks DVReflectors for `NXDN_GIT_REF` / `P25_GIT_REF` (only changes under each reflector's own directory open a PR)
- `nxdndashboard` / `p25dashboard`: ShaYmez NXDN / P25 Reflector-Dashboard2 2.0.3 -> 2.0.4 (`3017cad` #39, `c2b6604` #40): bad log stamps are rejected instead of hiding the live transmission, setup text stays plain text, the On air counter ticks once a second, and logs are read as UTC unless `LOG_TIMEZONE` is set (these images already parsed them as UTC)

### Fixed
- README versions list: XLXd 2.7.2 (still said 2.7.0)


## [2.7.2] - 2026-12-23

### Added
- XLXd: `XLXD_DPLUS_PEER_LOGIN_CALLSIGN` (`[DPlus]`) and `XLXD_JSON_ENABLE` / `XLXD_JSON_BIND_IP` / `XLXD_JSON_APIKEY` (`[JSON]`) for the settings XLXd 2.7.1 / 2.7.2 add to `xlxd.ini`

### Changed
- XLXd 2.7.0 -> 2.7.2 (LX3JL/xlxd `5428e41`, #37; AMBEd unchanged at 1.5.0): REF (DPlus) peering with a registered login callsign and module filtering, the MMDVM close packet (`RPTCL`) is recognised, AMBEd on the same machine works with `LISTEN_IP=0.0.0.0`, and the UDP JSON monitor feed (10001) is opt-in and needs an API key - monitors without the key get nothing
- XLXd: the generated `/xlxd/xlxd.ini` is readable by root only (it can hold the JSON API key)
- Example compose: UDP 10001 (JSON monitor feed) is no longer published - xlxd 2.7.2 turns the feed off by default


## [2.7.0-1] - 2026-12-14

### Fixed
- XLXd: the dashboard no longer fails to start when `EMAIL` is empty or unset - Apache's `ServerAdmin` was
  left without an address (`AH00526: Syntax error on line 202`); it now keeps Apache's default. An address
  with `&` or `/` is no longer mangled in `ServerAdmin` or the dashboard's contact address (#35)


## [2.7.0] - 2026-12-14

### Changed
- XLXd 2.7.0 (upstream 087b42f, #32, #33). XLXd now takes its settings from `xlxd.ini` (`xlxd /xlxd/xlxd.ini`)
  instead of command-line arguments and compiled-in values. The image writes `/xlxd/xlxd.ini` at every start
  from the environment: `XLXNUM`, the container IP and `AMBED` as before, plus new optional `XLXD_*` variables
  for the YSF / IMRS auto-link modules, YSF / NXDN audio trims, DSCP and ports; `XLXD_CONFIG` uses your own
  ini instead. Upstream's annotated copy is in the image as `/xlxd/xlxd.ini.dist` (see
  [XLXd settings](./README.md#xlxd-settings-xlxdini))
- XLXd: the `YSF_AUTOLINK_MODULE` / `IMRS_DEFAULT_MODULE` build args are gone; the same defaults (`G` / `A`)
  are now the run-time `XLXD_YSF_AUTOLINK_MODULE` / `XLXD_IMRS_AUTOLINK_MODULE`
- XLXd 2.7.0's default audio trims differ from 2.6.2: YSF to DMR `10` -> `7` dB and NXDN to DMR `-3` -> `-6` dB
  (DMR to YSF `-4` and DMR to NXDN `-3` are unchanged). Set `XLXD_YSF_TO_DMR=10` / `XLXD_NXDN_TO_DMR=-3` to
  keep the old levels
- XLXd: an `XLXNUM` that isn't `XLX` + 3 letters / digits now stops the container with a message (XLXd 2.7.0
  refuses to start with it)


## [2.6.2-3] - 2026-11-18

### Fixed
- XLXd: the Traffic statistics page no longer gains a phantom 4 GiB+ each way every time the container is
  re-created with a kept vnstat database - `vnstatd` now starts with `--sync`, so the new container's `eth0`
  counters (back at 0) aren't read as a counter wrap (#30)


## [2.6.2-2] - 2026-11-15

### Added
- XLXd: an optional dashboard page of your own (`INFO_PAGE`, `INFO_PAGE_TITLE`, `INFO_PAGE_FILE`) - shows an
  HTML file from `/config` (default `info.html`) under the dashboard's header and menu, with a menu link after
  "Users / Modules". Off by default (#28)


## [2.6.2-1] - 2026-11-15

### Changed
- Builds no longer pull from Docker Hub: Alpine / Ubuntu base images from `mirror.gcr.io/library/...` (same
  digests as Docker Hub's official images), BuildKit from `mirror.gcr.io/moby/buildkit`, the `# syntax=` Dockerfile
  frontend from `mirror.gcr.io/docker/dockerfile`, the AMBEd libftd2xx
  fallback image from GHCR. Three full builds in an hour hit Docker Hub's pull limit (v2.6.2 needed 3 attempts) (#24)
- Builds push to GHCR only; the publish jobs tag GHCR first, then copy the images from GHCR to Docker Hub. A
  Docker Hub limit now only fails the Docker Hub copy (rerun the publish job) - before, it failed the builds and
  left GHCR without the tag too. The post-publish `imagetools inspect` only runs on GHCR (#24)
- XLXd: YSF clients that don't pick a module now land on `G` (`YSF_AUTOLINK_MODULE`, was `A`) - XLX349's modules
  were rearranged and `A` is now the parrot. `IMRS_DEFAULT_MODULE` stays `A` (#26)

### Fixed
- ysfreflector: `docker logs` went silent after the first UTC midnight. The loop that follows the day's log file
  stops `tail` with `timeout` at midnight; `timeout` then exits non-zero and the inherited `set -e` ended the loop
  instead of moving to the new day's file. The logs themselves were fine (`/var/log/ysfreflector`) (#25)
- nxdnreflector / p25reflector / ysfreflector: the daily old-log prune loop could stop the same way on a failed
  `find` (#25)


## [2.6.2] - 2026-11-13

### Changed
- xlxd 2.6.1 -> 2.6.2 and AMBEd 1.4.0 -> 1.5.0 (LX3JL/xlxd `a978f03` -> `f13dfae`): xlxd M17 / YSF protocol
  updates; AMBEd reworked AGC, per-mode gains, bandpass filter and stream-id fixes, configured from `ambed.ini` (#22)
- AMBEd: 1.5.0 takes an ini instead of the listen IP. The image writes `/ambed/ambed.ini` at start - `LISTEN_IP` =
  the container IP, plus every `AMBED_<KEY>` env var (`AMBED_USE_AGC`, `AMBED_PCM_TO_DMR`, ...);
  `AMBED_CONFIG` uses your own ini instead. Upstream's annotated file is `/ambed/ambed.ini.dist` (#22)
- Upstream check no longer runs (as a dry run) on every `v*` tag push - its `push` trigger is limited to branches (#21)

### Removed
- AMBEd `USE_AGC` build arg. It never took effect (the `sed` didn't write `main.h`), so AMBEd always ran with
  AGC on; set `AMBED_USE_AGC=0` to turn it off (#22)


## [2.6.1-4] - 2026-11-13

### Added
- NXDNReflector / P25Reflector images (`cbodden/nxdnreflector-docker`, `cbodden/p25reflector-docker`): G4KLX's
  reflectors built from the last NXDNClients / P25Clients commits that had them (removed upstream Feb 2023,
  version 20210912, pinned by `NXDN_GIT_REF` / `P25_GIT_REF`), ini written from the environment, peered into
  xlxd with `NXDN_PEER` / `P25_PEER` (#10)
- NXDN / P25 reflector dashboards (`cbodden/nxdndashboard-docker`, `cbodden/p25dashboard-docker`): ShaYmez
  NXDNReflector-Dashboard2 / P25Reflector-Dashboard2 2.0.3, config from the environment, `DASHBOARD_PATH` for a
  reverse-proxy prefix; optional dated reflector log files for them (#11)
- Optional YSF reflector (`cbodden/ysfreflector-docker`, IU5JAE's pYSFReflector3, pinned `PYSF_GIT_REF`) and its
  pYSF3 dashboard (`cbodden/ysfdashboard-docker`), peered into xlxd (#12)
- `cbodden/ysfdashboard2-docker`: ShaYmez YSFReflector-Dashboard2 2.0.3 for the YSF reflector (#13)
- XLXd dashboard switches from the environment: `REFLECTORS_PAGE`, `IRCDDB_PAGE` / `IRCDDB_URL`, `TRAFFIC_PAGE`
  (vnstatd s6 service), `LASTHEARD_LIMIT`, `REPEATERS_LIMIT`, `PEERS_LIMIT`, `PAGE_REFRESH`, `IP_DISPLAY` (#9)
- Weekly upstream check also watches pYSFReflector3 and the three Dashboard2 repos (#14)
- This changelog, and a GitHub release for each `v*` tag (#18)

### Changed
- AMBEd: two-stage build - ambed is compiled in a build stage and the image is a clean ubuntu with only ambed,
  libftd2xx, s6-overlay and `kmod` / `lsof` / `sudo`. The compiler (~168 MiB compressed) is no longer shipped;
  `curl` / `wget` are gone from the image. The build fails if ambed or libftd2xx is missing a runtime library.
  Image 214 -> 54 MiB compressed (amd64) (#16, #19)
- XLXd: YSF auto-link and IMRS default module are `A` again, set by the new build args `YSF_AUTOLINK_MODULE` /
  `IMRS_DEFAULT_MODULE` - upstream 2.6 moved both to `B`, the parrot module on XLX349 (#8)

### Fixed
- Dashboard2 (NXDN / P25 / YSF) last-heard and linked times shown in the right time zone (#13)


## [2.6.1-3] - 2026-11-09

### Changed
- s6-overlay 3.2.1.0 -> 3.2.3.2 in AMBEd and XLXd; services registered in the new
  `/etc/s6-overlay/user-bundles.d` location (#6, #7)
- Weekly upstream check opens a pin-bump PR into `testing` instead of an issue, and also checks s6-overlay
  releases (#5)


## [2.6.1-2] - 2026-11-09

### Added
- XLXd `AMBED` env var for the transcoder host (default `ambed`); startup warns when it doesn't resolve (#4)

### Fixed
- Transcoding was silently off when the AMBEd service wasn't named `ambed` - the host was hardcoded (#4)
- `COMMENT` was never applied to the dashboard (#4)
- Example compose: duplicate services key dropped xlxd, quoted list values, missing `/config` volume (#4)

### Changed
- README rewritten for the current setup: images and tags, host setup, env vars, volumes, ports, CI (#4)


## [2.6.1-1] - 2026-11-08

### Added
- Weekly upstream check of LX3JL/xlxd against `XLXD_GIT_REF` (#2)

### Fixed
- Module names past E: `MODULEA`..`MODULEZ` all apply, and F / G no longer show without a title (#3)
- `ENV` defaults: the legacy `ENV key value` form set `CALLHOME` / `MODULES` to junk strings; real defaults now
  (`CALLHOME=false`, `PORT=80`, `TZ=UTC`, `MODULES=26`) (#3)
- Dashboard 2.4.7 html-escapes module names: `<br>` in a module name works again (#3)
- Dashboard header image alt text is `XLXNUM` (#3)


## [2.6.1] - 2026-11-08

### Changed
- xlxd 2.6.1 / AMBEd 1.4.0 (LX3JL/xlxd pinned at `a978f03`)
- XLXd uses the classic dashboard (dashboard1, 2.4.7) from the upstream split; adds `php84-curl`
- M17 17000/udp exposed and in the example compose

### Added
- GitHub Actions builds of AMBEd and XLXd for amd64 + arm64 on native runners, pushed to Docker Hub and GHCR:
  `testing` -> `:test`, `main` -> `:latest`, `vX.Y.Z` tags -> `:X.Y.Z`, weekly rebuild of `main`
- AMBEd: libftd2xx 1.4.33 falls back to the previously published image when ftdichip.com refuses the download;
  optional `UBUNTU_MIRROR` build arg


[Unreleased]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.7.2-1...HEAD
[2.7.2-1]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.7.2...v2.7.2-1
[2.7.2]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.7.0-1...v2.7.2
[2.7.0-1]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.7.0...v2.7.0-1
[2.7.0]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.2-3...v2.7.0
[2.6.2-3]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.2-2...v2.6.2-3
[2.6.2-2]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.2-1...v2.6.2-2
[2.6.2-1]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.2...v2.6.2-1
[2.6.2]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.1-4...v2.6.2
[2.6.1-4]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.1-3...v2.6.1-4
[2.6.1-3]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.1-2...v2.6.1-3
[2.6.1-2]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.1-1...v2.6.1-2
[2.6.1-1]: https://github.com/cbodden/ambed-xlxd-docker/compare/v2.6.1...v2.6.1-1
[2.6.1]: https://github.com/cbodden/ambed-xlxd-docker/releases/tag/v2.6.1
