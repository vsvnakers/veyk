# Veyk V3、V2 与 V1 可复现环境

[首页](../README.md) · [V3 使用说明](../docs/v3.md) · [V2 使用说明](../docs/v2.md) · [V1 使用说明](../docs/v1.md) · [对照方法](../benchmarks/README.md)

在项目根目录运行。宿主只需要 Git、Docker 和 POSIX shell。首次构建会下载 Ubuntu 和工具包。Veyk 源码不会被复制到镜像。运行阶段禁网，以当前用户的 UID/GID 只读挂载仓库，在容器临时目录里构建，在专用目录里保存报告。

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
./docker/v3.sh build
VEYK_OFFLINE=1 VEYK_REPEAT=3 ./docker/v3.sh all
~~~

## V3 插件、工程与反馈

`./docker/v3.sh` 支持 `build`、`test`、`bench`、`all`，默认 `all`。沿用 LLVM 18 环境，新增插桩运行库、按 SHA-256 固定的 SQLite 3.45.3 和 fmt 10.2.1 源码压缩包，镜像标签为 `veyk-v3:llvm18`。需要支持 `ADD --checksum` 的 BuildKit。镜像与 [Dockerfile](Dockerfile) 分开保留，系统包可能因 APT 更新而变化。

- `test` 编译、安装、跑 CTest、检查 IR 和 RV64 签名。`bench` 包括 468 组微基准、两个第三方库、18 组共用 UART、16 种工作集与 8 组 PGO 和 ThinLTO 配置。`all` 运行两部分。
- `VEYK_REPEAT` 默认 5，参考数据用 3，CI 用 1。设置为 1 时跳过额外的进程与批量复测。每次运行创建独立输出目录，保存 `commit.txt` 与 `worktree.txt`（有 Git 时）、目标文件、ELF、命令日志及 `bench/` 数据。运行时只读挂载当前工作区，基准期间请勿编辑被测文件。
- [参考数据与复核方法](../benchmarks/reference/v3-linux-aarch64/README.md)包含镜像 ID、包清单、实测数据和镜像归档校验值。二进制镜像保存在本地。要在同架构离线机器使用，复制 Git 检出、归档及其配套校验文件。

~~~sh
mkdir -p build/docker
arch=$(docker image inspect veyk-v3:llvm18 --format '{{.Architecture}}')
file="veyk-v3-linux-$arch.tar.gz"
docker image save veyk-v3:llvm18 | gzip -1 > "build/docker/$file"
(cd build/docker && shasum -a 256 "$file" > "$file.sha256")

# 在另一台 arm64 主机上恢复同一次导出的文件
file=veyk-v3-linux-arm64.tar.gz
(cd build/docker && shasum -a 256 -c "$file.sha256")
docker image load -i "build/docker/$file"
VEYK_OFFLINE=1 ./docker/v3.sh test
~~~

## V2 插件与对照

`./docker/v2.sh` 支持 `build`、`test`、`bench`、`all`，默认 `all`。它选择 Dockerfile 的 `v2` 阶段并使用 `veyk-v2:llvm18` 标签。V1 保留自己的阶段和标签。两者共用 [执行入口](run.sh) 和 [容器内检查](check.sh)。构建 V2 会安装 llvm-18-dev 和 llvm-18-tools，随后用匹配的 Clang 18 编译插件。镜像中的开发包以 [实际清单](../benchmarks/reference/v2-linux-aarch64/packages.tsv) 为准。不同时间重建时 APT 补丁版本可能变化。

~~~sh
./docker/v2.sh build
VEYK_OFFLINE=1 ./docker/v2.sh test
VEYK_OFFLINE=1 VEYK_REPEAT=5 ./docker/v2.sh bench
~~~

`test` 包含安装后插件加载、IR 验证、CTest 和 RV64 固件签名。输出目录中有 `branches.ll`、`branches.log`、`gather.txt` 及 `install/lib/veyk/VeykPasses.so`。`bench` 在当前代码上用 `--passes=v2` 和旧归约策略跑 276 组，严格回放旧实现请检出 `38755fc`。脚本保存命令、未汇总样本、报告、ELF 和反汇编。默认 5 次正式采样，另做 51 轮进程复测与 21 轮批量计时。CI 设为 1，仅做基础对照和核验。

