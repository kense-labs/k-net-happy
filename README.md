# k-net-happy

K0412 · 双栈连接竞速 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

一个 IPv4 和一个十六进制 IPv6 TCP 端点，按调用顺序启动，备用连接可延迟。首个成功连接交给调用方，取消另一任务，首个失败后等待或提前启动另一端。共享单调时钟预算 1 至 60000 毫秒，过期结果不交付。不做 DNS、多候选排序、IPv6 区域标识、映射地址或完整 RFC 8305。

## 架构与安装

根门面 [`net_happy.k`](net_happy.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import net_happy;`：

```sh
k add kense-labs/k-net-happy --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](net_happy.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：六类地址两两组合、四种延迟和三类端口，再用真实双栈回环的两种顺序、四种监听状态、三种延迟核对胜者索引与实际数据传输。端到端另测落选端关闭、半关闭、小缓冲区和重复使用输出。依赖主机双栈回环，未穷尽任务调度、内核排队、资源耗尽与长时间网络故障。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
