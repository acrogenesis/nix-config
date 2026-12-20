# AGENTS Checklist & Notes

Remember you are not connected to the homelab directly, if you need to run any commands on #duck ask me to run it for you.

## Local Nix checks

Run `nix flake check --accept-flake-config` before finishing tasks. On machy or
another Linux machine without Nix, use the repository's Docker wrapper.

```sh
./bin/nix-docker check
```

The wrapper uses the official Nix image for the Docker host's architecture and
mounts this repository and the actual private `../nix-private` checkout
read-only. Set `NIX_PRIVATE_DIR` if the private checkout is elsewhere. To check
the locked inputs, use the private revision recorded in `flake.lock`. The
`check` shortcut supplies that checkout as the `secrets` input without writing
the lock file. Docker removes the container and its Nix store after each run.

On ARM64, the default check evaluates Duck's NixOS configuration and skips the
x86-64-specific checks. From machy, you can evaluate those checks with the
following command.

```sh
./bin/nix-docker check --system x86_64-linux --no-build
```

Use Duck or x86-64 CI for native builds. Arguments other than the `check`
shortcut go straight to `nix`. For example, `./bin/nix-docker --version` reports
the CLI version. For other flake commands that need the private input, pass
`--override-input secrets path:/secrets --no-write-lock-file` and use
`path:/workspace` as the flake reference.

## Documentation hygiene

- Update `README.md` whenever install steps or supported hosts change.
- Keep `docs/removed-services.md` in sync with config changes (add items when disabling, remove when re-enabling).
- Mention new secrets or hardware requirements in `nix-private/README.md`.

## Key learnings (2026-12-20)

- Jellyfin's daily cache cleanup deletes files by modification time after 30 days.
  Native Trickplay's `CacheDirectory` is the exact preview directory, not its
  parent. Keep it outside `services.jellyfin.cacheDir` and out of both Restic
  jobs. Run the migration as the Jellyfin user before the server starts.

## Key learnings (2026-12-10)

- Duck's Nextcloud apps come from the NixOS generation. Enabling the separate
  store updater while the app store is disabled makes its systemd timer fail.
- Shelly Exporter 3.3.0 requires Java 25 for both Maven and the running exporter.
  Set `mvnJdk` and use the same JDK in the service wrapper.

## Key learnings (2026-12-05)

- Use a digest-only image reference for pinned Podman containers. Podman rejects
  the combined `name:tag@sha256:…` form. Record the release tag in a comment.
- Hermes loads site settings from `/etc/hermes/config.yaml`. Mount the listener
  and trusted proxy settings there so the password and model setup commands
  can still write the profile under `/opt/data`.

## Key learnings (2026-11-15)

- Glances 4.5.9 replaces insecure python-jose with PyJWT. Its SMART tests need
  pySMART as a check input even when that optional plugin is not installed at
  runtime. Its browser test server also needs an API readiness wait instead of a
  fixed startup sleep. Preserve the SMART and credential-sanitization assertions.
- systemd 262.2 changed the symlink checks in `src/core/taint.c`; the existing
  NixOS unmerged-usr patch must be rebased. Duck selects the runtime through
  `systemd.package`, retaining the channel's library builds.
- Paperless 3.4.2 works with Torch 2.15 (3,902 upstream tests passed). Limit the
  dependency-cap relaxation to that tested pair. Use `overrideAttrs` here to
  preserve the package's `override` method required by the NixOS module.
- Nixvim needs a matching stable/unstable input and an explicit Home Manager
  package set so its existing license policy is preserved.
- Override OpenSSH in the package overlay, not only `programs.ssh.package`:
  Restic and Mosh otherwise retain their separately referenced old SSH client.

## Key learnings (2026-11-09)

- Deluge 2.2 needs libtorrent's ABI 1 compatibility interface when using 2.1.
  Its default ABI 2 rejects `ignore_resume_timestamps` and removes legacy
  torrent-status properties. Duck overrides the 2.1 CMake definition for both
  the library and Python bindings; retain the existing setuptools workaround.
  Rehearse with copied resume state, plugins and real transfers before switching,
  and take a cold backup of the live state for rollback.
