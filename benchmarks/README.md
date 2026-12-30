# 编译器性能与正确性对照

## V3.9 十七项变换的独立对照

[测量结果和退化](reference/v3-linux-aarch64/README.md) · [开关与决策](../docs/v3.md) · [镜像复现](../docker/README.md)

~~~sh
data=benchmarks/reference/v3-linux-aarch64
python3 -B benchmarks/audit.py "$data"
python3 -B benchmarks/v3/verify.py "$data"
VEYK_REPEAT=3 ./docker/v3.sh all
~~~

[matrix.py](matrix.py) 复用 V2 的固定输入和运行器，每个用例测 5 组对照与全开、17 组单开、17 组逐项移除，共 39 组。另在 [v3/](v3/) 保存真实库、UART 隔离、工作集和反馈链接实验。原始计时与机器码用分开的命令采集，分函数报告开销不计入编译样本。运行验证脚本只需要 Python 3.9 及以上版本。

## V2.5 九项变换的独立对照

[结果与限制](reference/v2-linux-aarch64/README.md) · [逐项记录](reference/v2-linux-aarch64/results.csv) · [Docker](../docker/README.md)

~~~sh
# 查看并核对已有数据
python3 -B benchmarks/audit.py
python3 -B benchmarks/audit.py benchmarks/reference/v2-linux-aarch64/repeat
# 在新容器内重测
./docker/v2.sh bench
~~~

[V2 脚本](v2.py) 保留 V1 三个算例，并加入 [连续读取和间接读取归约](reduction.c) 与 [标量优化组合](branches.c)。归约每次读取 1024 项，滚动 32768 次，参考模型以独立的前缀和计算每个窗口。标量样例包含固定条件、重复计算、无用表达式、旋转和数据相关分支，迭代 1048576 次。

每个目标和用例有 23 组配置。基准按轮打乱顺序。正式编译关闭诊断，随后对各优化组单独重编，核对报告开关和对象哈希。若正式采样超过一次，[独立复测](replay.py) 会重新运行已验证的原生 ELF，[批量计时](batch.py) 使用原对象和统一的 [main 包装函数](batch.c) 对两个敏感用例排除进程启动。运行完自动执行 [核验](audit.py)。日志区分原生耗时和 QEMU 墙钟时间。

## V1.4 历史基线

[Docker 环境](../docker/README.md) · [参考结果](reference/linux-aarch64/results.csv) · [工具与输入清单](reference/linux-aarch64/manifest.json)

## 测量什么

以 [kernels.c](kernels.c) 的三段无符号整数代码为输入，分别通过 GCC、Clang 和 Veyk 生成目标文件。每个目标都使用相同的 C17、`-O2` 和输入。三段代码分别覆盖带偏移的点积、条件加权差值和周期边界三点模板。固定种子 17，每段计算 1,024 轮，每轮 1,024 个元素。独立的 [Python 参考模型](compare.py) 计算 32 位输出，所有预热和正式执行都必须匹配。

| 目标 | 编译 | 链接与执行 |
|---|---|---|
| Linux 本机 | GCC 13、Clang 18、Veyk 调用相同 Clang | 使用同一个 Clang 驱动链接，直接执行 ELF |
| RV64IMC LP64 | 裸机 GCC、Clang 和 Veyk，统一 medany 和 freestanding | 使用同一份启动对象、链接脚本和 LLD，交给 QEMU virt 执行 |

编译器比较只改变编译阶段。Veyk 自身的完整编译与链接路径由 CTest 和 Docker 内的 RV64 示例另行验证。每个组合执行一次预热和五次正式的编译、链接与运行，分别取中位数。每次启动独立进程，计时包含进程启动。运行按固定顺序进行，未控制主机负载、频率和温度。毫秒级差异可能由噪声引起。

~~~sh
./docker/run.sh bench
# 可选，在同一镜像上增加采样
VEYK_OFFLINE=1 VEYK_REPEAT=11 ./docker/run.sh bench
~~~

每个新目录的 `bench/manifest.json` 记录工具路径、版本、SHA256、输入和预期结果。`commands.jsonl` 逐条保留参数数组、工作目录、退出码、标准输出、诊断与耗时。`results.csv` 记录可执行文件的 `.text`、`.rodata` 字节数、签名、对象和 ELF 的 SHA256、各项中位数。两种运行时间分列，`qemu_ms` 只反映模拟器在当前主机上的墙钟耗时，不能用于推导目标 CPU 周期、IPC 或芯片速度。

## 首次基线

使用提交 `1aeb8f9`，Linux aarch64、Clang 18.1.3、宿主 GCC 13.3.0、裸机 GCC 13.2.0、LLD 18.1.3 和 QEMU 8.2.2。共 18 组，108 次执行均通过签名核对。下表为固定脚本下 RV64 ELF 的 `.text` 字节数，包括启动和输出代码。

| 用例 | 输出 | GCC | Clang | Veyk |
|---|---|---:|---:|---:|
| dot | `108d2eba` | 292 | 542 | 542 |
| weighted_diff | `8c1f9605` | 322 | 560 | 560 |
| stencil | `4ebbbc6b` | 332 | 576 | 576 |

两种目标上的六对 Clang 与 Veyk 目标文件、最终 ELF 逐字节一致。V1 的价值在于确立正确性和代价基线。三个 RV64 样例中 GCC 的代码段较小，原因需在后续比较反汇编和代码布局后判断。V2 开始时保留相同工具链、输入与链接环境，分别测原版 Clang、Veyk 关闭和开启新增 pass 的结果。
