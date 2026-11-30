# upstream bffd168c3fc5 "tcp: clear tp->packets_out when purging write queue" (reproduces ROM -dirty delta)
python3 - <<'PY'
p='include/net/tcp.h'; s=open(p).read()
i=s.find('static inline void tcp_write_queue_purge(struct sock *sk)'); j=s.find('\n}\n',i)
body=s[i:j]
if 'packets_out = 0' not in body:
    s=s[:j]+'\n\ttcp_sk(sk)->packets_out = 0;'+s[j:]; open(p,'w').write(s); print('tcp patch applied')
print(s[i:s.find('\n}\n',i)+3])
PY
python3 - <<'PY'
p='net/ipv4/tcp.c'; s=open(p).read(); i=s.find('int tcp_disconnect(struct sock *sk, int flags)'); j=s.find('\n}\n',i)
b=s[i:j]; n=b.replace('\ttp->packets_out = 0;\n','',1)
if n!=b: s=s[:i]+n+s[j:]; open(p,'w').write(s); print('tcp_disconnect redundant clear removed')
PY