- Duck's Nextcloud uses PHP 8.5. Set `session.upload_progress.enabled = 0`
  through `services.nextcloud.phpOptions` so the mitigation applies before
  request parsing. Check the actual FPM unit's binary and generated INI, and
  replace its workers after deploying; a CLI version check alone is insufficient.
- Current Immich supports PostgreSQL 18 and Duck already uses VectorChord.
  The old pgvecto.rs restriction below is historical. Before the 16-to-18
  upgrade, remove the unused `vectors` extension without `CASCADE`, rehearse
  `pg_upgrade --check` and `--copy` on a clone, and match source checksums when
  initializing the target (18 enables them by default). Rebuild affected
  indexes before refreshing collation metadata. The startup guard must refuse
  an empty 18 cluster while an old 16 or 14 cluster exists.
- The old `home-assistant-libs/python-matter-server:stable` image is frozen at
  8.1.0. Duck now uses `matter-js/matterjs-server:stable`, running as the homelab
  user. Preserve and back up the existing data directory before its first-start
  migration; tmpfiles must repair the Python server's root-owned fabric files.
  Never run both controllers on the production network at the same time.
- Grimmory's MariaDB unit must finish `mariadb-upgrade` before the application
  starts. The 11.4 to 11.8 migration was checked on an isolated snapshot copy.
  OCI units explicitly set `TimeoutStartSec = 0`; use `lib.mkForce` when setting
  a finite timeout for the readiness and upgrade check.
- `/var/backup` is on Duck's rolled-back root. Keep manual migration backups on
  `/var/lib` or `/persist` so they survive the reboot.
- Microbin's channel recipe omits zstd and SQLite while its Rust crates link
  against those system libraries. Duck adds both to the package's build inputs.
- Unpackerr 1.x enables its HTTP server by default. The empty `listen_addr`
  setting must be inside `[webserver]`; a top-level setting is ignored.
- Duck's temporary package overrides cover stable releases ahead of the tested
  channel. Paperless needs its matching frontend, django-guardian and API docs
  assets; Prowlarr's bundled .NET tracing provider needs the UST 0 compatibility
  library. Build these packages and the full system, not just `flake check`.

## Key learnings (2026-11-06)

- Lego now spells the fixed DNS propagation wait flag
  `--dns.propagation.wait`. The old `--dns.propagation-wait` makes renewals exit
  before contacting the CA, allowing the shared wildcard certificate to expire.
- Scripted initrd is removed in Duck's nixpkgs revision. Remove
  `boot.initrd.systemd.enable` declarations while retaining the systemd initrd
  rollback service; systemd initrd is now unconditional.
- Nextcloud no longer accepts `config.adminuser` or `config.adminpassFile`.
  Existing users persist; on fresh installations, create the administrator using
  `nextcloud-occ user:add` and `nextcloud-occ group:adduser admin` (see README).
- The custom Keycloak trusted-device plugin and Shelly exporter needed refreshed
  `mvnHash` values with this nixpkgs update, with their source versions unchanged.
  `flake check` does not build these packages; validate the full Duck system too.
- Set both `services.paperless.user` and `services.paperless.group` for Duck's
  shared homelab account. The default `paperless` group is not created with a
  custom user, and the secret-key generator otherwise fails with `216/GROUP`.

## Key learnings (2026-09-13)

- Jellyfin 12 rejects legacy `encoding.xml` files with an empty
  `EncoderPreset`, then falls back to software transcoding. Duck declares NVENC
  through `services.jellyfin.hardwareAcceleration` and enables
  `forceEncodingConfig` so each start gets a schema-valid configuration.
- Duck's immutable root rollback erases `/var/cache` on every reboot. Keep
  Jellyfin's general cache and Native Trickplay previews on persistent storage.
- NixOS only adds its default Paperless user to the generated Redis instance's
  socket group. Duck runs Paperless as the shared homelab user, so the Paperless
  module must explicitly add that user to
  `config.services.redis.servers.paperless.group`; otherwise the scheduler,
  task queue, and web stack fail with `EACCES` on the Redis socket.

## Key learnings (2026-08-01)

- Questarr's Alpine image ships `7zip-bin`'s x86_64 p7zip 16.02 binary without
  its executable bit or glibc loader, and the old extractor cannot read common
  classic `.rar`/`.r00` game release sets even after those are supplied. The
  Questarr module mounts a Nix-built CLI-compatible wrapper at the path expected
  by `node-7z`: RAR extraction uses `unrar`, while other formats retain `7za`.
