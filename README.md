# MoonBit C3D

[![CI](https://github.com/TAIminif/TAlminif/actions/workflows/ci.yml/badge.svg)](https://github.com/TAIminif/TAlminif/actions/workflows/ci.yml)

MoonBit C3D（MoonC3D）是用 MoonBit 编写的 C3D 动作捕捉文件工具库。它将三维标记点、不同采样率的模拟信号和事件放在同一时间轴上，支持文件交换、质量检查和同步编辑。

## 快速运行

安装 [MoonBit 工具链](https://www.moonbitlang.cn/download/)（`moonc 1.0.0-rc3` 或更新版本）和 Node.js 22+。命令行工具用 Node.js 读写文件，无需安装 npm 依赖。核心库只依赖 MoonBit 标准库。

在新克隆的仓库运行以下命令。CLI 只创建新文件，再次运行时请换用新的输出目录。

```sh
git clone --branch v0.2.4 https://github.com/TAIminif/TAlminif.git
cd TAlminif
moon build --target js --release
node -e "require('node:fs').mkdirSync('artifacts', {recursive: true})"
node bin/moonc3d.mjs demo artifacts/trial.c3d
node bin/moonc3d.mjs inspect artifacts/trial.c3d
node bin/moonc3d.mjs check artifacts/trial.c3d
node bin/moonc3d.mjs stats artifacts/trial.c3d
```

以上命令应返回退出码 0。

- **查看结构**　`inspect` 显示 20 帧、2 个标记点、2 个模拟通道和 2 个事件。标记点采样率为 100 Hz，模拟信号采样率为 200 Hz。
- **检查文件**　`check` 返回 `{"ok":true,"diagnostics":[]}`。合法的缺失点由 `stats` 统计。
- **定位缺失段**　`RightHeel` 有 17 个有效样本，连续缺失 3 帧。`ForceZ` 和 `EMG` 各有 40 个样本。

## 跨编码比较

将同一试验从 Intel/IEEE 转为 DEC/VAX，再转为 SGI/MIPS，最后与原文件逐帧比较。

```sh
node bin/moonc3d.mjs convert-encoding artifacts/trial.c3d artifacts/dec.c3d dec
node bin/moonc3d.mjs convert-encoding artifacts/dec.c3d artifacts/mips.c3d mips
node bin/moonc3d.mjs compare artifacts/trial.c3d artifacts/mips.c3d
```

预期退出码为 0，输出如下。

```json
{"ok":true,"diagnostics":[]}
```

`compare` 逐帧核对两个文件的解码结果，默认绝对容差为 `1e-6`。需要容纳量化时，可在两条路径后附加点和模拟信号的绝对容差，分别以文件的点单位和校准后模拟通道单位计。帧范围、采样率、标签、单位和事件也参与检查。发现差异时返回退出码 1 和首处差异的位置。缺失点只比较有效状态，其他点还比较坐标、残差和相机掩码。此命令比较解码后的试验语义，原始参数载荷和厂商扩展不参与比较。

`node bin/moonc3d.mjs help` 列出全部命令。数据命令输出 JSON，成功退出码0，格式/参数错误为1，文件或构建错误为2。批处理可在执行 `moon build --target js --release` 后设置 `MOONC3D_NO_BUILD=1` 复用 JS 产物。

## 同步裁剪与导出

```sh
node bin/moonc3d.mjs crop artifacts/trial.c3d artifacts/clip.c3d 5 15
node bin/moonc3d.mjs select-points artifacts/clip.c3d artifacts/heel.c3d 0
node bin/moonc3d.mjs csv artifacts/heel.c3d artifacts/heel.csv points
node bin/moonc3d.mjs csv artifacts/clip.c3d artifacts/force.csv analog
node bin/moonc3d.mjs csv artifacts/clip.c3d artifacts/events.csv events
```

裁剪采用从0开始的半开帧索引 `[5,15)`。输出10帧、每通道20个模拟样本，帧号从1开始，区间内事件时间减去片段起点。CSV 使用校准物理值和实际子采样时间，缺失点坐标留空。

片段中的 `contact` 和 `toe-off` 分别落在约 0 秒和 0.07 秒。将片段与完整试验比较，可验证程序如何报告时间轴变化。下面这条命令预期返回退出码 1，诊断代码为 `TIMELINE_DIFFERENCE`，位置为 `layout`。

```sh
node bin/moonc3d.mjs compare artifacts/trial.c3d artifacts/clip.c3d
```

### JSON 往返和整数存储

```sh
node bin/moonc3d.mjs dump artifacts/trial.c3d artifacts/trial.json
node bin/moonc3d.mjs pack artifacts/trial.json artifacts/repacked.c3d
node bin/moonc3d.mjs convert artifacts/repacked.c3d artifacts/integer.c3d 0.01
node bin/moonc3d.mjs check artifacts/integer.c3d
node bin/moonc3d.mjs convert-encoding artifacts/integer.c3d artifacts/vax.c3d dec
node bin/moonc3d.mjs convert-encoding artifacts/vax.c3d artifacts/integer-mips.c3d mips
```

JSON 包含语义数据和原始参数载荷，可编辑后重新生成 C3D。正比例使用 int16 坐标，负比例使用 float32。整数转换会量化；超出坐标、残差或模拟量可表示范围时返回错误。

## MoonBit API

在应用模块中安装指定版本。

```sh
moon add guoqi/moonbit-c3d@0.2.4
```

在可执行包的 `moon.pkg` 中配置根包导入。已有导入时将该项并入原来的 `import` 块。

```text
import {
  "guoqi/moonbit-c3d" @c3d,
}

pkgtype(kind: "executable")
```

将下列代码保存为该包的 `main.mbt`。程序构建两帧数据，第二帧标记点缺失，然后检查两种编码的读回结果。

```moonbit
fn main {
  try {
    let frames : Array[@c3d.Frame] = [
      { number: 1, points: [@c3d.Marker::new(1.0, 2.0, 3.0)], analog: [], },
      { number: 2, points: [@c3d.Marker::missing()], analog: [], },
    ]
    let trial = @c3d.Document::new(["Heel"], [], frames)
    let intel = @c3d.Reader::new(@c3d.write(trial))
    let bytes = @c3d.write(trial, processor=@c3d.Processor::Dec)
    let report = @c3d.compare(intel, @c3d.Reader::new(bytes))
    println(@c3d.report_json(report).stringify())
  } catch {
    error => abort(error.message())
  }
}
```

在该包目录运行 `moon run .`，预期输出 `{"ok":true,"diagnostics":[]}`。也可在本仓库根目录直接运行两个示例。

```sh
moon run examples/compare
moon run examples/memory
```

第一个示例使用根包进行跨编码比较。第二个示例使用原有的 `"guoqi/moonbit-c3d/lib" @c3d` 导入，输出试验信息和统计摘要，其中 `Heel` 有 2 个有效样本。两个入口共用相同的数据类型。底层参数、字节和帧编解码接口见[完整 API 文档](https://mooncakes.io/docs/guoqi/moonbit-c3d@0.2.4/lib)。

- `@c3d.Reader::new(bytes)` 解析头部和参数，`reader.frame(1)` 读取第二帧，`reader.read_batch(32)` 从游标开始最多读取 32 帧。
- `@c3d.read(bytes)` 解码全部帧用于编辑。`document.crop(5, 15)` 同步裁剪点、模拟信号及事件，`@c3d.write(clip, processor=@c3d.Processor::Mips)` 编码片段。省略处理器参数时保留来源编码。
- `Frame.analog` 的外层为通道，内层为帧内子采样，数值使用校准后的物理单位。独立参数文件使用 `read_parameter_file` 和 `write_parameter_file`。
- 失败操作抛出 `@c3d.C3dError`，用 `kind()` 和 `message()` 获取类别和原因。

## 支持范围

| 功能 | 0.2.4 范围 |
| --- | --- |
| 二进制文件 | Intel/IEEE、DEC/VAX、SGI/MIPS 三种编码，512 字节块，int16 或 float32 点存储 |
| 标记点 | XYZ、残差、7 位相机掩码、缺失点；支持 LABELS/LABELS2/LABELS3 等连续分段 |
| 模拟信号 | 每帧多个子采样，偏移、每通道比例和总比例校准；有符号/无符号整数及浮点存储 |
| 元数据 | 参数组、锁定标记、说明、最多7维数组；数值按处理器转码，字符/字节载荷保留 |
| 事件 | EVENT 参数和传统2/4字符头部事件读取与合并；写出统一采用 EVENT |
| 访问 | 顺序、批次、随机帧读取；逐帧在线统计和跨编码试验比较 |
| 编辑 | 按帧/时间裁剪，同步保留模拟量和区间内事件；选择/重排通道、改名、转换存储 |
| 交换 | `MoonC3D/1` JSON 双向交换，点/模拟量/事件 CSV 导出 |
| 检查 | 文件界限、计数、采样率、比例、帧布局；缺失段、重复标签及事件区间诊断 |

容量：点和模拟通道计数各受 uint16 限制，每帧模拟样本数也不得超过65535；参数区最多255个512字节块，实际可容纳通道数还取决于元数据大小。标准通道字段每段最多255项，最后一段允许预留容量；缺少的可选文本用默认值补齐，数值校准不能缺项。

边界：不进行力平台到力/力矩的推导计算。存在使用中的 FORCE_PLATFORM 时，模拟通道选择报错，避免改变其通道引用。未知厂商参数的结构、锁定状态和说明被保留；数值载荷跨编码时会转码，但不会自动重映射其中的通道引用。编辑后文件规范化写出，不保证逐字节相同。

CLI 只读取普通文件，每个输入和输出文件上限为 128 MiB。用户文本采用 UTF-8，参数标识符使用 ASCII 字母、数字或下划线。

## 测试与来源

在仓库根目录执行。独立对照脚本使用 Python 3.11。

```sh
moon check --deny-warn
moon test --target wasm-gc
moon test --target wasm
moon test --target js
moon build --target js --release
python -m pip install -r requirements-test.txt
python scripts/interop.py
python scripts/compatibility_cases.py --download-official
python scripts/review_regressions.py
python scripts/verify_consumer.py
python scripts/verify_consumer.py --registry
python scripts/count_code.py
moon package --list
moon package
python scripts/check_package.py
```

独立脚本用 `py-c3d 0.6.0` 生成整数和浮点试验，双向比较点数据、残差、相机掩码、通道校准、元数据、裁剪/选择/转换结果，检查统计值、CSV 时间及错误退出。跨编码脚本另下载并校验官方 Sample01、Sample02 的 SHA-256，逐帧对照10个未经修改的有效原件、2个明确修正的副本及各目标编码输出；两个畸形原件的报错与前后哈希另行保留。合成511点/511模拟通道案例独立核对文件字节、校准值和跨分段编辑。报告与合成数据留在被 Git 忽略的 `artifacts/`，官方数据留在 `.tools/compatibility/`，不随 MIT 源码重新分发。Python 只用于验证。

`review_regressions.py` 额外逐样本验证48个小数率及时间边界案例，使用独立字节解码器，输出 `artifacts/review-regressions-*/report.json`；这48例单列，不计入原有21个兼容案例或54个转换输出。CI同时执行这些脚本、独立模块消费验证和本地打包检查，归档报告、文件清单及源码包。`moon package` 只生成本地包，不执行注册表发布；`--list` 仅列文件，随后实际打包并运行 `check_package.py`，核对必需源码、许可证、CRC及排除本机目录。

实现依据 [C3D 官方指南](https://www.c3d.org/docs/C3D_User_Guide.pdf)，独立编写 MoonBit 实现；[py-c3d](https://github.com/EmbodiedCognition/py-c3d) 仅为外部对照工具，未复制其源码。来源许可见 [THIRD_PARTY_NOTICES.md](https://github.com/TAIminif/TAlminif/blob/v0.2.4/THIRD_PARTY_NOTICES.md)，生态查重范围见 [UNIQUENESS.md](https://github.com/TAIminif/TAlminif/blob/v0.2.4/docs/UNIQUENESS.md)。

`verify_consumer.py` 默认通过 `moon.work` 验证本地源码，加上 `--registry` 则从 Mooncakes 下载指定版本。Windows 可运行 `pwsh -File scripts/verify.ps1` 执行本地验证，使用 `-Python` 指定 Python 路径。CI 还在 Linux 上执行 native 测试。

MoonBit C3D 由郭康泰（[TAIminif](https://github.com/TAIminif)）开发，使用 [MIT 许可证](https://github.com/TAIminif/TAlminif/blob/v0.2.4/LICENSE)。当前版本为 [guoqi/moonbit-c3d@0.2.4](https://mooncakes.io/docs/guoqi/moonbit-c3d@0.2.4)。

[兼容案例](https://github.com/TAIminif/TAlminif/blob/v0.2.4/docs/COMPATIBILITY.md) · [设计说明](https://github.com/TAIminif/TAlminif/blob/v0.2.4/docs/DESIGN.md) · [验收复现指南](https://github.com/TAIminif/TAlminif/blob/v0.2.4/docs/FINAL_REVIEW.md) · [更新记录](https://github.com/TAIminif/TAlminif/blob/v0.2.4/CHANGELOG.md)
