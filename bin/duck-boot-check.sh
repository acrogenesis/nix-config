# shellcheck shell=bash
# Exit 1 for a staged generation that needs a reboot, or 2 if it cannot be checked.
if [[ $# != 2 ]]; then
  printf 'Usage: duck-boot-check BOOTED-SYSTEM CANDIDATE-SYSTEM\n' >&2
  exit 2
fi

for artifact in kernel kernel-modules initrd; do
  if ! booted=$(readlink -e -- "$1/$artifact") || ! candidate=$(readlink -e -- "$2/$artifact"); then
    printf 'Could not resolve %s in both Duck generations.\n' "$artifact" >&2
    exit 2
  fi
  if [[ "$booted" != "$candidate" ]]; then
    printf 'Duck needs to reboot to activate the new %s.\n' "$artifact" >&2
    exit 1
  fi
done