- Questarr 1.4.0's `hardlink` import mode calls `link(2)` on the unpacked
  directory itself instead of recursively linking its files, which fails with
  `EPERM`. Use `move` mode for auto-unpacked game imports; the unpack directory
  is temporary, so the move does not disturb Deluge's source archives.

## Key learnings (2026-07-31)

- Questarr's GHCR `latest`, `production-sha-fcede1d`, and `v1.4.0` tags all
  reference the same OCI index, but its x86_64 child manifest is missing from
  GHCR. The identical image on Docker Hub is complete, so Duck uses
  `docker.io/doezer/questarr:latest`.

## Key learnings (2026-07-28)

- The TeslaMate input follows upstream's default branch rather than a release
  tag. `flake.lock` still freezes the deployed revision; run
  `nix flake update teslamate` to advance it.
- TeslaMate 4 drops ARMv7 support, but Duck is x86_64 and is unaffected. The
  NixOS unit runs database migrations in `ExecStartPre`; take a database backup
  before deploying a major update.
- Deluge 2.2.0 imports `pkg_resources`, which setuptools 82 removed. Duck
  overrides only Deluge's Python package set to use `setuptools_80` until
  Deluge or nixpkgs migrates away from `pkg_resources`.

## Key learnings (2026-02-09)

- On Duck, `acme-order-renew-rebelduck.cc.service` can fail DNS-01 propagation checks even when Cloudflare's API shows `_acme-challenge.rebelduck.cc` TXT records were created. During failures, authoritative queries (`hugh.ns.cloudflare.com`) and recursive lookups (`1.1.1.1`) still return "no TXT record", and renew exits status `11`.
- Mitigation in `modules/homelab/services/default.nix`: keep `dnsPropagationCheck = true` and set `extraLegoFlags = [ "--dns.propagation.wait" "5m" ]` for `security.acme.certs.${config.homelab.baseDomain}` so lego uses a fixed wait before validation instead of failing early on local propagation checks. This uses the current flag spelling (updated 2026-11-06).

## Key learnings (2026-02-11)

- TeslaMate `v2.x` enforces PostgreSQL compatibility at runtime and fails startup on PostgreSQL 14 (`PostgreSQL version 14.20 is not supported. Only 16.7 and 17.3 and 18.0 are supported.`).
- At that time Duck used `services.immich.database.enableVectors = true`
  (pgvecto-rs), which blocked PostgreSQL 17+. This is superseded by the
  VectorChord setup and PostgreSQL 18 migration noted above.

## Key learnings (2025-11-10)

- hddfancontrol v2 *requires* at least one PWM path per instance in `<path>:<start>:<stop>` form. Leaving the list empty still emits `-p` without an argument, so the daemon bails out (systemd status code 2). Duck resolves the nct6775 `hwmon` index at service start because the numeric index changes across boots, and starts fan control after `systemd-modules-load.service`.
- Paperless-ngx services need explicit `RequiresMountsFor` on `/mnt/user/Documents/Paperless/{Documents,Import}` (see `modules/homelab/services/paperless-ngx/default.nix`) or systemd fails to enter the namespace with status 226 whenever those ZFS mounts lag during boot.
- `kernel.unprivileged_userns_clone=0` means systemd can't honor `PrivateUsers`. Force `PrivateUsers = false` for every Paperless unit in the same module, or the ExecStartPre wrapper exits early with 226/NAMESPACE.

## Key learnings (2025-05-08)

- Always reconcile `modules/machines/*/secrets/default.nix` with any services you disable; lingering entries force nonexistent secrets.
- SnapRAID configuration assumes distinct parity and data disks. Match the labels (`Data1`, `Data2`, `Parity1`) to real hardware to avoid evaluation failures.
- Agenix needs both a valid recipient list (`secrets.nix`) and a path to the private key (`~/.config/age/keys.txt`) before `agenix -e` works.
- Cloudflare integration involves more than DNS challenges—tunnels and fail2ban rely on additional API credentials.
- The stock disko config assumed mirrored SATA boot drives; update `zfs-root.bootDevices` and `modules/machines/nixos/duck/disko.nix` when switching to a single NVMe.

Add new dates/notes as you discover more quirks so future edits stay smooth.
