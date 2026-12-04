"""Run with Python to open the arcade's Tkinter level designer."""
import copy
import json
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
from pathlib import Path

from level_design import NAMES, ROOT, GAMES, defaults, validate, load_document, build_export, apply_to_project

COLORS = ['#152436', '#677b91', '#269fe0', '#ef803d', '#a34cbe', '#d3b847', '#c67fd6', '#63ccf6', '#f4a777']
TILES = ['Air', 'Stone', 'Water', 'Lava', 'Toxic', 'Gate A', 'Gate B', 'Blue only', 'Orange only']


class Designer:
    def __init__(self, window, root=ROOT):
        self.window, self.root = window, root
        self.docs = {game: defaults(game, root) for game in NAMES}
        self.history = {game: [] for game in NAMES}
        self.dirty = set()
        self.game = 'maze'
        self.room = tk.IntVar(value=1)
        self.tool = tk.StringVar(value='Wall')
        self.choice = tk.StringVar(value=NAMES[self.game])
        self.status = tk.StringVar(value='Open a saved JSON level or paint a layout, then click Write to Verilog to install it.')
        self.drag = None
        self.fields = {}
        window.title('Pixel Arcade • Level Designer')
        window.geometry('1080x760')
        window.minsize(850, 650)
        bar = ttk.Frame(window, padding=10)
        bar.pack(fill='x')
        box = ttk.Combobox(bar, textvariable=self.choice, values=list(NAMES.values()), state='readonly', width=24)
        box.pack(side='left', padx=4)
        box.bind('<<ComboboxSelected>>', self.switch)
        for title, action in [('Reload project', self.reload), ('Open JSON', self.open), ('Save JSON', self.save), ('Undo', self.undo), ('Validate', self.check)]:
            ttk.Button(bar, text=title, command=action).pack(side='left', padx=2)
        output = ttk.Frame(window, padding=(14, 0, 14, 5))
        output.pack(fill='x')
        ttk.Button(output, text='Write to Verilog', command=self.apply).pack(side='left')
        ttk.Button(output, text='Export RTL copy', command=self.export).pack(side='left', padx=6)
        self.destination = ttk.Label(output, wraplength=570)
        self.destination.pack(side='left', padx=6)
        self.controls = ttk.Frame(window, padding=(14, 5))
        self.controls.pack(fill='x')
        self.help = ttk.Label(window, padding=10, wraplength=1000)
        self.help.pack(fill='x')
        frame = ttk.Frame(window, padding=10)
        frame.pack(fill='both', expand=True)
        self.canvas = tk.Canvas(frame, background='#101a27', highlightthickness=0)
        hscroll = ttk.Scrollbar(frame, orient='horizontal', command=self.canvas.xview)
        vscroll = ttk.Scrollbar(frame, orient='vertical', command=self.canvas.yview)
        self.canvas.configure(xscrollcommand=hscroll.set, yscrollcommand=vscroll.set)
        self.canvas.grid(row=0, column=0, sticky='nsew')
        hscroll.grid(row=1, column=0, sticky='ew')
        vscroll.grid(row=0, column=1, sticky='ns')
        frame.rowconfigure(0, weight=1)
        frame.columnconfigure(0, weight=1)
        self.canvas.bind('<Button-1>', self.begin)
        self.canvas.bind('<B1-Motion>', self.motion)
        self.canvas.bind('<ButtonRelease-1>', self.end)
        self.canvas.bind('<Button-3>', self.erase)
        ttk.Label(window, textvariable=self.status, padding=12, wraplength=1030).pack(fill='x')
        ttk.Label(window, text='Write to Verilog updates the project directly and creates backups. Rebuild and program the bitstream in Vivado afterward.', padding=(12, 0, 12, 12), wraplength=1000).pack(fill='x')
        window.protocol('WM_DELETE_WINDOW', self.close)
        window.bind('<Control-s>', lambda _: self.save())
        window.bind('<Control-z>', lambda _: self.undo())
        self.setup()

    @property
    def doc(self):
        return self.docs[self.game]

    def remember(self):
        self.history[self.game].append(copy.deepcopy(self.doc))
        self.history[self.game] = self.history[self.game][-100:]
        self.dirty.add(self.game)

    def switch(self, _=None):
        self.game = next(g for g, title in NAMES.items() if title == self.choice.get())
        self.drag = None
        self.setup()

    def setup(self):
        targets = {'maze': 'game_maze.v + maze_routes.v', 'elements': 'elemental_rooms.v',
                   'tanks': 'game_tanks.v', 'dash': 'game_dash.v'}
        self.destination.configure(text='Updates: ' + targets[self.game])
        for child in self.controls.winfo_children():
            child.destroy()
        self.fields = {}
        if self.game == 'maze':
            choices = ['Wall', 'Floor'] + list(self.doc['markers'])
            help_text = 'Paint walls/floors or place the player, enemies, exit and gems. All floor cells must connect. Outer walls stay closed.'
        elif self.game == 'tanks':
            choices = ['Cover', 'Blue start', 'Orange start']
            help_text = 'Drag to draw cover. Click to place a tank start. Right-click removes a block. Starts need clearance; validation does not prove combat balance.'
        elif self.game == 'dash':
            choices = ['Spike 1', 'Spike 2', 'Spike 3']
            help_text = 'Click to move each spike along the timeline. The three-spike pattern repeats. Update settings to change spacing, speed and the finish target.'
        else:
            choices = TILES + ['Blue gem', 'Orange gem', 'Gold gem']
            help_text = 'Paint tiles in any of the eight rooms. Starts/exits and plate/gate behavior stay as defined in the project. Check puzzle solvability in simulation after editing.'
        self.tool.set(choices[0])
        ttk.Label(self.controls, text='Tool:').pack(side='left')
        ttk.Combobox(self.controls, textvariable=self.tool, values=choices, width=18, state='readonly').pack(side='left', padx=6)
        if self.game == 'elements':
            ttk.Label(self.controls, text='Room:').pack(side='left')
            room_box = ttk.Combobox(self.controls, textvariable=self.room, values=list(range(1, 9)), width=4, state='readonly')
            room_box.pack(side='left')
            room_box.bind('<<ComboboxSelected>>', lambda _: self.draw())
        if self.game == 'dash':
            values = [('Period', self.doc['period']), ('Speed 1', self.doc['speeds'][0]), ('Speed 2', self.doc['speeds'][1]), ('Speed 3', self.doc['speeds'][2]), ('Finish', self.doc['finish'])]
            for title, value in values:
                ttk.Label(self.controls, text=title).pack(side='left', padx=3)
                var = tk.StringVar(value=str(value))
                self.fields[title] = var
                ttk.Entry(self.controls, textvariable=var, width=5).pack(side='left')
            ttk.Button(self.controls, text='Update settings', command=self.settings).pack(side='left', padx=6)
        self.help.configure(text=help_text)
        self.canvas.xview_moveto(0)
        self.canvas.yview_moveto(0)
        self.draw()

    def settings(self):
        try:
            values = {key: int(var.get()) for key, var in self.fields.items()}
            new = copy.deepcopy(self.doc)
            new.update(period=values['Period'], speeds=[values[f'Speed {i}'] for i in (1,2,3)], finish=values['Finish'])
            validate(new)
            self.remember()
            self.docs[self.game] = new
            self.draw()
        except ValueError as error:
            messagebox.showerror('Settings', str(error))

    def point(self, event):
        return self.canvas.canvasx(event.x), self.canvas.canvasy(event.y)

    def begin(self, event):
        self.remember()
        self.drag = self.point(event)
        if self.game != 'tanks' or self.tool.get() != 'Cover':
            self.paint(*self.drag)

    def motion(self, event):
        if self.drag is None:
            return
        x, y = self.point(event)
        if self.game == 'tanks' and self.tool.get() == 'Cover':
            self.draw()
            self.canvas.create_rectangle(*self.drag, x, y, outline='#ffffff', dash=(4, 3))
        elif self.tool.get() in ('Wall', 'Floor') or self.tool.get() in TILES or self.game == 'dash':
            self.paint(x, y)

    def end(self, event):
        if self.drag and self.game == 'tanks' and self.tool.get() == 'Cover':
            x, y = self.point(event)
            a, b = self.drag
            x0, x1 = sorted((round(a/1.2/8)*8, round(x/1.2/8)*8))
            y0, y1 = sorted((128+round(b/1.2/8)*8, 128+round(y/1.2/8)*8))
            x0, x1, y0, y1 = max(16,x0), min(623,x1), max(128,y0), min(419,y1)
            if x1-x0 >= 8 and y1-y0 >= 8:
                self.doc['cover'].append([x0,x1,y0,y1])
            self.draw()
        self.drag = None

    def paint(self, x, y):
        tool = self.tool.get()
        if self.game == 'maze':
            col, row = int(x//24), int(y//24)
            if not (0 < col < 30 and 0 < row < 16):
                return
            self.doc['walls'][row][col] = int(tool == 'Wall')
            if tool not in ('Wall', 'Floor'):
                self.doc['markers'][tool] = row*32+col
        elif self.game == 'tanks':
            if tool != 'Cover':
                self.doc['spawns'][0 if tool == 'Blue start' else 1] = [max(28,min(611,round(x/1.2))), max(140,min(407,round(y/1.2)+128))]
        elif self.game == 'dash':
            self.doc['spikes'][int(tool[-1])-1] = max(250,min(4000,round(x/.3/10)*10))
        else:
            col, row = int(x//32), int(y//32)
            if not (0 <= col < 20 and 0 <= row < 9):
                return
            room = self.doc['rooms'][self.room.get()-1]
            if tool in TILES:
                room['tiles'][row][col] = TILES.index(tool)
            else:
                room['gems'][['Blue gem', 'Orange gem', 'Gold gem'].index(tool)] = [col*32+16, row*32+160]
        self.draw()

    def erase(self, event):
        self.remember()
        x,y = self.point(event)
        if self.game == 'tanks':
            x,y = x/1.2, y/1.2+128
            for i in range(len(self.doc['cover'])-1, -1, -1):
                a,b,c,d = self.doc['cover'][i]
                if a <= x <= b and c <= y <= d:
                    del self.doc['cover'][i]
                    break
        elif self.game in ('maze', 'elements'):
            old = self.tool.get()
            self.tool.set('Floor' if self.game == 'maze' else 'Air')
            self.paint(x,y)
            self.tool.set(old)
        self.draw()

    def label(self, x, y, text, color='#ffffff'):
        self.canvas.create_text(x,y,text=text,fill=color,font=('Segoe UI',10,'bold'))

    def draw(self):
        c = self.canvas
        c.delete('all')
        if self.game == 'maze':
            c.configure(scrollregion=(0,0,744,408))
            for y,row in enumerate(self.doc['walls']):
                for x,v in enumerate(row):
                    c.create_rectangle(x*24,y*24,x*24+24,y*24+24,fill=COLORS[v],outline='#26394c')
            for name,cell in self.doc['markers'].items():
                x,y = cell%32*24+12, cell//32*24+12
                color = '#ffda71' if name.startswith('Gem') else '#65e0ee' if name=='Player' else '#71e59d' if name=='Exit' else '#ff8095'
                c.create_oval(x-9,y-9,x+9,y+9,fill=color,outline='')
                self.label(x,y,name[-1] if name.startswith('Gem') else name[0], '#16212e')
        elif self.game == 'tanks':
            c.configure(scrollregion=(0,0,768,351))
            c.create_rectangle(16*1.2,0,623*1.2,291*1.2,fill='#233c38',outline='#8dc9b6')
            for a,b,y,z in self.doc['cover']:
                c.create_rectangle(a*1.2,(y-128)*1.2,b*1.2,(z-128)*1.2,fill='#6d8193',outline='#becbd5')
            for i,(x,y) in enumerate(self.doc['spawns']):
                c.create_rectangle((x-12)*1.2,(y-140)*1.2,(x+12)*1.2,(y-116)*1.2,fill='#46d7f2' if i==0 else '#ff9b54')
                self.label(x*1.2,(y-128)*1.2,str(i+1),'#102032')
        elif self.game == 'dash':
            width = max(1000,(max(self.doc['spikes'])+self.doc['period'])*.3)
            c.configure(scrollregion=(0,0,width,300))
            c.create_line(0,220,width,220,fill='#64e5f5',width=3)
            for x in range(0,int(width/.3),100):
                c.create_line(x*.3,225,x*.3,235,fill='#75879a')
                self.label(x*.3+12,250,str(x))
            for i,x in enumerate(self.doc['spikes']):
                for pos,color in [(x,'#ff6689'),(x+self.doc['period'],'#68445b')]:
                    c.create_polygon(pos*.3,220,pos*.3+8,188,pos*.3+16,220,fill=color)
                self.label(x*.3+8,170,f'{i+1}: {x}')
            self.label(180,50,'Bright: first pattern • Dim: next repeat')
        else:
            c.configure(scrollregion=(0,0,640,288))
            room = self.doc['rooms'][self.room.get()-1]
            for y,row in enumerate(room['tiles']):
                for x,tile in enumerate(row):
                    c.create_rectangle(x*32,y*32,x*32+32,y*32+32,fill=COLORS[tile],outline='#26394c')
                    if tile >= 5:
                        self.label(x*32+16,y*32+16,['A','B','B','O'][tile-5])
            for i,(x,y) in enumerate(room['gems']):
                c.create_polygon(x,y-154,x+9,y-144,x,y-134,x-9,y-144,fill=['#58d8ff','#ff9c58','#ffe580'][i])
            for x,text in [(48,'P1'),(80,'P2'),(592,'E1'),(624,'E2')]:
                self.label(x,244,text)
        self.status.set(f'{NAMES[self.game]} — {"unsaved changes" if self.game in self.dirty else "loaded"}. Right-click erases; Ctrl+Z undoes.')

    def undo(self):
        if self.history[self.game]:
            self.docs[self.game] = self.history[self.game].pop()
            self.dirty.add(self.game)
            self.setup()

    def run_action(self, action):
        try:
            action()
        except (ValueError, OSError, json.JSONDecodeError) as error:
            messagebox.showerror('Level designer', str(error))

    def reload(self):
        if self.game in self.dirty and not messagebox.askyesno('Reload', 'Discard this game’s unsaved edits and reload its project layout?'):
            return
        def action():
            self.docs[self.game] = defaults(self.game,self.root)
            self.history[self.game].clear()
            self.dirty.discard(self.game)
            self.setup()
        self.run_action(action)

    def open(self):
        path = filedialog.askopenfilename(filetypes=[('Arcade level','*.json')])
        if not path:
            return
        def action():
            doc = load_document(path)
            game = doc['game']
            if game in self.dirty and not messagebox.askyesno('Open level', 'Replace unsaved edits for this game?'):
                return
            self.docs[game] = doc
            self.history[game].clear()
            self.dirty.discard(game)
            self.choice.set(NAMES[game])
            self.switch()
        self.run_action(action)

    def save(self):
        def action():
            validate(self.doc)
            path = filedialog.asksaveasfilename(defaultextension='.json', initialfile=self.game+'.json', filetypes=[('Arcade level','*.json')])
            if path:
                Path(path).write_text(json.dumps(self.doc,indent=2),encoding='utf-8')
                self.dirty.discard(self.game)
                self.draw()
        self.run_action(action)

    def check(self):
        def action():
            build_export(self.doc,self.root)
            messagebox.showinfo('Validation', 'Layout and export format are valid.\nMaze connectivity is checked. Puzzle solvability, combat balance and FPGA timing still require testing.')
        self.run_action(action)

    def export(self):
        def action():
            files = build_export(self.doc,self.root)
            folder = filedialog.askdirectory(title='Choose an RTL export folder')
            if folder:
                if Path(folder).resolve() == (self.root / GAMES).resolve():
                    raise ValueError('Use Write to Verilog to update project sources with backups; choose another folder for Export RTL copy.')
                targets = [Path(folder)/name for name in files]
                if any(p.exists() for p in targets) and not messagebox.askyesno('Replace exported files', 'Some export files already exist. Replace them?'):
                    return
                for name,text in files.items():
                    (Path(folder)/name).write_text(text,encoding='utf-8')
                self.status.set('Exported: '+', '.join(files))
        self.run_action(action)

    def apply(self):
        def action():
            files = build_export(self.doc,self.root)
            targets = '\n'.join(str(self.root / GAMES / name) for name in files)
            if messagebox.askyesno('Write level to Verilog', 'Update these project sources and create backups?\n\n'+targets):
                backup = apply_to_project(self.doc,self.root)
                self.status.set(f'Updated {", ".join(files)}. Backups: {backup}. Rebuild and program in Vivado.')
        self.run_action(action)

    def close(self):
        if not self.dirty or messagebox.askyesno('Unsaved edits', 'Close and discard unsaved edits?'):
            self.window.destroy()


def main():
    window = tk.Tk()
    try:
        Designer(window)
    except (OSError, ValueError) as error:
        messagebox.showerror('Cannot load project', str(error))
        window.destroy()
        return
    window.mainloop()


if __name__ == '__main__':
    main()
