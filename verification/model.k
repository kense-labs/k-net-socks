import std;
import net_socks from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
import net;
fn main() {
    let hosts = ["127.0.0.1", "::1", "api.test", "bad..key", "256.0.0.1", "-host", "::1::2", ""]; let ports = [0, 1, 6443, 65535, 65536]; var k = 0;
    for a in 8 { for b in 5 { var out = str("!"); let ok = net_socks::request(hosts[a], ports[b], out) == 0;
        let types = [1, 4, 3]; let lens = [11, 23, 16];
        law(k, a < 3 && b > 0 && b < 4, ok, if ok { a < 3 && out.len == lens[a] && out[4] == types[a] && out[out.len - 1] == ports[b] % 256 && out[out.len - 2] == ports[b] / 256 } else { out == "!" }); k += 1;
    } }
    let l = net::listen_tcp("127.0.0.1", 0); assert(l > 0); defer net::close(l);
    for version in 2 { for status in 10 { for reserved in 2 { for addr in 3 {
        let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); assert(fd > 0); defer net::close(fd);
        let peer = net::accept(l, 1000); assert(peer > 0); defer net::close(peer);
        var raw = str("\x05\0"); raw.push((5 - version) as u8); raw.push(status as u8); raw.push(reserved as u8);
        let tails = ["\x01\x7f\0\0\x01\x01\xbb", "\x03\x01a\x01\xbb", "\x02"]; raw.append(tails[addr]); assert(net::write_all(peer, raw) && net::shutdown_write(peer));
        var out = net_socks::Bound { port: 7, .. }; let rc = net_socks::open_tunnel(fd, "api", 443, 1000, out);
        let want = version == 0 && status == 0 && reserved == 0 && addr < 2;
        law(k, want, rc == 0, if want { out.port == 443 && out.kind == (if addr == 0 { 1 } else { 3 }) } else { out.port == 7 && out.addr.len == 0 }); k += 1;
    } } } }
}
