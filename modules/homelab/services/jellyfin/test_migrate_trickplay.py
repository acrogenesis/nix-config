from pathlib import Path
import tempfile
import unittest
from xml.etree import ElementTree

from migrate_trickplay import migrate


class TrickplayMigrationTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        data = Path(tmp.name) / 'Jellyfin data'
        self.settings = data / 'plugins/configurations/Jellyfin.Plugin.NativeTrickplay.xml'
        self.destination = data / 'native-trickplay'
        self.current = data / 'cache/native-trickplay'
        self.legacy = Path(tmp.name) / 'var/cache/jellyfin/native-trickplay'

    def run_migration(self):
        migrate(self.settings, self.destination, self.current, self.legacy)
        config = ElementTree.parse(self.settings)
        self.assertEqual(config.findtext('CacheDirectory'), str(self.destination))
        return config

    def test_moves_persistent_previews_once_and_preserves_plugin_settings(self):
        self.settings.parent.mkdir(parents=True)
        self.settings.write_text(
            '<PluginConfiguration><CacheDirectory /><MaxAgeDays>90</MaxAgeDays>'
            '<UseHardwareDecoding>true</UseHardwareDecoding></PluginConfiguration>'
        )
        stamp = Path('episode/.source-mtime')
        (self.current / stamp.parent).mkdir(parents=True)
        (self.current / stamp).write_text('original')
        inode = self.current.stat().st_ino
        self.legacy.mkdir(parents=True)
        (self.legacy / 'obsolete').touch()

        config = self.run_migration()
        self.assertEqual(config.findtext('MaxAgeDays'), '90')
        self.assertEqual(config.findtext('UseHardwareDecoding'), 'true')
        self.assertFalse(self.current.exists())
        self.assertEqual(self.destination.stat().st_ino, inode)
        settings_inode = self.settings.stat().st_ino
        self.run_migration()
        self.assertEqual(self.settings.stat().st_ino, settings_inode)
        self.assertEqual((self.destination / stamp).read_text(), 'original')
        self.assertFalse((self.destination / 'obsolete').exists())

    def test_legacy_root_is_copied_without_removing_the_original(self):
        self.legacy.mkdir(parents=True)
        (self.legacy / 'iframe.m4s').write_bytes(b'video')
        self.run_migration()
        for directory in (self.legacy, self.destination):
            self.assertEqual((directory / 'iframe.m4s').read_bytes(), b'video')

    def test_existing_previews_win_if_the_settings_need_repair(self):
        self.destination.mkdir(parents=True)
        (self.destination / 'iframe.m4s').write_bytes(b'new')
        self.current.mkdir(parents=True)
        (self.current / 'iframe.m4s').write_bytes(b'old')
        self.run_migration()
        self.assertEqual((self.destination / 'iframe.m4s').read_bytes(), b'new')
        self.assertEqual((self.current / 'iframe.m4s').read_bytes(), b'old')

    def test_fresh_install_has_a_separate_writable_cache(self):
        self.run_migration()
        (self.destination / 'iframe.m4s').touch()
        self.assertFalse(self.current.exists())


if __name__ == '__main__':
    unittest.main()
