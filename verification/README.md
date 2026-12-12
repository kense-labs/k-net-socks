# 有限域契约验证

- 实现提交 `22b58182a382e28a51ba8c2b162e181f0863c293`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为在调用方已连接的 TCP 端点完成 SOCKS5 无认证 CONNECT，支持严格 IPv4、纯十六进制 IPv6 和 ASCII DNS 主机名。校验响应、返回绑定地址原始字节与端口，读写共享握手时间预算，成功不多读应用数据。调用方独占并关闭连接，成功后须另设业务超时。不支持鉴权、UDP、BIND、区域标识或真实外部代理。
- [独立判据及枚举](model.k) 生成 160 个观察值，期望为真的有 11 个，为假的有 149 个。
- 输入边界为八个主机、五个端口以及版本、十个应答状态、保留字节与三种地址编码的 TCP 回环组合。另测逐字节发送、半关闭、超时、断连、方法拒绝和应用尾字节。未穷举系统调度及任意分片。
- 契约文件 SHA-256 为 `2b70afe40cab23e115fe4ac40e5cb88210054559905dc4c6c520897e09c74231`。

## 结果

```text
states: 319 generated, 160 distinct, 0 left on queue, depth 2
actions (times enabled): Done=159 Evaluate=159
VERDICT: PASS
states: 321 generated, 161 distinct, 0 left on queue, depth 2
actions (times enabled): Done=160 Evaluate=160
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `reply[0] != 5 || reply[2] != 0 || reply[1] > 8` 改为 `reply[0] != 5 || reply[1] > 8` 后，第 43 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
