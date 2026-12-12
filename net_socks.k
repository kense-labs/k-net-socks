namespace net_socks;
import std;
import net;
import os;
import .internal.socks_ip;
struct Bound { kind: i64 = 0, addr: u8[..255] = "", port: i64 = 0, }
fn socks_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "invalid endpoint or deadline"; } if rc == 2 { return "timeout"; } if rc == 3 { return "transport closed"; } if rc == 4 { return "invalid SOCKS reply"; } if rc == 5 { return "authentication method unavailable"; } return "proxy refused CONNECT";
}
fn dns(s: const u8[:]) -> bool {
    if s.len < 1 || s.len > 253 || ends_with(s, ".") { return false; }
    var alpha = false;
    for label in split(s, 46) {
        if label.len < 1 || label.len > 63 || label[0] == 45 || label[label.len - 1] == 45 { return false; }
        for c in label { if ascii::is_alpha(c) { alpha = true; } else if !(c >= 48 && c <= 57) && c != 45 { return false; } }
    }
    return alpha;
}
fn request(host: const u8[:], port: i64, out: u8[>..]&) -> i64 {
    if host.len == 0 || host.len > 253 || port < 1 || port > 65535 { return 1; }
    var raw: u8[16] = [0; 16]; let n = socks_ip::parse(host, raw);
    if n == 0 && !dns(host) { return 1; }
    out.append("\x05\x01\0");
    if n == 0 { out.push(3); out.push(host.len as u8); out.append(host); }
    else { out.push(if n == 4 { 1 as u8 } else { 4 as u8 }); out.append(raw[..n]); }
    out.push((port >> 8) as u8); out.push(port as! u8); return 0;
}
fn exact(fd: i64, until: i64, n: i64, buf: u8[>..]&) -> i64 {
    let end = buf.len + n;
    while buf.len < end {
        let left = until - clock_ns(); if left <= 0 { return 2; }
        let ready = net::poll_read(fd, ((left + 999999) / 1000000) as i32); if ready == 0 { return 2; } if ready < 0 || net::read(fd, buf, end - buf.len) <= 0 { return 3; }
    }
    return 0;
}
fn write_packet(fd: i64, until: i64, buf: const u8[:]) -> i64 {
    var pos = 0; while pos < buf.len {
        let left = until - clock_ns(); if left <= 0 { return 2; } let ms = ((left + 999999) / 1000000) as i32;
        if !net::set_timeout(fd, ms, ms) { return 3; } let n = net::write(fd, buf[pos..]); if n <= 0 { return if clock_ns() >= until { 2 } else { 3 }; } pos += n;
    } return 0;
}
// Ownership stays with the caller. Close after failure and set application timeouts after success.
fn open_tunnel(fd: i64, host: const u8[:], port: i64, timeout: i64, out: Bound&) -> i64 {
    if fd <= 0 || timeout <= 0 || timeout > 60000 { return 1; } let until = clock_ns() + timeout * 1000000;
    var req = str(""); if request(host, port, req) != 0 { return 1; }
    var rc = write_packet(fd, until, "\x05\x01\0"); if rc != 0 { return rc; }
    var reply = str(""); rc = exact(fd, until, 2, reply); if rc != 0 { return rc; }
    if reply[0] != 5 { return 4; } if reply[1] != 0 { return 5; }
    rc = write_packet(fd, until, req); if rc != 0 { return rc; }
    reply.clear(); rc = exact(fd, until, 4, reply); if rc != 0 { return rc; }
    if reply[0] != 5 || reply[2] != 0 || reply[1] > 8 { return 4; } if reply[1] != 0 { return 100 + reply[1]; }
    let kind = reply[3]; var len = 0;
    if kind == 1 { len = 4; } else if kind == 4 { len = 16; } else if kind == 3 {
        rc = exact(fd, until, 1, reply); if rc != 0 { return rc; } len = reply[4]; if len == 0 { return 4; }
    } else { return 4; }
    let begin = reply.len; rc = exact(fd, until, len + 2, reply); if rc != 0 { return rc; }
    let addr = reply[begin..begin + len]; if kind == 3 && !dns(addr) { return 4; }
    let bound = (reply[begin + len] as i64) * 256 + reply[begin + len + 1]; out = Bound { kind, addr, bound }; return 0;
}
