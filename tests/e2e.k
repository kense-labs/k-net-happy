import std;
import net_happy from "..";
import net;
// Use a listener outside the usual ephemeral client port range to reduce
// the chance of a loopback self-connect after closing the refusal fixture.
fn fixture(host: const u8[:]) -> i64 {
    for i in 256 {
        let l = net::listen_tcp(host, (16220 + i) as i32);
        if l > 0 { return l; }
    }
    return -1;
}
import os;
fn trial(first: const u8[:], second: const u8[:], mode: i64, delay: i64) {
    let a = fixture(first); let b = fixture(second); assert(a > 0 && b > 0);
    let x = net_happy::Endpoint { first, net::local_port(a) }; let y = net_happy::Endpoint { second, net::local_port(b) };
    if mode == 1 || mode == 3 { net::close(a); }
    if mode == 2 || mode == 3 { net::close(b); }
    var w = net_happy::Winner { .. }; let start = clock_ns();
    let rc = net_happy::race_addresses(x, y, delay, 2000, w);
    if mode == 3 && (rc != 2 || w.socket != 0 || w.index != -1) { print(first, " ", delay, " rc ", rc, " ", w.socket, " ", w.index, " ns ", clock_ns() - start); }
    if mode == 3 { assert(rc == 2 && w.socket == 0 && w.index == -1); return; }
    assert(rc == 0 && w.socket > 0);
    if mode == 1 && delay == 1500 { assert(clock_ns() - start < 1400000000); }
    defer net::close(w.socket);
    assert((mode != 1 || w.index == 1) && (mode != 2 || w.index == 0));
    let saved = w.socket;
    assert(net_happy::race_addresses(x, y, 0, 500, w) == 4 && saved == w.socket);
    let listener = if w.index == 0 { a } else { b };
    let peer = net::accept(listener, 1000); assert(peer > 0); defer net::close(peer);
    assert(net::set_timeout(peer, 500, 500) && net::set_timeout(w.socket, 500, 500));
    var buf = str(""); assert(net::poll_read(peer, 2) == 0);
    assert(net::write_all(w.socket, "K3") && net::shutdown_write(w.socket));
    assert(net::read(peer, buf, 1) == 1 && net::read(peer, buf, 1) == 1 && net::read(peer, buf, 1) == 0 && buf[..] == "K3");
    assert(net::write_all(peer, "s") && net::shutdown_write(peer));
    assert(net::read(w.socket, buf, 1) == 1 && net::read(w.socket, buf, 1) == 0 && buf[..] == "K3s");
    if mode == 0 {
        let other = net::accept(if w.index == 0 { b } else { a }, 20); assert(other >= 0);
        if other > 0 { assert(net::set_timeout(other, 500, 500)); let n = net::read(other, buf, 1); net::close(other); assert(n == 0 || n == -1); }
    }
    if mode != 1 { net::close(a); } if mode != 2 { net::close(b); }
}
fn main() {
    for i in 4 { trial("::1", "127.0.0.1", i, 0); trial("127.0.0.1", "::1", i, 20); }
    trial("::1", "127.0.0.1", 1, 1500);
    var w = net_happy::Winner { .. }; let e = net_happy::Endpoint { "::1", 1234 };
    assert(net_happy::race_addresses(e, e, 1, 99, w) == 1 && net_happy::happy_diagnostic(1) == "invalid address pair or timing");
    print("E2E OK");
}
