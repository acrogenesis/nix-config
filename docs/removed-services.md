# Removed Optional Services

- **Borg backup to Aria** (`modules/machines/nixos/duck/backup/default.nix`)
  Aria was removed from this fork, and the backup job pushed to `ssh://share@aria`. Bringing it back requires a new target host and the corresponding secrets (`borgBackupKey`, `borgBackupSSHKey`).

- **Readarr** (homelab Arr stack)
  Removed from the homelab stack; the module (`modules/homelab/services/arr/readarr`) and custom package overlay (`pkgs/readarr-faustvii`) were deleted. Recreate the module and package if you want Readarr again.

- **AudioBookRequest** (`modules/homelab/services/audiobookrequest`)
  Replaced by Shelfarr for book/audiobook requests because ABR does not import, organize, or scan completed Audiobookshelf downloads.

- **Technitium DNS**
  Removed from the homelab services; the module (`modules/homelab/services/technitium`) and duck service stanza were deleted. Re-add both (and any required DNS configuration) to bring it back.

- **openGym** (workout tracker)
  Tried and dropped; the module (`modules/homelab/services/opengym`, including its read-only MCP package) and the duck service stanza were deleted, along with `/var/lib/opengym`. Restore them from git history to bring it back.

- **Keycloak**, **Nextcloud**, **Vaultwarden**, **Paperless**, **Navidrome**, **Miniflux**, **Microbin**, **Radicale**, **InvoicePlane**, **WireGuard netns**
  These homelab services are currently disabled. Their `.age` secrets are commented out; re-enable them only after you recreate the necessary secrets and infrastructure (Cloudflare tunnels, databases, etc.).

- **pgBackRest repository for Valiot's Postgres**
  The databases moved from archy to AWS and their backups go to S3. The `pgbackrest` SFTP account, its bind mount, its MACs in sshd and the 1.2 TB in the repository are gone. The first switch without them leaves two empty folders to delete by hand, `/mnt/mergerfs_slow/pgbackrest` and `/var/lib/pgbackrest-sftp`.

- **Additional data drive**
  SnapRAID is configured for two data disks plus one parity disk. `Data3` remains commented out until you install another drive.

Keep this list in sync with future removals or re-enables so it serves as a quick reference for which pieces still need secrets or hardware.

- **maya (NixOS desktop)** — removed from this fork; delete directory `modules/machines/nixos/maya` to avoid lint errors.

- **Python Matter Server image** — superseded by the maintained Matter.js Server.
  The `matter-server` service and persistent data path remain; the replacement
  migrates the existing fabric on first start. Retain a backup and never run the
  two controllers simultaneously on the same network.
