# nix-config

Configuration files for my NixOS and nix-darwin machines.

Very much a work in progress.

## Homelab Specs

| Component   | Details |
| --- | --- |
| CPU | Ryzen 5 Pro 4650G |
| GPU | NVIDIA T1000 8GB |
| Motherboard | Asus Prime B550M-A AC |
| PSU | Corsair RMX Series (2021), RM850x |
| RAM | NEMIX RAM 32GB (2X16GB) DDR4 2400MHZ PC4-19200 2Rx8 1.2V CL17 288-PIN ECC UDIMM Unbuffered Memory KIT |
| Boot Drive | Patriot P300 M.2 PCIe Gen 3 x4 512GB Low-Power Consumption SSD |
| Cache Drive | Samsung 980 2TB NVMe |
| Drives | 3x Seagate (Recertified) Exos X16 16TB 7200 RPM SATA 6Gb/s 256MB Cache 3.5-Inch Internal Data Center HDD Enterprise Hard Drive (ST16000NM001G) |
| Cooler | Noctua NH-L9a-AM4, Premium Low-Profile CPU Cooler for AMD AM4 |
| Case | Sagittarius 8-bay NAS Chassis with Backboard, ATX Power Supply, MATX Full Height PCIe |

## Services

> This section is generated automatically from the Nix configuration using GitHub Actions and [this cursed Nix script](bin/generateServicesTable.nix)

<!-- BEGIN SERVICE LIST -->
### duck
|Icon|Name|Description|Category|
|---|---|---|---|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/audiobookshelf.svg' width=32 height=32>|Audiobookshelf|Audiobook and podcast player|Media|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/bazarr.svg' width=32 height=32>|Bazarr|Subtitle manager|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/deluge.svg' width=32 height=32>|Deluge|Torrent client|Downloads|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/flaresolverr.svg' width=32 height=32>|FlareSolverr|Proxy server to bypass Cloudflare protection|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/grafana.svg' width=32 height=32>|Grafana|Platform for data analytics and monitoring|Observability|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/bookstack.svg' width=32 height=32>|Grimmory|Self-hosted digital library|Media|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/hermes-agent.svg' width=32 height=32>|Hermes Agent|Personal AI agent workspace|Services|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/home-assistant.svg' width=32 height=32>|Home Assistant|Home automation platform|Smart Home|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/immich.svg' width=32 height=32>|Immich|Self-hosted photo and video management solution|Media|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/jellyfin.svg' width=32 height=32>|Jellyfin|The Free Software Media System|Media|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/png/microbin.png' width=32 height=32>|Microbin|A minimal pastebin|Services|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/nextcloud.svg' width=32 height=32>|Nextcloud|Enterprise File Storage and Collaboration|Services|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/paperless.svg' width=32 height=32>|Paperless-ngx|Document management system|Services|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/prowlarr.svg' width=32 height=32>|Prowlarr|PVR indexer|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/png/questarr.png' width=32 height=32>|Questarr|Video game collection and download manager|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/radarr.svg' width=32 height=32>|Radarr|Movie collection manager|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/sabnzbd.svg' width=32 height=32>|SABnzbd|The free and easy binary newsreader|Downloads|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/seerr.svg' width=32 height=32>|Seerr|Media request and discovery manager|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/bookstack.svg' width=32 height=32>|Shelfarr|Book and audiobook request manager|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/sonarr.svg' width=32 height=32>|Sonarr|TV show collection manager|Arr|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/teslamate.svg' width=32 height=32>|TeslaMate|Self-hosted Tesla data logger|Services|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/uptime-kuma.svg' width=32 height=32>|Uptime Kuma|Service monitoring tool|Services|
|<img src='https://cdn.jsdelivr.net/gh/selfhst/icons/svg/bitwarden.svg' width=32 height=32>|Vaultwarden|Password manager|Services|


<!-- END SERVICE LIST -->

### Hermes Agent on Duck

