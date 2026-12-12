# k-net-happy

K0412 · 双栈连接竞速 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

一个 IPv4 和一个十六进制 IPv6 TCP 端点，按调用顺序启动，备用连接可延迟。首个成功连接交给调用方，取消另一任务，首个失败后等待或提前启动另一端。共享单调时钟预算 1 至 60000 毫秒，过期结果不交付。不做 DNS、多候选排序、IPv6 区域标识、映射地址或完整 RFC 8305。

## 使用与验证

在消费项目运行 `k add kense-labs/k-net-happy` 和 `k lock`，然后在源码中使用 `import net_happy;`。

[实现](net_happy.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

六类地址两两组合、四种延迟和三类端口，再用真实双栈回环的两种顺序、四种监听状态、三种延迟核对胜者索引与实际数据传输。端到端另测落选端关闭、半关闭、小缓冲区和重复使用输出。依赖主机双栈回环，未穷尽任务调度、内核排队、资源耗尽与长时间网络故障。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
