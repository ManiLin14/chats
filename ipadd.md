ip tunnel add gre1 mode gre local 77.110.104.144 remote 5.230.205.35 ttl 255
ip addr add 172.30.13.222/30 dev gre1
ip link set gre1 up
ip addr add 5.230.228.160/32 dev gre1
ip rule add from 5.230.228.160 table 20 prio 1
ip route add default via 172.30.13.221 dev gre1 table 20