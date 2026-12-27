///|
/// 以字节为输入，按索引或顺序解码帧。用 Reader::new 打开试验。
pub using @lib {type Reader}

///|
/// 包含全部帧、事件和元数据的试验。可按帧或时间裁剪、选择通道并转换存储。
pub using @lib {type Document}

///|
/// 处理器编码。写出时可指定 Processor::Intel、Processor::Dec 或 Processor::Mips。
pub using @lib {type Processor}

///|
/// 文件头中的帧号、采样率和块位置。
pub using @lib {type Header}

///|
/// 结合文件头和参数解析出的通道顺序、采样率、帧数和时间坐标。
pub using @lib {type Layout}

///|
/// 一帧中的标记点和模拟信号。analog 的第一维为通道，第二维为帧内采样。
pub using @lib {type Frame}

///|
/// 三维坐标、残差和相机掩码。用 Marker::missing() 表示缺失点。
pub using @lib {type Marker}

///|
/// 模拟通道标签、单位、校准比例和偏移。
pub using @lib {type Channel}

///|
/// 以秒为单位的事件，包含标签、上下文和受试者等信息。
pub using @lib {type Event}

///|
/// 文件的参数组和参数记录，可按组名和字段名查询。
pub using @lib {type Parameters}

///|
/// 单个参数的存储类型、维度、载荷、说明和锁定状态。
pub using @lib {type Parameter}

///|
/// 标记点有效和缺失样本数、最长连续缺失长度以及模拟通道统计。
pub using @lib {type TrialSummary}

///|
/// 检查或比较的结果。调用 has_errors() 判断是否存在错误级诊断。
pub using @lib {type Report}

///|
/// 包含严重程度、诊断代码、数据位置和说明的单条记录。
pub using @lib {type Diagnostic}

///|
/// 诊断级别，分为 Warning 和 Error。
pub using @lib {type Severity}

///|
/// 文件大小、帧数、通道数、采样总量和文本大小等资源上限。
pub using @lib {type Limits}

///|
/// 读写和数据处理错误。用 kind() 和 message() 取得类别及原因。
pub using @lib {type C3dError}

///|
pub using @lib {
  read,
  write,
  read_parameter_file,
  write_parameter_file,
  check,
  compare,
  analyze,
  inspect_json,
  report_json,
  summary_json,
  document_json,
  import_json,
  points_csv,
  analog_csv,
  events_csv,
}
