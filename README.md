# k-net-socks

K0411 · 代理客户端 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

在调用方已连接的 TCP 端点完成 SOCKS5 无认证 CONNECT，支持严格 IPv4、纯十六进制 IPv6 和 ASCII DNS 主机名。校验响应、返回绑定地址原始字节与端口，读写共享握手时间预算，成功不多读应用数据。调用方独占并关闭连接，成功后须另设业务超时。不支持鉴权、UDP、BIND、区域标识或真实外部代理。

## 使用与验证

在消费项目运行 `k add kense-labs/k-net-socks` 和 `k lock`，然后在源码中使用 `import net_socks;`。

[实现](net_socks.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

八个主机、五个端口以及版本、十个应答状态、保留字节与三种地址编码的 TCP 回环组合。另测逐字节发送、半关闭、超时、断连、方法拒绝和应用尾字节。未穷举系统调度及任意分片。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
