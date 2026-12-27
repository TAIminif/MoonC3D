# MoonBit C3D 完整 API

在应用的 `moon.pkg` 中导入这个包，可访问文件读写、参数编解码、帧处理、统计和交换接口。

```text
import {
  "guoqi/moonbit-c3d/lib" @c3d,
}
```

## 从内存读取试验

下面的函数接收完整 C3D 文件的字节，返回第一个标记点的最长连续缺失帧数。没有标记点时返回 `None`。

```moonbit
fn first_marker_gap(data : Bytes) -> Int32? raise @c3d.C3dError {
  let reader = @c3d.Reader::new(data)
  if reader.layout().point_count == 0 {
    return None
  }
  Some(@c3d.analyze(reader).markers[0].longest_missing_run)
}
```

## 选择读取方式

- **查看文件结构**　`@c3d.inspect_json(reader)` 返回编码、采样率、通道和事件，打开文件时已核对数据区长度。
- **按需读取**　`reader.frame(0)` 读取第一帧，`reader.next()` 和 `reader.read_batch(32)` 从当前游标继续读取。帧索引从 0 开始，文件帧号见 `Frame.number`。
- **检查与比较**　`@c3d.check(reader)` 默认扫描所有帧。`@c3d.compare(left, right)` 报告首处差异。两者都保留顺序读取位置。
- **编辑并写回**　`reader.to_document()` 解码所有帧，`document.crop(5, 15)` 选择索引 5 至 14，`@c3d.write(clip, processor=@c3d.Mips)` 将片段编码为 MIPS 字节。
- **独立参数文件**　使用 `@c3d.read_parameter_file(data)` 与 `@c3d.write_parameter_file(parameters)` 读写参数组和参数记录。

输入错误会抛出 `@c3d.C3dError`。调用 `kind()` 可取得错误类别，`message()` 给出具体原因。资源限制见 `Limits::default()`。

[安装与命令行示例](https://mooncakes.io/docs/guoqi/moonbit-c3d@0.2.4) · [完整内存示例](https://github.com/TAIminif/TAlminif/blob/v0.2.4/examples/memory/main.mbt)
