import sys,struct,hashlib
PEB=131072
def parse(d):
    out={}
    for o in range(0,len(d)-PEB+1,PEB):
        b=d[o:o+PEB]
        if b[:4]!=b'UBI#': continue
        vo,do=struct.unpack('>II',b[16:24]); v=b[vo:vo+64]
        if v[:4]!=b'UBI!': continue
        vid,ln=struct.unpack('>II',v[8:16]); ds,=struct.unpack('>I',v[20:24]); sq,=struct.unpack('>Q',v[40:48])
        c=out.setdefault(vid,{})
        if ln not in c or c[ln][0]<sq: c[ln]=(sq,b[do:do+ds] if v[5]==2 else b[do:PEB])
    return out
def volumes(d):
    out=parse(d); lay=out.get(0x7fffefff); res={}
    for i in range(128 if lay else 0):
        r=lay[0][1][i*172:i*172+172]
        if len(r)==172 and int.from_bytes(r[:4],'big'):
            c=out.get(i,{}); res[r[16:16+int.from_bytes(r[14:16],'big')].decode()]=b''.join(c[k][1] for k in sorted(c))
    return res
def vols(p):
    out=parse(open(p,'rb').read())
    lay=out.get(0x7fffefff)
    if lay:
        t=lay[0][1]
        for i in range(128):
            r=t[i*172:i*172+172]
            if len(r)<172: break
            rp,al,dp,ty,up,nl=struct.unpack('>IIIBBH',r[:16])
            if rp:
                c=out.get(i,{}); blob=b''.join(c[k][1] for k in sorted(c))
                print(p.split('/')[-1],i,r[16:16+nl].decode(),'type',{1:'dyn',2:'static'}[ty],'flags',r[144],'reserved',rp,'mapped',len(c),'bytes',len(blob),hashlib.md5(blob).hexdigest(),'head',blob[:4].hex())
if __name__=='__main__':
    for p in sys.argv[1:]: vols(p)
