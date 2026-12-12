# 有限域契约验证

- 实现提交 `38c73bc2a5b77cd9e6deee7e366167c50aceaa3c`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为一个 IPv4 和一个十六进制 IPv6 TCP 端点，按调用顺序启动，备用连接可延迟。首个成功连接交给调用方，取消另一任务，首个失败后等待或提前启动另一端。共享单调时钟预算 1 至 60000 毫秒，过期结果不交付。不做 DNS、多候选排序、IPv6 区域标识、映射地址或完整 RFC 8305。
- [独立判据及枚举](model.k) 生成 456 个观察值，期望为真的有 22 个，为假的有 434 个。
- 输入边界为六类地址两两组合、四种延迟和三类端口，再用真实双栈回环的两种顺序、四种监听状态、三种延迟核对胜者索引与实际数据传输。端到端另测落选端关闭、半关闭、小缓冲区和重复使用输出。依赖主机双栈回环，未穷尽任务调度、内核排队、资源耗尽与长时间网络故障。
- 契约文件 SHA-256 为 `1b5cb7272662264e7012bed5632bab0be8ef70e2b9732e7be8779090caadecec`。

## 结果

```text
states: 911 generated, 456 distinct, 0 left on queue, depth 2
actions (times enabled): Done=455 Evaluate=455
VERDICT: PASS
states: 913 generated, 457 distinct, 0 left on queue, depth 2
actions (times enabled): Done=456 Evaluate=456
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `Winner { fd, index }` 改为 `Winner { fd, 1 - index }` 后，第 438 号观察值出现反例。预期 1，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
