// 真实文件迁移层：把内存中的 codemod 引擎接到磁盘文件。
// 这是本项目与"纯字符串处理工具"的实质区别：preview 读取真实文件并生成 diff，
// apply 读取真实文件、执行规则并把结果写回原文件。

/// 从磁盘读取一个源文件。
pub async fn read_source(path : String) -> SourceFile {
  let content = @fs.read_text(path)
  SourceFile::new(path, content)
}

/// 把内容写回磁盘源文件。
pub async fn write_source(path : String, content : String) -> Unit {
  @fs.write_text(path, content)
}

/// 对一个真实文件执行规则，返回结果但不写盘。
pub async fn preview_path(path : String, ruleset : RuleSet) -> EngineResult {
  let file = read_source(path)
  run_codemod(file, ruleset)
}

/// 对一个真实文件执行规则并写回结果。
/// 返回执行结果；只有内容确实变化时才写盘。
pub async fn apply_path(path : String, ruleset : RuleSet) -> EngineResult {
  let file = read_source(path)
  let result = run_codemod(file, ruleset)
  if result.changed() {
    write_source(path, result.rewritten)
  }
  result
}

/// 预览一个目录下的所有 .mbt 文件，返回批量报告文本。
pub async fn preview_dir(dir : String, ruleset : RuleSet) -> String {
  let files = read_sources(dir)
  let results = run_codemod_many(files, ruleset)
  render_batch_report(results)
}

/// 对一个目录下的所有 .mbt 文件执行规则并写回，返回被修改的文件数。
pub async fn apply_dir(dir : String, ruleset : RuleSet) -> Int {
  let files = read_sources(dir)
  let mut changed = 0
  for file in files {
    let result = run_codemod(file, ruleset)
    if result.changed() {
      write_source(file.path, result.rewritten)
      changed += 1
    }
  }
  changed
}

/// 读取目录下所有 .mbt 文件为 SourceFile，路径为完整相对路径。
pub async fn read_sources(dir : String) -> Array[SourceFile] {
  let result : Array[SourceFile] = []
  let names = @fs.readdir(dir)
  for name in names {
    if name.has_suffix(".mbt") {
      let path = if dir.length() == 0 || dir == "." {
        name
      } else {
        dir + "/" + name
      }
      result.push(read_source(path))
    }
  }
  result
}
