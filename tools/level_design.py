"""Level documents, validation and RTL export for the desktop designer."""
from collections import deque
from datetime import datetime
from pathlib import Path
import json
import re

ROOT = Path(__file__).resolve().parents[1]
GAMES = Path('Project.srcs/sources_1/new/games')
NAMES = {'maze': 'Run from Verity', 'tanks': 'Tank Duel', 'dash': 'Pulse Dash', 'elements': 'Elemental Duo'}


def match(pattern, text):
    found = re.search(pattern, text, re.S)
    if not found:
        raise ValueError('The project level format has changed; cannot safely read or export it.')
    return found


def replace(pattern, value, text, count=1):
    result, changed = re.subn(pattern, lambda _: value, text)
    if changed != count:
        raise ValueError(f'Expected {count} matching level fields, found {changed}; no files were applied.')
    return result


def defaults(game, root=ROOT):
    """Read current project geometry instead of maintaining a second set of defaults."""
    d = {'version': 1, 'game': game}
    file = 'elemental_rooms.v' if game == 'elements' else f'game_{game}.v'
    s = (root / GAMES / file).read_text(encoding='utf-8')
    if game == 'maze':
        bits = int(match(r"WALL=544'h([0-9a-f]+)", s)[1], 16)
        d['walls'] = [[(bits >> (y * 32 + x)) & 1 for x in range(31)] for y in range(17)]
        d['markers'] = {key: int(match(rf'{reg}<=(\d+);', s)[1]) for key, reg in [('Player', 'pc'), ('Chaser', 'ec'), ('Patrol', 'fc')]}
        d['markers']['Exit'] = int(match(r'pn==(\d+)\)', s)[1])
        for i in range(5):
            d['markers'][f'Gem {i+1}'] = int(match(rf'{i}:coin_pos=(\d+);', s)[1])
    elif game == 'tanks':
        d['cover'] = [list(map(int, m)) for m in re.findall(r'xx\+r>=(\d+)&&xx-r<=(\d+)&&yy\+r>=(\d+)&&yy-r<=(\d+)', s)]
        d['spawns'] = [[int(match(rf'{axis}\[{i}\]<=(\d+);', s)[1]) for axis in ('px', 'py')] for i in range(2)]
    elif game == 'dash':
        d['spikes'] = [int(match(rf'obstacle\[{i}\]<=(\d+);', s)[1]) for i in range(3)]
        d['period'] = int(match(r'obstacle\[j\]\+(\d+)-speed', s)[1])
        d['speeds'] = list(map(int, match(r'speed=metric<10\?(\d+):metric<20\?(\d+):(\d+);', s).groups()))
        d['finish'] = int(match(r'metric\+earned>=(\d+)', s)[1])
    elif game == 'elements':
        d['rooms'] = []
        for i in range(8):
            block = match(rf"3'd{i}: begin(.*?)\n   end", s.replace('\r', '')).group(1)
            bits = int(match(r"tiles=720'h([0-9a-f]+)", block)[1], 16)
            d['rooms'].append({'tiles': [[(bits >> (4*(y*20+x))) & 15 for x in range(20)] for y in range(9)],
                               'gems': [[int(match(rf'g{g}{axis}=10\x27d(\d+)', block)[1]) for axis in ('x', 'y')] for g in range(3)]})
    else:
        raise ValueError('Unknown game')
    return d


def reachable(walls, start):
    seen = {start}
    queue = deque([start])
    while queue:
        c = queue.popleft()
        for step in (-32, 32, -1, 1):
            n = c + step
            x, y = n % 32, n // 32
            if 0 <= y < 17 and x < 31 and not walls[y][x] and n not in seen:
                seen.add(n)
                queue.append(n)
    return seen


def integer(n, low, high):
    return type(n) is int and low <= n <= high


def grid(value, width, height, maximum):
    return isinstance(value, list) and len(value) == height and all(isinstance(row, list) and len(row) == width and all(integer(n, 0, maximum) for n in row) for row in value)


