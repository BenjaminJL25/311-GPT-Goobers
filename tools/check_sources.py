#!/usr/bin/env python3
"""Offline structural checks (NOT a replacement for compiling HDL)."""
from pathlib import Path
import re, sys
root=Path(__file__).resolve().parent.parent
sources=list((root/'Project.srcs'/'sources_1'/'new').rglob('*.v'))
assert sources
modules={}
for path in sources:
 s=path.read_text()
 # remove comments, Verilog string literals and preserve positions for rough checks
 clean=re.sub(r'//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"', '', s)
 for a,b in [('(',')'),('[',']'),('{','}')]:
  level=0
  for char in clean:
   if char==a:level+=1
   elif char==b:
    level-=1
    if level<0: raise ValueError(f'{path}: unexpected {b}')
  assert level==0, (path,a,b,level)
 tokens=re.findall(r'\b(module|endmodule|begin|end|case|endcase|function|endfunction|task|endtask)\b',clean)
 open_close={'module':'endmodule','begin':'end','case':'endcase','function':'endfunction','task':'endtask'}
 stack=[]
 for tok in tokens:
  if tok in open_close:stack.append(open_close[tok])
  else:
   assert stack and stack.pop()==tok,(path,tok,stack[-3:])
 assert not stack,(path,stack)
 found=re.findall(r'\bmodule\s+([A-Za-z_][A-Za-z_0-9]*)\b',clean)
 for m in found:
  assert m not in modules,(m,path,modules[m][0])
  mpat=re.search(r'\bmodule\s+'+re.escape(m)+r'\s*\((.*?)\)\s*;',clean,re.S)
  assert mpat,(m,path)
  ports=set()
  # Treat groups like `input wire clk,rst,` as a single declaration.
  for seg in re.split(r'\b(?:input|output|inout)\b',mpat.group(1))[1:]:
   seg=re.sub(r'^(?:\s*(?:wire|reg|signed|logic)\b)*\s*','',seg)
   seg=re.sub(r'^\s*\[[^]]+\]\s*','',seg)
   for item in seg.split(','):
    item=item.strip()
    if not item: continue
    item=item.split('=')[0].strip()
    match=re.match(r'[A-Za-z_]\w*',item)
    if match:ports.add(match.group())
  modules[m]=(path,ports)
for path in sources:
 s=re.sub(r'//[^\n]*|/\*[\s\S]*?\*/','',path.read_text())
 for m,(mpath,ports) in modules.items():
  pat=r'\b'+re.escape(m)+r'\s+[A-Za-z_][A-Za-z_0-9]*\s*\((.*?)\)\s*;'
  for match in re.finditer(pat,s,re.S):
   used=set(re.findall(r'\.([a-zA-Z_]\w*)\s*\(',match.group(1)))
   bad=used-ports
   assert not bad,(path,m,bad,sorted(ports))
print(f'PASS structural delimiters, {len(sources)} Verilog modules, named-port connections')
original=(root/'docs/Nexys-4-DDR-Master.xdc').read_text()
constraints=(root/'constraints/nexys4_ddr_arcade.xdc').read_text()
lines=re.findall(r'PACKAGE_PIN\s+(\w+).*?\[get_ports\s*\{\s*([^}]+)\s*\}',constraints)
pins={}
for pin,name in lines:
 name=name.strip();assert pin not in pins,(pin,name,pins.get(pin))
 pins[pin]=name
 assert f'PACKAGE_PIN {pin}' in original,(pin,name)
assert len(pins)>=25,len(pins)
print(f'PASS {len(pins)} unique Nexys 4 DDR pin assignments')
