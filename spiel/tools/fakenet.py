# Nachbau von ntfy (HTTP) und STUN (UDP) nur für Tests
import http.server,json,socket,struct,threading,time
T={};n=[0]
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a):pass
    def out(s,b):s.send_response(200);s.send_header('Content-Length',str(len(b)));s.end_headers();s.wfile.write(b)
    def do_POST(s):
        t=s.path[1:];b=s.rfile.read(int(s.headers['Content-Length'])).decode();n[0]+=1;T.setdefault(t,[]).append({"id":"m%d"%n[0],"event":"message","message":b});s.out(b'{"id":"x"}')
    def do_GET(s):
        t,q=s.path[1:].split('/json?');since=q.split('since=')[1];L=T.get(t,[]);ids=[m['id'] for m in L]
        if since in ids:L=L[ids.index(since)+1:]
        s.out(('\n'.join(json.dumps(m) for m in L)+'\n').encode() if L else b'\n')
def stun():
    u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);u.bind(('127.0.0.1',3478))
    while 1:
        d,a=u.recvfrom(2048)
        if len(d)<20 or d[:2]!=b'\0\1':continue
        ip=bytes(x^y for x,y in zip(socket.inet_aton(a[0]),b'\x21\x12\xa4\x42'));at=struct.pack('>HHBBH',0x20,8,0,1,a[1]^0x2112)+ip
        u.sendto(struct.pack('>HH',0x101,len(at))+d[4:20]+at,a)
threading.Thread(target=stun,daemon=True).start()
http.server.ThreadingHTTPServer(('127.0.0.1',8098),H).serve_forever()