After [updating Duck](#updating-duck), run these commands on Duck to set your
Hermes sign-in password and connect your preferred model provider. Hermes
keeps the web listener closed until you set up sign-in.

```sh
sudo podman exec -it hermes hermes dashboard password --username acrogenesis
sudo podman exec -it hermes hermes model
sudo systemctl restart podman-hermes
```

From the LAN or over Duck’s Tailscale route, open <https://hermes.rebelduck.cc>
and sign in as `acrogenesis`. In Hermes Desktop, open **Settings → Gateways**,
choose **Remote gateway**, and enter `https://hermes-desktop.rebelduck.cc`.
Choose **Sign in**, use the same account, then **Save and reconnect**. This
address serves the dashboard login that the packaged Desktop client recognizes.
Sessions, workspace files, and provider credentials persist in `/var/lib/hermes`.
To view a bot's desktop on Duck, open **Screen** for that bot in Hermes Desktop
and choose **Start screen**. The Docker image includes TigerVNC, Xfce and Chromium.

## Backups

Duck’s restic jobs are wired through `modules/homelab/backup`, which automatically includes every enabled homelab service that declares a `configDir` or `dataDir`. For this host that resolves to the following application state directories:

- `/var/lib/audiobookshelf`
- `/var/lib/bazarr`
- `/var/lib/deluge`
- `/var/lib/flaresolverr`
- `/var/lib/grimmory`
- `/var/lib/hermes`
- `/var/lib/jellyfin`
- `/var/lib/jellyseerr`
- `/var/lib/keycloak`
- `/var/lib/microbin`
- `/var/lib/nextcloud`
- `/var/lib/paperless`
- `/var/lib/prowlarr`
- `/var/lib/questarr`
- `/var/lib/radarr`
- `/var/lib/sabnzbd`
- `/var/lib/shelfarr`
- `/var/lib/sonarr`
- `/var/lib/slskd`
- `/var/lib/teslamate`
- `/var/lib/vaultwarden`

Two restic targets are configured:

- `appdata-local` → `rest:http://localhost:8000/appdata-local-duck`, runs Monday–Saturday at 05:00 and stores snapshots on `/mnt/user/Backups/Restic`.
- `appdata-s3` → `s3://acrogenesis-homelab/appdata-duck`, runs Sundays at 05:00 and syncs the same set of directories to Backblaze B2 using the credentials in `resticBackblazeEnv`.

Paperless media has its own S3 job (`paperless-s3`) that pushes `${homelab.services.paperless.mediaDir}` (`/mnt/user/Documents/Paperless/Documents`) every Sunday.

Finally, Duck’s `homelab.services.backup.extraPaths` contains `/mnt/user/Media/Photos`, so Immich’s originals live in both restic repositories as well. Scratch areas such as `/mnt/user/Downloads` or `/mnt/user/Downloads.tmp` are intentionally excluded; add them to `extraPaths` if you ever want them in the snapshot set.

Jellyfin's general cache lives at `/var/lib/jellyfin/cache`. Native Trickplay
previews live separately at `/var/lib/jellyfin/native-trickplay` so Jellyfin's
30-day cleanup doesn't remove them. Existing previews move automatically before
Jellyfin starts. Both directories persist across reboots and are excluded from
both appdata backups.

### Omarchy Time Machine client backups

Omarchy clients keep separate encrypted Restic repositories on Duck:

| Client | Repository |
| --- | --- |
| Archy | `/mnt/mergerfs_slow/Backups/TimeMachine/archy` |
| Machy | `/mnt/mergerfs_slow/Backups/TimeMachine/machy` |

The `timeMachineClients` list in Duck's configuration declares each repository.
Boot/activation restores `acrogenesis:acrogenesis` ownership and mode `0700`
after the slow pool is mounted. The mover skips each repository on both pools,
including its permission-repair passes, so it cannot reset them to `share:share`.

Machy authenticates with its own SFTP-only key; its public key is declared in
Duck's configuration. Client SSH private keys and repository passwords stay on
the corresponding client, outside this repository. Each client must keep an
independent recovery-key copy, and uses `~/.config/omarchy-time-machine/config.json`
for its backup schedule and exclusions. This is separate from Duck's appdata
backup repositories and its macOS Time Machine Samba share.

## Updating Duck

Duck uses the tested `nixos-unstable` channel. GitHub refreshes `flake.lock`
daily, while the host pulls and rebuilds on Saturdays at 02:30 Monterrey time.
A newer lock in Git does not mean the running system has been upgraded.

Duck's Immich CUDA worker runs in Podman on `127.0.0.1:3004`. Its image follows
the Immich server version, and both workers use the same model revision. The
CUDA worker processes one request at a time to limit memory use on the T1000.
After verifying a CUDA inference, put `http://127.0.0.1:3004` first in Immich's
Machine Learning URLs and keep `http://127.0.0.1:3003` as the CPU fallback.

Auxiliary stable inputs track the supported 26.05 releases. Nixvim follows the
matching stable or unstable package set for each host, and Refun uses Duck's
maintained unstable input instead of its former 24.11 dependencies.

Duck's `packages.nix` temporarily supplies newer stable releases where the
channel lags, including Glances, Nextcloud, Seerr, Grafana, OpenSSH, Nix,
Paperless, Prowlarr and Unpackerr. The overrides yield to nixpkgs when it catches
up. Glances follows the 4.5.x security branch for Homepage’s v4 API. Seerr 3.5.2
includes upstream security fixes. No insecure-package exception is required.
Paperless uses its matching upstream frontend and required Python dependencies.
The shared OpenSSH overlay also updates the clients used by Mosh and Restic.

The system manager uses systemd 262.2 through `systemd.package`; library
consumers retain the channel's libsystemd build. This applies the runtime patch
release without rebuilding every consumer of the systemd libraries.

Before database or application migrations, store database dumps under a private
directory on `/var/lib` or `/persist`, and snapshot `rpool/nixos/var/lib` and
`rpool/nixos/persist`. `/var/backup` is erased by the root rollback at reboot.
In particular:

- Grimmory uses LinuxServer MariaDB 11.8.10. Its database unit waits for SQL and
  runs `mariadb-upgrade` before starting Grimmory. Stop Grimmory before replacing
  an existing database image, and retain a pre-upgrade database backup.
- The Matter service uses `ghcr.io/matter-js/matterjs-server:stable`, replacing
  the discontinued Python server. It keeps `/persist/opt/services/matter-server`
  and the existing controller fabric. The first start migrates that state; do
  not run both controllers on the network at once. Tmpfiles repairs ownership of
  the Python server's root-owned files so the new container can run as the
  unprivileged homelab user.
- Nextcloud uses version 35. Back up its PostgreSQL database and config before
  upgrading from 34; major releases must be upgraded sequentially.
- Duck runs Nextcloud on PHP 8.5 and disables `session.upload_progress.enabled`
  in its generated PHP configuration, before request parsing. Verify the FPM
  workers use the new runtime and configuration after switching; changing the
  PHP branch alone does not apply the upload-progress security mitigation.
- Duck's Deluge 2.2 uses libtorrent 2.1 with its ABI 1 compatibility interface;
  the default ABI 2 removes settings and status fields Deluge still needs.
  Before changing the backend, stop Deluge and back up its config and resume
  state. Test a copy in an isolated network with read-only media, including
  saved torrents, plugins, and checksum-verified downloads and uploads.
- Unpackerr 1.x preserves the existing headless configuration with
  `listen_addr = ""` inside `[webserver]` so its new web UI is disabled.
- Duck uses PostgreSQL 18 with Immich's VectorChord extension. Before switching
  from 16, back up the shared cluster and rehearse `pg_upgrade` on a copy. Remove
  the obsolete `vectors` extension with `DROP EXTENSION vectors` without
  `CASCADE` after confirming Immich's indexes use VectorChord. Initialize the
  target with checksum settings matching the source (`--no-data-checksums` for
  Duck's 16 cluster), then use `pg_upgrade --check` and `pg_upgrade --copy`.
  Rebuild indexes before refreshing any outdated collation versions. Keep the
  old cluster and persistent backups until all database clients are verified;
  changing the package or data-directory option alone does not migrate data.

Validate with `nix flake check --accept-flake-config`. On a Linux machine with
Docker, run `./bin/nix-docker check` to validate without installing Nix. See the
[local Nix checks](AGENTS.md#local-nix-checks) for the private checkout and ARM64
details.

Pull the changes into `/etc/nixos` on Duck and run the usual live update command.

```sh
sudo nixos-rebuild switch --flake /etc/nixos#duck --accept-flake-config
```

If the kernel, initrd, or kernel modules (including NVIDIA) differ from the booted
generation, a pre-switch check stops the live activation. Stage the update with
this command and reboot Duck when convenient.

```sh
sudo nixos-rebuild boot --flake /etc/nixos#duck --accept-flake-config
```

After rebooting, check `nvidia-smi` and the `podman-immich-ml-cuda` unit. Container
tags are refreshed on service start. Verify the running image digests after
deployment.

## Installation runbook (NixOS)

Create a root password using the TTY

```bash
sudo su
passwd
```

From your host, copy the public SSH key to the server

```bash
export NIXOS_HOST=192.168.2.xxx
ssh-add ~/.ssh/notthebee
ssh-copy-id -i ~/.ssh/notthebee root@$NIXOS_HOST
```

SSH into the host with agent forwarding enabled (for the secrets repo access)

```bash
ssh -A root@$NIXOS_HOST
```

Enable flakes

```bash
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

Partition and mount the drives using [disko](https://github.com/nix-community/disko)

```bash
DISK='/dev/disk/by-id/ata-Samsung_SSD_870_EVO_250GB_S6PENL0T902873K'
DISK2='/dev/disk/by-id/ata-Samsung_SSD_870_EVO_250GB_S6PE58S586SAER'

curl https://raw.githubusercontent.com/notthebee/nix-config/main/disko/zfs-root/default.nix \
    -o /tmp/disko.nix
sed -i "s|to-be-filled-during-installation|$DISK|" /tmp/disko.nix
nix --experimental-features "nix-command flakes" run github:nix-community/disko \
    -- -m destroy,format,mount /tmp/disko.nix
```

- If you're using the three 16 TB Seagate data disks, make sure they are labelled **before** `nixos-install` runs:

```bash
mkfs.xfs -f -L Data1   /dev/disk/by-id/ata-ST16000NM001G-...
mkfs.xfs -f -L Data2   /dev/disk/by-id/ata-ST16000NM001G-...
mkfs.xfs -f -L Parity1 /dev/disk/by-id/ata-ST16000NM001G-...
mount /dev/disk/by-label/Data1   /mnt/data1
mount /dev/disk/by-label/Data2   /mnt/data2
mount /dev/disk/by-label/Parity1 /mnt/parity1
```

Install git

```bash
nix-env -f '<nixpkgs>' -iA git
```

Clone this repository

```bash
mkdir -p /mnt/etc/nixos
git clone https://github.com/notthebee/nix-config.git /mnt/etc/nixos
```

Put the private key into place (required for secret management)

```bash
mkdir -p /mnt/home/notthebee/.ssh
exit
scp ~/.ssh/notthebee root@$NIXOS_HOST:/mnt/home/notthebee/.ssh
ssh root@$NIXOS_HOST
chmod 700 /mnt/home/notthebee/.ssh
chmod 600 /mnt/home/notthebee/.ssh/*
```

Install the system

```bash
nixos-install \
--root "/mnt" \
--no-root-passwd \
 --flake "git+file:///mnt/etc/nixos#hostname" # duck, etc.
```

Unmount the filesystems

```bash
umount "/mnt/boot/efis/*"
umount -Rl "/mnt"
zpool export -a
```

Reboot

```bash
reboot
```

### Nextcloud administrator on a fresh installation

After booting the installed system, create the Nextcloud administrator and add
it to the admin group:

```bash
sudo nextcloud-occ user:add acrogenesis
sudo nextcloud-occ group:adduser admin acrogenesis
```

The first command prompts for the password. Existing installations retain their
users and need neither command. NixOS no longer creates the initial administrator
from `adminuser` and `adminpassFile`; `nextcloudAdminPassword.age` is no longer used.

## Private secrets (`nix-private`)

This flake expects an accompanying secrets repository that provides encrypted payloads and shared network settings. A ready-made template lives in `./nix-private`.

- Copy the `nix-private` directory, update each placeholder `.age` file with real secrets (see below), and edit `nix-private/networks.nix` to match your LAN.
- TeslaMate requires `nix-private/teslamateEnv.age` containing `ENCRYPTION_KEY`, `DATABASE_PASS`, and `RELEASE_COOKIE`.
- Questarr requires a Twitch Developer application client ID and secret for IGDB metadata. Enter them during Questarr's first-run setup; they are stored in `/var/lib/questarr`, so no additional age secret is required.
- Point the flake input at your local copy by setting `secrets = { url = "path:./nix-private"; flake = false; };` in `flake.nix` and refreshing the lock file with `nix flake lock --update-input secrets`.
- Keep the directory private (or push it to your own private Git remote) because it will eventually contain your credentials.
- The fast tier lives on a standalone ZFS pool named `cache` (Samsung 980 PRO NVMe) mounted at `/mnt/cache`. If you ever swap that drive, recreate/import the pool before rebooting or the `fileSystems.${hl.mounts.fast}` mount will fail.
- Time Machine backups are exported from `/mnt/mergerfs_slow/TimeMachine`, i.e. directly from the data array, so macOS sees the full capacity of the slow tier. If you ever move the share to a different mount, update the Samba share definition accordingly.

### Encrypting secrets correctly

Use the helper script to encrypt/decrypt secrets against the right key:

```bash
nix shell nixpkgs#age nixpkgs#ssh-to-age --command ./scripts/reencrypt-age-secrets.sh \
  --personal-key ~/.config/age/ssh_host_ed25519_key \
  --host-public-key ~/.config/age/ssh_host_ed25519_key.pub \
  --recipient-type ssh
```

- Add `--dry-run --yes` first to verify your key can decrypt the existing payloads.
- Drop `--dry-run` once you are ready to rewrite the `.age` files and commit/push them to `nix-private`.
