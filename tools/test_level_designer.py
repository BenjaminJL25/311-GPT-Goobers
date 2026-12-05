import copy
import json
from pathlib import Path
import re
import shutil
import tempfile
import unittest

from level_design import ROOT, GAMES, NAMES, defaults, validate, build_export, load_document, apply_to_project


class LevelTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        shutil.copytree(ROOT / GAMES, self.root / GAMES)

    def tearDown(self):
        self.temp.cleanup()

    def test_current_project_and_export_roundtrip(self):
        for game in NAMES:
            with self.subTest(game=game):
                doc = defaults(game)
                validate(doc)
                output = build_export(doc)
                for name, text in output.items():
                    (self.root / GAMES / name).write_text(text, encoding='utf-8')
                self.assertEqual(defaults(game, self.root), doc)

    def test_json_roundtrip_and_bad_schema(self):
        path = self.root / 'level.json'
        doc = defaults('maze')
        path.write_text(json.dumps(doc), encoding='utf-8')
        self.assertEqual(load_document(path), doc)
        for bad in ({}, {'version': 1, 'game': 'maze'}, {'version': 7, 'game': 'tanks'}):
            with self.assertRaises(ValueError):
                validate(bad)

    def test_maze_rejects_disconnected_and_blocked_objectives(self):
        doc = defaults('maze')
        cell = doc['markers']['Player']
        doc['walls'][cell//32][cell%32] = 1
        with self.assertRaisesRegex(ValueError, 'wall'):
            build_export(doc)
        doc = defaults('maze')
        # Isolate the player from its neighbors while leaving its own tile open.
        for n in (cell-32, cell+32, cell-1, cell+1):
            doc['walls'][n//32][n%32] = 1
        with self.assertRaises(ValueError):
            build_export(doc)

    def test_maze_routes_reach_all_objectives(self):
        doc = defaults('maze')
        rom = build_export(doc)['maze_routes.v']
        row_pattern = r"10'd(\d+):\s*row\s*<=\s*1088'h([0-9a-f]+)"
        rows = {int(t): int(bits, 16) for t, bits in re.findall(row_pattern, rom)}
        checked_in = (self.root / GAMES / 'maze_routes.v').read_text(encoding='utf-8')
        checked_in_rows = {int(t): int(bits, 16) for t, bits in re.findall(row_pattern, checked_in)}
        self.assertEqual(checked_in_rows, rows, 'Checked-in maze ROM must match the current maze')
        for target in doc['markers'].values():
            for start in rows:
                cell = start
                for _ in range(len(rows)):
                    if cell == target:
                        break
                    cell += (-32,32,-1,1)[(rows[target] >> (2*cell)) & 3]
                    self.assertIn(cell, rows)
                self.assertEqual(cell, target)

    def test_tank_edits_apply_with_backup(self):
        doc = defaults('tanks')
        old = (self.root / GAMES / 'game_tanks.v').read_bytes()
        doc['cover'] = [[250, 290, 180, 220]]
        doc['spawns'] = [[50,150], [580,380]]
        backup = apply_to_project(doc, self.root)
        self.assertEqual((backup / 'game_tanks.v').read_bytes(), old)
        self.assertEqual(defaults('tanks', self.root), doc)
        doc['spawns'][0] = [270,200]
        with self.assertRaises(ValueError):
            apply_to_project(doc, self.root)
        self.assertEqual(len(list((self.root / 'level_backups').iterdir())), 1)

    def test_empty_cover_and_dash_settings(self):
        doc = defaults('tanks')
        doc['cover'] = []
        apply_to_project(doc, self.root)
        self.assertEqual(defaults('tanks', self.root), doc)
        doc = defaults('dash')
        doc.update(spikes=[400,700,1000], period=1000, speeds=[3,4,5], finish=25)
        apply_to_project(doc, self.root)
        self.assertEqual(defaults('dash', self.root), doc)
        doc['spikes'][1] = 410
        with self.assertRaisesRegex(ValueError, 'close'):
            validate(doc)

    def test_elemental_export_preserves_gate_logic(self):
        doc = defaults('elements')
        doc['rooms'][0]['tiles'][1][5] = 1
        doc['rooms'][0]['gems'][0] = [200,200]
        before = (self.root / GAMES / 'elemental_rooms.v').read_text()
        apply_to_project(doc, self.root)
        after = (self.root / GAMES / 'elemental_rooms.v').read_text()
        self.assertEqual(defaults('elements', self.root), doc)
        self.assertEqual(re.findall(r'mode_a=.*?;', before), re.findall(r'mode_a=.*?;', after))
        self.assertEqual(re.findall(r'p\dx=.*?;', before), re.findall(r'p\dx=.*?;', after))

    def test_unknown_source_format_refuses_export(self):
        doc = defaults('dash')
        path = self.root / GAMES / 'game_dash.v'
        path.write_text(path.read_text().replace('speed=metric<10', 'speed=metric<11'))
        before = path.read_bytes()
        with self.assertRaises(ValueError):
            apply_to_project(doc, self.root)
        self.assertEqual(path.read_bytes(), before)
        self.assertFalse((self.root / 'level_backups').exists())

    def test_tk_can_draw_and_edit_all_games(self):
        import tkinter as tk
        from level_designer import Designer
        window = tk.Tk()
        window.withdraw()
        try:
            app = Designer(window, self.root)
            for game, name in NAMES.items():
                app.choice.set(name)
                app.switch()
                window.update_idletasks()
                self.assertGreater(len(app.canvas.find_all()), 0)
            app.choice.set(NAMES['tanks'])
            app.switch()
            old = copy.deepcopy(app.doc)
            app.remember()
            app.tool.set('Blue start')
            app.paint(60,30)
            self.assertNotEqual(app.doc, old)
            app.undo()
            self.assertEqual(app.doc, old)
        finally:
            window.destroy()


if __name__ == '__main__':
    unittest.main()
