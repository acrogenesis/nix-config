"""Move Native Trickplay out of Jellyfin's cache before the server starts."""

from pathlib import Path
import shutil
import sys
from tempfile import NamedTemporaryFile, TemporaryDirectory
from xml.dom import minidom


def migrate_previews(destination, current, legacy):
    if destination.exists() and any(destination.iterdir()):
        return

    if current.is_dir() and current.stat().st_dev == destination.parent.stat().st_dev:
        # The persistent cache can be tens of GiB. Rename the whole tree on Duck.
        current.rename(destination)
        return

    source = current if current.is_dir() else legacy
    if source.is_dir():
        # The old /var/cache may be on another filesystem. Never publish a
        # partial copy or delete the original if the migration is interrupted.
        with TemporaryDirectory(dir=destination.parent) as staging:
            copied = Path(staging) / destination.name
            shutil.copytree(source, copied, symlinks=True)
            copied.rename(destination)
    else:
        destination.mkdir(mode=0o700, exist_ok=True)


def migrate(settings, destination, current, legacy):
    if settings.exists():
        document = minidom.parse(str(settings))
    else:
        settings.parent.mkdir(parents=True, exist_ok=True)
        document = minidom.parseString('<PluginConfiguration/>')

    migrate_previews(destination, current, legacy)

    root = document.documentElement
    path = document.createElement('CacheDirectory')
    path.appendChild(document.createTextNode(str(destination)))
    existing = root.getElementsByTagName('CacheDirectory')
    if existing:
        if existing[0].toxml() == path.toxml():
            return
        root.replaceChild(path, existing[0])
    else:
        root.appendChild(path)

    with NamedTemporaryFile(dir=settings.parent, delete=False) as temp:
        temp.write(document.toxml(encoding='utf-8'))
    Path(temp.name).replace(settings)


if __name__ == '__main__':
    migrate(*map(Path, sys.argv[1:]))