def validate(d):
    """Reject malformed data and impossible geometry before generating any source."""
    if not isinstance(d, dict) or d.get('version') != 1 or d.get('game') not in NAMES:
        raise ValueError('Not a version 1 arcade level document.')
    try:
        game = d['game']
        if game == 'maze':
            w, m = d['walls'], d['markers']
            if not grid(w, 31, 17, 1):
                raise ValueError('Maze must be a 31 by 17 wall grid.')
            if any(w[y][x] != 1 for y in range(17) for x in range(31) if x in (0, 30) or y in (0, 16)):
                raise ValueError('Keep the outer maze boundary closed.')
            keys = {'Player', 'Chaser', 'Patrol', 'Exit'} | {f'Gem {i}' for i in range(1, 6)}
            if not isinstance(m, dict) or set(m) != keys or not all(integer(c, 0, 543) and c % 32 < 31 for c in m.values()):
                raise ValueError('Place the player, two enemies, exit and five gems.')
            for name, c in m.items():
                if w[c // 32][c % 32]:
                    raise ValueError(f'{name} is inside a wall.')
            if len({m[f'Gem {i}'] for i in range(1, 6)}) != 5:
                raise ValueError('Gems must occupy five different cells.')
            if m['Player'] in (m['Chaser'], m['Patrol']):
                raise ValueError('Enemies cannot start on the player.')
            floors = {y*32+x for y in range(17) for x in range(31) if not w[y][x]}
            if reachable(w, m['Player']) != floors:
                raise ValueError('All maze floor cells must connect to the player; some areas are unreachable.')
        elif game == 'tanks':
            if not isinstance(d['cover'], list) or len(d['cover']) > 24:
                raise ValueError('Use at most 24 cover blocks.')
            for rect in d['cover']:
                if not isinstance(rect, list) or len(rect) != 4 or not all(type(v) is int for v in rect):
                    raise ValueError('Invalid cover rectangle.')
                x0, x1, y0, y1 = rect
                if not (16 <= x0 < x1 <= 623 and 128 <= y0 < y1 <= 419):
                    raise ValueError('Cover must stay within the arena.')
            if not isinstance(d['spawns'], list) or len(d['spawns']) != 2:
                raise ValueError('Two tank starts are required.')
            for spawn in d['spawns']:
                if not isinstance(spawn, list) or len(spawn) != 2 or not integer(spawn[0], 28, 611) or not integer(spawn[1], 140, 407):
                    raise ValueError('Tank starts need 12 pixels of clearance from the border.')
                x, y = spawn
                if any(x+12 >= a and x-12 <= b and y+12 >= c and y-12 <= e for a,b,c,e in d['cover']):
                    raise ValueError('A tank start overlaps cover.')
            a, b = d['spawns']
            if abs(a[0]-b[0]) < 26 and abs(a[1]-b[1]) < 26:
                raise ValueError('Tank starts overlap.')
        elif game == 'dash':
            if not isinstance(d['spikes'], list) or len(d['spikes']) != 3 or not all(integer(v, 250, 4000) for v in d['spikes']):
                raise ValueError('Place exactly three spikes, between 250 and 4000 pixels.')
            if not integer(d['period'], 450, 4000) or not isinstance(d['speeds'], list) or len(d['speeds']) != 3 or not all(integer(v, 2, 8) for v in d['speeds']) or not integer(d['finish'], 1, 100):
                raise ValueError('Period: 450–4000; speeds: 2–8; finish: 1–100 spikes.')
            ordered = sorted(d['spikes'])
            gaps = [ordered[1]-ordered[0], ordered[2]-ordered[1], d['period']-ordered[2]+ordered[0]]
            if min(gaps) < max(d['speeds'])*34:
                raise ValueError('Spikes are too close for a full jump at the fastest speed (including the repeat seam).')
        else:
            if not isinstance(d['rooms'], list) or len(d['rooms']) != 8:
                raise ValueError('Elemental Duo needs eight rooms.')
            for room in d['rooms']:
                if not grid(room['tiles'], 20, 9, 8) or len(room['gems']) != 3:
                    raise ValueError('Each room needs a 20 by 9 tile map and three gems.')
                if any(t != 1 for t in room['tiles'][8]):
                    raise ValueError('Keep the bottom floor solid in every room.')
                for x in (1, 2, 18, 19):
                    if room['tiles'][7][x] != 0:
                        raise ValueError('Leave the fixed player starts and exit cells clear.')
                for gem in room['gems']:
                    if not isinstance(gem, list) or len(gem) != 2 or not integer(gem[0], 0, 639) or not integer(gem[1], 144, 399):
                        raise ValueError('Gems must be inside the playable room.')
                    if room['tiles'][(gem[1]-144)//32][gem[0]//32] in (1, 5, 6, 7, 8):
                        raise ValueError('A gem is inside a solid tile.')
    except (KeyError, TypeError, IndexError) as error:
        raise ValueError('Missing or malformed level data.') from error


def load_document(path):
    document = json.loads(Path(path).read_text(encoding='utf-8'))
    validate(document)
    return document


def maze_rom(walls):
    cells = {y*32+x for y in range(17) for x in range(31) if not walls[y][x]}
    lines = ['// Generated by the Python level designer.',
             'module maze_routes(input wire clk,input wire [9:0] target,source,output reg [1:0] direction);',
             ' reg [1087:0] row;reg [9:0] src;', ' always @(posedge clk) begin', ' src<=source;', ' case(target)']
    for target in sorted(cells):
        queue, seen, bits = deque([target]), {target}, 0
        while queue:
            cell = queue.popleft()
            for direction, step in enumerate((-32, 32, -1, 1)):
                n = cell+step
                if n in cells and n not in seen:
                    seen.add(n)
                    queue.append(n)
                    bits |= (direction ^ 1) << (n*2)
        lines.append(f" 10'd{target}: row<=1088'h{bits:0272x};")
    return '\n'.join(lines + [' default:row<=0;', ' endcase', ' direction<=row[src*2+:2];', ' end', 'endmodule', ''])


def build_export(d, root=ROOT):
    validate(d)
    game = d['game']
    filename = 'elemental_rooms.v' if game == 'elements' else f'game_{game}.v'
    s = (root / GAMES / filename).read_text(encoding='utf-8')
    out = {}
    if game == 'maze':
        bits = sum((1 if x == 31 else d['walls'][y][x]) << (y*32+x) for y in range(17) for x in range(32))
        s = replace(r"WALL=544'h[0-9a-f]+", f"WALL=544'h{bits:0136x}", s)
        for key, regs in [('Player', ('pc', 'oldp')), ('Chaser', ('ec', 'olde')), ('Patrol', ('fc', 'oldf'))]:
            for reg in regs:
                s = replace(rf'\b{reg}<=\d+;', f'{reg}<={d["markers"][key]};', s, 3)
        for i in range(5):
            s = replace(rf'{i}:coin_pos=\d+;', f'{i}:coin_pos={d["markers"][f"Gem {i+1}"]};', s)
        for field in ('pn', 'tile'):
            s = replace(rf'{field}==\d+(?=\))', f'{field}=={d["markers"]["Exit"]}', s)
        out['maze_routes.v'] = maze_rom(d['walls'])
    elif game == 'tanks':
        geometry = 'blocked=xx-r<16||xx+r>623||yy-r<128||yy+r>419'
        for a,b,c,e in d['cover']:
            geometry += f'||\n   (xx+r>={a}&&xx-r<={b}&&yy+r>={c}&&yy-r<={e})'
        s = replace(r'blocked=xx-r<16[\s\S]*?;', geometry+';', s)
        for i, (x,y) in enumerate(d['spawns']):
            for axis, value in [('px', x), ('py', y)]:
                s = replace(rf'{axis}\[{i}\]<=\d+;', f'{axis}[{i}]<={value};', s)
    elif game == 'dash':
        for i, value in enumerate(d['spikes']):
            s = replace(rf'obstacle\[{i}\]<=\d+;', f'obstacle[{i}]<={value};', s)
        s = replace(r'obstacle\[j\]\+\d+-speed', f'obstacle[j]+{d["period"]}-speed', s)
        a,b,c = d['speeds']
        s = replace(r'speed=metric<10\?\d+:metric<20\?\d+:\d+;', f'speed=metric<10?{a}:metric<20?{b}:{c};', s)
        s = replace(r'metric\+earned>=\d+', f'metric+earned>={d["finish"]}', s)
    else:
        for i, room in enumerate(d['rooms']):
            pattern = rf"3'd{i}: begin[\s\S]*?\n   end"
            block = match(pattern, s)[0]
            bits = sum(tile << (4*(y*20+x)) for y,row in enumerate(room['tiles']) for x,tile in enumerate(row))
            block = replace(r"tiles=720'h[0-9a-f]+", f"tiles=720'h{bits:0180x}", block)
            for g, (x,y) in enumerate(room['gems']):
                for axis, value in [('x', x), ('y', y)]:
                    block = replace(rf'g{g}{axis}=10\x27d\d+', f"g{g}{axis}=10'd{value}", block)
            s = replace(pattern, block, s)
    out[filename] = s
    return out


def apply_to_project(d, root=ROOT):
    """Validate/render first, back up all affected sources, then replace with rollback."""
    out = build_export(d, root)
    originals = {name: (root / GAMES / name).read_bytes() for name in out}
    backup = root / 'level_backups' / datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup.mkdir(parents=True)
    for name, data in originals.items():
        (backup / name).write_bytes(data)
    (backup / 'level.json').write_text(json.dumps(d, indent=2), encoding='utf-8')
    try:
        for name, text in out.items():
            (root / GAMES / name).write_text(text, encoding='utf-8')
    except OSError:
        for name, data in originals.items():
            (root / GAMES / name).write_bytes(data)
        raise
    return backup
