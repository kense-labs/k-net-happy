namespace net_happy;
import std;
import net;
import os;
import .internal.happy_ip;
struct Endpoint { ip: u8[..45], port: i32 }
struct Winner { socket: i64 = 0, index: i64 = -1 }
inline fn happy_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "invalid address pair or timing"; } if rc == 2 { return "both connections failed"; } if rc == 3 { return "deadline expired"; } return "output owns a socket";
}
inline fn family(e: const Endpoint&) -> i64 {
    if e.port < 1 || e.port > 65535 { return 0; }
    var b: u8[16] = [0; 16]; let size = happy_ip::parse(e.ip, b);
    if size == 16 {
        var mapped = b[10] == 255 && b[11] == 255;
        for i in 10 { if b[i] != 0 { mapped = false; } }
        if mapped { return 0; }
    }
    return size;
}
inline fn validate(a: const Endpoint&, b: const Endpoint&, delay: i64, budget: i64) -> bool {
    if budget <= 0 || budget > 60000 || delay < 0 || delay >= budget { return false; }
    let x = family(a); let y = family(b); return x != 0 && y != 0 && x != y;
}
inline fn remaining(end: i64) -> i64 {
    let ns = end - clock_ns(); if ns <= 0 { return 0; } return (ns + 999999) / 1000000;
}
async fn attempt(e: Endpoint, delay: i64, end: i64) -> i64 {
    if delay > 0 { let _ = await delay_ms(delay); }
    let left = remaining(end); if left == 0 { return -1; }
    return await net::connect_tcp_async(e.ip, e.port, left as i32);
}
// The caller owns only the winning handle. A filled output is never overwritten.
fn race_addresses(a: Endpoint, b: Endpoint, delay: i64, budget: i64, out: Winner&) -> i64 {
    if out.socket != 0 { return 4; }
    if !validate(a, b, delay, budget) { return 1; }
    let start = clock_ns(); let end = start + budget * 1000000;
    var fd = -1; var index = -1;
    task_scope(attempt(a, 0, end), attempt(b, delay, end)) { scope =>
        loop {
            let left = remaining(end);
            if left == 0 || scope.finished(0) || scope.finished(1) { break; }
            scope.wait_for(left);
        }
        if scope.finished(0) {
            fd = scope.join(0); index = 0;
            if fd > 0 { scope.cancel(1); }
            else {
                index = 1;
                if clock_ns() - start < delay * 1000000 {
                    scope.cancel(1);
                    let left = remaining(end); if left > 0 { fd = net::connect_tcp(b.ip, b.port, left as i32); }
                } else { fd = scope.join(1); }
            }
        } else if scope.finished(1) {
            fd = scope.join(1); index = 1;
            if fd > 0 { scope.cancel(0); } else { fd = scope.join(0); index = 0; }
        } else { scope.cancel(0); scope.cancel(1); }
    }
    if remaining(end) == 0 { if fd > 0 { net::close(fd); } return 3; }
    if fd <= 0 { return 2; }
    out = Winner { fd, index }; return 0;
}
