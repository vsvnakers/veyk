# Veyk V1 可复现环境

[首页](../README.md) · [V1 使用说明](../docs/v1.md) · [对照方法](../benchmarks/README.md)

在项目根目录运行。宿主只需要 Git、Docker 和 POSIX shell。首次构建会下载 Ubuntu 和工具包。源码不会被复制到镜像。运行阶段禁网，以当前用户的 UID/GID 只读挂载仓库，在容器临时目录里构建，在专用目录里保存报告。

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
./docker/run.sh all
~~~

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
