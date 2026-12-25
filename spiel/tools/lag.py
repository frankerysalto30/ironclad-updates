import socket,select,time,random,heapq
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.bind(('127.0.0.1',25000));up={};q=[];n=0
while 1:
    t=time.time()
    while q and q[0][0]<=t:
        _,_,k,d,a=heapq.heappop(q);k.sendto(d,a)
    r,_,_=select.select([s]+list(up.values()),[],[],0.003)
    for k in r:
        d,a=k.recvfrom(4096)
        if random.random()<.02:continue
        n+=1;dl=t+random.uniform(.05,.08)
        if k is s:
            if a not in up:up[a]=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
            heapq.heappush(q,(dl,n,up[a],d,('127.0.0.1',24680)))
        else:heapq.heappush(q,(dl,n,s,d,[c for c,v in up.items() if v is k][0]))