### 保存和恢复 V2 镜像

~~~sh
mkdir -p build/docker
arch=$(docker image inspect veyk-v2:llvm18 --format '{{.Architecture}}')
file="veyk-v2-linux-$arch.tar.gz"
docker image save veyk-v2:llvm18 | gzip -1 > "build/docker/$file"
(cd build/docker && shasum -a 256 "$file" > "$file.sha256")
~~~

将归档和校验文件带到同架构机器的 `build/docker/`，还需复制或检出本项目。以下按 arm64 示范。归档仅保存在本地，仓库保留环境配方和参考结果，校验值对应那次导出的字节流。

~~~sh
(cd build/docker && shasum -a 256 -c veyk-v2-linux-arm64.tar.gz.sha256)
docker image load -i build/docker/veyk-v2-linux-arm64.tar.gz
VEYK_OFFLINE=1 ./docker/v2.sh all
~~~

## V1 入口与公共输出

| 入口 | 内容 |
|---|---|
| `./docker/run.sh build` | 只构建镜像，默认标记 `veyk-v1:ubuntu24` |
| `./docker/run.sh test` | Release 构建、安装、驱动检查、CTest、RV64 运行和反汇编 |
| `./docker/run.sh bench` | 构建、安装、RV64 样例和三套编译器的基准对照，跳过 CTest |
| `./docker/run.sh all` | 以上全部流程。无参数时默认执行 |
| `VEYK_OFFLINE=1 ./docker/run.sh all` | 只用已存在的本地镜像，不重新构建或下载 |

每次运行创建独立的 `build/docker/run-XXXXXXXX/`，日志打印实际绝对路径。可设置 `VEYK_IMAGE` 选择其他标签，`VEYK_REPEAT` 控制基准正式采样次数，默认 5 次。CI 使用一次正式采样，只检查功能。

- `commit.txt`、`worktree.txt` 在有 Git 元数据时记录提交和未提交变动。复测前检查工作区是否干净。
- `image.txt`、`packages.tsv`、`doctor.txt` 分别记录实际镜像 ID、完整包清单和编译器探测信息。
- `install/bin/` 是 **Linux** 容器里的可执行文件，macOS 用户在本机另行构建。
- `ctest.log`、`ctest.xml` 保存测试结果。`signature.elf`、`signature.asm` 和 `uart.txt` 用于检查启动与 UART 输出。应得到 `dc39d867`。
- `bench/` 保存每个目标和用例的对象、程序、原始命令、计时、签名、输入哈希与 CSV。失败时先看最后一条命令及标准错误。

## 版本与离线保存

[Dockerfile](Dockerfile) 固定 Ubuntu 24.04 的多架构镜像摘要，使用 Clang/LLD 18、GCC 13、交叉 GCC 和 QEMU。`reference-packages.tsv` 是本次 Linux arm64 验证的关键包清单。APT 的补丁版本可能随时间变化。需要复用完全相同的用户空间时，请直接保存并传递已验证的镜像，同时记录 Git 提交和 CPU 架构。建议不同架构分别原生构建。

~~~sh
# 在已构建镜像的机器上执行
mkdir -p build/docker
arch=$(docker image inspect veyk-v1:ubuntu24 --format '{{.Architecture}}')
file="veyk-v1-linux-$arch.tar.gz"
docker image save veyk-v1:ubuntu24 | gzip -1 > "build/docker/$file"
(cd build/docker && shasum -a 256 "$file" > "$file.sha256")
~~~

将压缩包和校验文件复制到同架构机器的 `build/docker/`。以下以 arm64 为例。Linux 也可以用 `sha256sum -c` 核对。

~~~sh
(cd build/docker && shasum -a 256 -c veyk-v1-linux-arm64.tar.gz.sha256)
docker image load -i build/docker/veyk-v1-linux-arm64.tar.gz
VEYK_OFFLINE=1 ./docker/run.sh all
~~~

镜像和报告放在 Git 忽略的 `build/` 中。仓库保留构建配方、入口、版本清单和体积较小的参考数据。早期 [V0 环境](../ci/linux.Dockerfile) 仅用于历史复测。
