from argparse import ArgumentParser
from pathlib import Path
import random,collections
parser = ArgumentParser(description='Generate the legacy 15x9 maze reference.')
parser.add_argument('--output', type=Path, help='Optional path for the legacy Verilog ROM')
args = parser.parse_args()
w,h=15,9; r=random.Random(33)
m=[[1]*w for _ in range(h)]
def carve(x,y):
 m[y][x]=0
 ds=[(2,0),(-2,0),(0,2),(0,-2)];r.shuffle(ds)
 for dx,dy in ds:
  nx,ny=x+dx,y+dy
  if 0<nx<w-1 and 0<ny<h-1 and m[ny][nx]:m[y+dy//2][x+dx//2]=0;carve(nx,ny)
carve(1,1)
for x,y in [(4,1),(8,3),(10,5),(5,4),(11,6),(6,7),(1,4)]:
 if (m[y][x-1]==m[y][x+1]==0) or (m[y-1][x]==m[y+1][x]==0):m[y][x]=0
print('\n'.join(''.join('#' if z else '.' for z in row) for row in m))
# Use 16 stride, 144 cells; table address = target<<8 | source, sparse but fixed; use dense target*144 + source? 16*9, 20736. generate each row as 288-bit packed direction data, ROM registered; 2-bit dirs plus valid at target. compact 144*288.
# map layout indexed [row*16+col]. include 16th wall.
open_cells=[y*16+x for y in range(h) for x in range(w) if m[y][x]==0]
dirs=[-16,16,-1,1]; moves={d:i for i,d in enumerate(dirs)}
rows=[]
for target in range(144):
 route={}; q=collections.deque([target]); seen={target}
 if target in open_cells:
  while q:
   c=q.popleft()
   for d in dirs:
    nb=c+d
    if nb in open_cells and nb not in seen:
     seen.add(nb);q.append(nb);route[nb]=moves[-d]
  assert set(open_cells)==seen
 bits=sum(route.get(c,0)<<(2*c) for c in range(144));rows.append(bits)
# registered full word then indexed; implement lookup with 4-bit col and row address; all routes case statements 144 entries.
s='module maze_routes(input wire clk,input wire [7:0] target,source, output reg [1:0] direction);\n reg [287:0] row; reg [7:0] src;\n always @(posedge clk) begin\n  src<=source;\n  case(target)\n'+''.join(f"   8'd{i}: row<=288'h{v:072x};\n" for i,v in enumerate(rows) if i in open_cells)+"   default: row<=0;\n  endcase\n  direction<=row[src*2+:2];\n end\nendmodule\n"
if args.output is not None:
 args.output.write_text(s, encoding='ascii')
wall=sum((1 if x==15 else m[y][x])<<(y*16+x) for y in range(h) for x in range(16))
# choose coins from open cells near non-start locations. exit 125 (13,7). enemy near bottom opposite
coins=[19,27,83,117,109]
print('coin cells',coins, 'valid', [c in open_cells for c in coins]);print('enemy',125 in open_cells)
coins=[c if c in open_cells else min(open_cells,key=lambda n:abs(n-c)) for c in coins];assert len(set(coins))==5
