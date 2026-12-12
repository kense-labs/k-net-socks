import std;
import net_socks from "..";
import net;
import os;
fn run(l: i64, mode: i64) {
    let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); assert(fd > 0); defer net::close(fd);
    let peer = net::accept(l, 1000); assert(peer > 0 && net::set_timeout(peer, 1000, 1000)); defer net::close(peer);
    let replies = ["\x05\0\x05\0\0\x01\x7f\0\0\x01\x19\x2bX", "\x05\0\x05\0\0\x04\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\x01\x19\x2bX", "\x05\0\x05\0\0\x03\x03api\x19\x2bX", "\x05\xff", "\x05\0\x05\x05\0\x01", "\x05\0\x05\0\0\x04\x01", "\x05", "\x05\0\x05\0\0\x03\0"];
    let expected = [0, 0, 0, 5, 105, 3, 2, 4];
    for c in replies[mode] { var ch = str(""); ch.push(c); assert(net::write_all(peer, ch)); }
    if mode != 6 { assert(net::shutdown_write(peer)); }
    var out = net_socks::Bound { port: 42, .. }; let before = clock_ns();
    let rc = net_socks::open_tunnel(fd, if mode == 1 { "::1" } else if mode == 0 { "127.0.0.1" } else { "api" }, 6443, if mode == 6 { 25 } else { 1000 }, out);
    assert(rc == expected[mode] && clock_ns() - before < 2000000000);
    if mode < 3 { var tail = str(""); assert(out.port == 6443 && net::read(fd, tail, 1) == 1 && tail == "X" && net::read(fd, tail, 1) == 0); }
    else { assert(out.port == 42 && out.addr.len == 0); }
    assert(net::shutdown_write(fd)); var req = str(""); loop { let n = net::read(peer, req, 1); assert(n >= 0); if n == 0 { break; } }
    assert(starts_with(req, "\x05\x01\0")); if mode == 3 || mode == 6 { assert(req.len == 3); }
    else { assert(ends_with(req, "\x19\x2b")); if mode == 1 { assert(req.len == 25 && req[6] == 4 && req[22] == 1); } if mode == 2 { assert(req[6..11] == "\x03\x03api"); } }
}
fn main() { let l = net::listen_tcp("127.0.0.1", 0); assert(l > 0); defer net::close(l); for i in 8 { run(l, i); } assert(net_socks::socks_diagnostic(2) == "timeout"); print("E2E OK"); }
