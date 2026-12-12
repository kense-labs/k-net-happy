import std;
import net_happy from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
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
fn observe(k: i64, a: const u8[:], b: const u8[:], mask: i64, delay: i64) {
    let l = fixture(a); let r = fixture(b); assert(l > 0 && r > 0);
    let x = net_happy::Endpoint { a, net::local_port(l) }; let y = net_happy::Endpoint { b, net::local_port(r) };
    let one = mask % 2 == 1; let two = mask >= 2;
    if !one { net::close(l); } if !two { net::close(r); }
    var w = net_happy::Winner { .. };
    let rc = net_happy::race_addresses(x, y, delay, 2000, w);
    var post = rc == 2 && w.socket == 0 && w.index == -1;
    if w.socket > 0 {
        post = (w.index == 0 && one) || (w.index == 1 && two);
        if post {
            let peer = net::accept(if w.index == 0 { l } else { r }, 100);
            post = peer > 0;
            if peer > 0 {
                var data = str("");
                post = net::set_timeout(peer, 200, 200) && net::write_all(w.socket, "K") && net::read(peer, data, 1) == 1 && data[..] == "K";
                net::close(peer);
            }
        }
        net::close(w.socket);
    }
    if one { net::close(l); } if two { net::close(r); }
    law(k, mask != 0, rc == 0, post);
}
fn main() {
    var k = 0;
    let hosts = ["127.0.0.1", "::1", "::ffff:7f00:1", "1:::2", "01.0.0.1", "localhost"];
    let delays = [-1, 0, 19, 20];
    for i in hosts.len { for j in hosts.len { for delay in delays { for mode in 3 {
        let a = net_happy::Endpoint { hosts[i], if mode == 1 { 0 } else { 1 } };
        let b = net_happy::Endpoint { hosts[j], if mode == 2 { 65536 } else { 65535 } };
        let want = i + j == 1 && mode == 0 && delay >= 0 && delay < 20;
        let ok = net_happy::validate(a, b, delay, 20);
        var w = net_happy::Winner { 0, 17 };
        let isolated = want || (net_happy::race_addresses(a, b, delay, 20, w) == 1 && w.socket == 0 && w.index == 17);
        law(k, want, ok, isolated && a.ip[..] == hosts[i] && b.ip[..] == hosts[j]); k += 1;
    } } } }
    for mask in 4 { for delay in [0, 5, 25] {
        observe(k, "::1", "127.0.0.1", mask, delay); k += 1;
        observe(k, "127.0.0.1", "::1", mask, delay); k += 1;
    } }
}
