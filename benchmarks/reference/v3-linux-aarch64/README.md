# V3.9 实测与消融

[使用说明](../../../docs/v3.md) · [主矩阵](results.csv) · [原始采样](samples.csv) · [循环决策](plans.jsonl) · [逐函数报告](reports.jsonl.gz) · [干净检出复测](repeat/) · [工程](projects/projects.csv) · [反馈与链接](feedback/feedback.csv)

**建议保留默认关闭。** AArch64 上的间接读取归约 `gather` 能稳定缩短这轮测试中相对 Clang 的耗时，同时增加 20 字节。GCC 在这个样例上更快。其余样例、两种工程和 16 种工作集没有给出通用默认开启的依据。RV64 只测正确性和体积。

## 一次主测与一次干净检出

主测来自 [b081924](https://github.com/vsvnakers/veyk/commit/b081924d74e0b3bcc92374ae99350ed5a56f9ac6)，复测来自 [03383f5](https://github.com/vsvnakers/veyk/commit/03383f5233397ead36254f5289ef55ca19c95bb7)。两次使用同一 Linux arm64 Docker 环境，源自同一台开发机。编译器为 Clang/LLD 18.1.3、本机 GCC 13.3、裸机 GCC 13.2。见[清单与输入哈希](manifest.json)、[包版本](packages.tsv)、[镜像 ID](image.txt)、[镜像导出校验](veyk-v3-linux-arm64.tar.gz.sha256)、[测试日志](ctest.log)及[复测日志](repeat/ctest.log)。

- 六个 C17 算例、两种目标、39 组配置。包括 GCC、Clang、Veyk 关闭、仅装插件、全开，以及 17 组单开和 17 组从全开移除。使用 `-O2`，每轮打乱次序，每个目标固定链接器。主测每组预热一次并正式采样三次，合计 1872 次。复测每组预热一次并采样一次，合计 936 次。
- 两次各通过 47 项 CTest。468 组对象、ELF 的 SHA-256、代码段大小、签名与复测逐项一致。插件哈希一致。`none`、`observe` 和原版 Clang 在每组的对象与 ELF 均逐字节一致。开启诊断额外编译，检查报告版与计时版的对象哈希。
- AArch64 只有 `weighted_diff`、`gather` 的全开 ELF 不同于 Clang。RV64 只有 `weighted_diff`、`stencil` 的全开 ELF 发生变化。单开和移除实验中，只有 `ssa` 和 `reduce` 在这六个用例中改变了至少一个 ELF。其他开关有专用 IR 测试，不能据此推断能改善普通工程。

## AArch64 运行时间

[51 轮独立进程](replay.csv)含进程启动。下表另用[进程内批量计时](batch.csv)，每轮调用原对象的 `main` 32 次，含初始化和结果输出。两个样例、四个编译配置、一次预热和 21 次正式轮共 5632 次调用，逐次核对输出。前四列为每次调用的墙钟中位数，单位 ms。最后两列先取同轮比值再取中位数，低于 1 表示全开更快。

| 样例 | GCC | Clang | 关闭 | 全开 | 全开 / Clang | 全开 / GCC |
|---|---:|---:|---:|---:|---:|---:|
| gather | 4.9035 | 6.6469 | 6.5288 | 5.6068 | 0.8695 | 1.1314 |
| weighted_diff | 0.7332 | 0.4152 | 0.4476 | 0.4253 | 1.0289 | 0.5809 |

以轮为单位做 10000 次配对重采样，固定种子 390。`gather` 相对 Clang、关闭、GCC 的比值及描述性 95% 区间分别为 0.8695 [0.8143, 0.8936]、0.8807 [0.8397, 0.8975]、1.1314 [1.1109, 1.1801]。相对 Clang 的 21 轮均较快。`weighted_diff` 相对 Clang 的区间为 [0.8949, 1.0873]，方向不确定。容器调度、频率和共享宿主负载没有固定，这些区间只刻画本批采样。未测真实 RV64 周期或 IPC。

[原始 gather 的 window 反汇编](probes/gather-window.asm)中，GCC 的函数为 96 字节，末尾合并旧值。Clang 为 92 字节，在第一次加法就读旧值。全开为 112 字节，循环内有四条累加链，出口合并。成本模型选择的拆链在本例最终指令中仍然存在。后续应重点研究如何在较少寄存器与指令下安排加载、局部和与旧值的合并。

## 体积和两次修正

表中单位为字节。最后两列为六个整程序 `.text` 相对同目标 Clang 的几何平均比值。

| 版本 | AArch64 dot | AArch64 gather | RV64 gather | AArch64 比值 | RV64 比值 |
|---|---:|---:|---:|---:|---:|
| 原版 Clang | 636 | 600 | 574 | 1.000 | 1.000 |
| [首轮](pilot/results.csv) | 620 | 716 | 604 | 1.017 | 1.078 |
| [中间版](intermediate/results.csv) | 760 | 620 | 574 | 1.036 | 1.000 |
| [主测](results.csv) | 636 | 620 | 574 | 1.005 | 1.000 |

首轮 `gather` 关闭展开后从 716 降到 620 字节。先拒绝纯写初始化展开、限制标量 RV 的嵌套展开和加载压力下的拆链。中间版 `dot` 关闭展开或交换中的任一项都回到 636 字节。最终对所有目标跳过内层展开，给后续向量化保留原循环。首轮和中间版的矩阵可单独复核。中间版在已完成测量后因运行中的脚本被编辑，最后一条校验命令未正常执行。补充数据已单独校验，最终两次流程从头运行成功。

RV64 的六个全开代码段均与 Clang 等长，仍比 GCC 大，几何平均比值 1.688。[18 组共用 UART](probes/isolation.csv)的 QEMU 签名全部正确。共用输出对象后全开相对 GCC 的整程序比值为 1.048，仅计 `main` 和 `window` 的合计则为 1.155。三种口径包含的代码不同。`gather` 的 `window` 为 94 字节，对照 GCC 的 88 字节和 Clang 的 94 字节。

## 归约策略与工作集

[独立内核](../../v3/window.c)使用同一份外部定时程序、4 KiB 至 16 MiB 的表和连续、置换、随机、热点四种分布。另有同大小索引数组。每个输入遍历 4194304 个索引。七个配置共 [448 次运行](probes/worksets.csv)，预热不计入中位数。表的构造、分配和打印在计时外。

[决策与哈希](probes/decision.jsonl)和[内核汇编](probes/worksets-window.asm)显示 `keep/late/pair/full` 的函数分别为 68、68、72、88 字节。`auto` 只看到静态循环，所有输入统一选择 `full`，二者 ELF 完全相同。逐输入比较四种显式方案的计时中位数，自动方案与其中最小值的比值几何平均为 1.072。只有三轮样本，甚至同一 ELF 的计时也会偏离，挑选最小值还会放大噪声。不能把 7.2% 全部视为可实现的收益。

## 编译开销和工程

微基准从启动驱动到目标文件生成的耗时，全开相对 Clang 的几何平均比值为 AArch64 1.024、RV64 1.125。相对关闭则为 0.991 和 1.065。每组只有三次正式编译，尤其需要在 RV64 上复查开销。

[SQLite 与 fmt](projects/projects.csv)在 GCC、Clang、关闭、全开四组分别编译库与调用程序，用统一的 Clang 或 Clang++ 链接。SQLite 在内存中执行索引查询，签名 `bdfa2cdd`。fmt 进行十万次格式化，签名 `a0bb61c7`。两批八个 ELF 逐一一致。下表列主测，单位 ms。构建时间仅测一次，运行是七个新进程的中位数。重编只包含调用方和重新链接。没有运行两个上游项目的完整测试集。

| 工程 | 指标 | GCC | Clang | 关闭 | 全开 |
|---|---|---:|---:|---:|---:|
| SQLite | 构建 | 9661.77 | 7489.17 | 7427.64 | 7451.13 |
| SQLite | 重编 | 26.83 | 28.49 | 29.67 | 30.54 |
| SQLite | 运行 | 4.625 | 4.990 | 4.981 | 5.074 |
| fmt | 构建 | 1659.35 | 1156.56 | 1268.89 | 1247.19 |
| fmt | 重编 | 276.84 | 272.76 | 256.31 | 230.16 |
| fmt | 运行 | 4.078 | 3.299 | 3.819 | 3.375 |

[PGO 与 ThinLTO](feedback/feedback.csv)使用干净检出复测的增强版输入。最初的两个种子在循环中途会收敛，保留[初始数据](feedback/first.csv)。新版训练调用 262144 次，评估调用 1048576 次，签名分别为 `abaaae98` 与 `ee99db22`。Clang 与 Veyk 使用相同反馈，分别比较普通、仅 PGO、仅 ThinLTO、两者合用。8 组通过。每个 ThinLTO 目录有两个缓存文件，第二次链接后名称和修改时间保持不变。所有配置都保留 `lookup` 符号，未证明跨模块内联带来收益。

## 单独测量 SSA

[对照脚本](../../v3/ssa.py)在同一个 LLVM 18 的 `opt` 内分别装入 [V2](https://github.com/vsvnakers/veyk/commit/39bce4305ca3cfdab3d2bfc714cb8d15e93d4315) 与主测 V3 的已安装插件，以相同位码进行独立进程测量。每个模块 48 个函数，1 或 8 个连续分支合流点，每个函数 1、8、32、64、65 个栈槽，约一半在读取前被覆盖。先验证 IR，再以 Clang 18 `-O2` 生成对象核对哈希。十个形态的两版对象全部一致。

[独立批次](ssa.csv)取一次预热后七轮 `-time-passes` 报告的变换墙钟中位数，粒度 0.1 ms。64 个栈槽和 8 个合流点下，PHI 从 24576 个降到 12288 个，SSA 从 11.1 ms 降到 4.4 ms。1 个栈槽时两版均为 0.2 ms。65 个栈槽均触发预算拒绝。另存[有并发负载的一批](ssa-concurrent.csv)。此处测量刻意排除了驱动、解析、代码生成和链接。

## 复现和核对

从仓库根目录执行，前两组命令只需 Python 3.9 及以上。各版本的 `reports.jsonl.gz` 是对原始报告的无损压缩。新跑的结果目录直接使用 `reports.jsonl`。`plans.jsonl` 从报告版命令的标准错误提取。二进制、整程序反汇编和完整命令日志保留在本地输出目录。

~~~sh
d=benchmarks/reference/v3-linux-aarch64
for run in "$d" "$d/repeat" "$d/pilot" "$d/intermediate"
do
  python3 -B benchmarks/audit.py "$run"
done
python3 -B benchmarks/v3/verify.py "$d"
python3 -B benchmarks/v3/verify.py "$d/repeat"

# 从头构建与采样
VEYK_REPEAT=3 ./docker/v3.sh all
~~~

要单独复测 SSA，可以把 V2 源码解到临时目录并在同一 V3 镜像中构建两套插件。以下命令在仓库根目录运行，镜像需已构建。

~~~sh
mkdir -p build
scratch=$(mktemp -d "$PWD/build/ssa-XXXXXXXX")
git archive 39bce43 | tar -xf - -C "$scratch"
docker run --rm --network none -u "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$scratch:/old" veyk-v3:llvm18 sh -ec '
  for v in old src
  do
    cmake -S "/$v" -B "/tmp/$v" -G Ninja -DCMAKE_BUILD_TYPE=Release -DVEYK_ENABLE_LLVM=ON
    cmake --build "/tmp/$v" --target VeykPasses --parallel 4
  done
  python3 -B benchmarks/v3/ssa.py /tmp/old/VeykPasses.so /tmp/src/VeykPasses.so /old/ssa.csv'
echo "$scratch/ssa.csv"
~~~
