"""Optional PC-side Ollama bridge. Requires pyserial and a local Ollama model.
Usage: python tools/llm_bridge.py COM5 --model YOUR_INSTALLED_MODEL
Linux: python tools/llm_bridge.py /dev/ttyUSB1 --model YOUR_INSTALLED_MODEL
No API keys; requests go to localhost. Only use this with the FPGA in PC mode.
"""
import argparse, json, textwrap, urllib.request
import serial

def screen_text(s):
    s=' '.join(s.encode('ascii','replace').decode().split())
    lines=textwrap.wrap(s, width=40)[:3]
    return ''.join(l.ljust(40) for l in lines).ljust(120).encode('ascii')+b'\n'

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('port'); ap.add_argument('--model', required=True)
    ap.add_argument('--url', default='http://127.0.0.1:11434/api/chat')
    a=ap.parse_args(); history=[{'role':'system','content':'You are a friendly FPGA arcade assistant. Answer in plain ASCII, under 100 characters. Do not use markdown.'}]
    with serial.Serial(a.port,115200,timeout=1) as port:
        port.reset_input_buffer(); print('Waiting for FPGA prompts. Press F1 on FPGA keyboard to switch to PC model.')
        buffer=b''
        while True:
            b=port.read(1)
            if not b: continue
            if b==b'@': buffer=b'@'; continue
            if b!=b'\n':
                if buffer.startswith(b'@') and len(buffer)<80: buffer+=b
                continue
            if not buffer.startswith(b'@'): continue
            prompt=buffer[1:].decode('ascii','replace').strip(); buffer=b''
            if not prompt: continue
            try:
                user={'role':'user','content':prompt}; msgs=history+[user]
                req=urllib.request.Request(a.url,data=json.dumps({'model':a.model,'messages':msgs,'stream':False,'options':{'num_predict':48}}).encode(),headers={'Content-Type':'application/json'})
                with urllib.request.urlopen(req,timeout=45) as response:
                    answer=json.load(response)['message']['content']
                history=[history[0]]+(history[1:]+[user,{'role':'assistant','content':answer}])[-8:]
            except Exception as e:
                print('Model error:',e); answer='Model unavailable. Check Ollama and the model name.'
            print('YOU:',prompt,'\nMODEL:',answer); port.write(screen_text(answer))

if __name__=='__main__': main()
