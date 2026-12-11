// 差异报告生成。

/// 单条差异记录。
#derive(Eq)
pub struct DiffEntry {
  file : String
  rule : String
  line : Int
  column : Int
  before : String
  after : String
}

/// 创建差异记录。
pub fn DiffEntry::new(file : String, rule : String, line : Int, column : Int, before : String, after : String) -> DiffEntry {
  { file: file, rule: rule, line: line, column: column, before: before, after: after }
}

/// 差异记录转文本。
pub fn DiffEntry::to_text(self : DiffEntry) -> String {
  self.file + ":" + self.line.to_string() + ":" + self.column.to_string() + " [" + self.rule + "]\n- " + self.before + "\n+ " + self.after
}

/// 渲染差异列表。
pub fn render_diff(entries : Array[DiffEntry]) -> String {
  let mut result = ""
  for entry in entries {
    if result.length() > 0 {
      result = result + "\n\n"
    }
    result = result + entry.to_text()
  }
  result
}

/// 生成统一头部。
pub fn diff_header(ruleset_name : String, file_count : Int, change_count : Int) -> String {
  "Codemod: " + ruleset_name + "\nFiles: " + file_count.to_string() + "\nChanges: " + change_count.to_string()
}

/// 生成空差异说明。
pub fn empty_diff_text() -> String {
  "No changes."
}

/// 统计差异中的唯一文件数。
pub fn unique_file_count(entries : Array[DiffEntry]) -> Int {
  let files : Array[String] = []
  for entry in entries {
    let mut exists = false
    for file in files {
      if file == entry.file {
        exists = true
      }
    }
    if !exists {
      files.push(entry.file)
    }
  }
  files.length()
}

/// 按规则过滤差异。
pub fn filter_diff_by_rule(entries : Array[DiffEntry], rule : String) -> Array[DiffEntry] {
  let result : Array[DiffEntry] = []
  for entry in entries {
    if entry.rule == rule {
      result.push(entry)
    }
  }
  result
}

/// 按文件过滤差异。
pub fn filter_diff_by_file(entries : Array[DiffEntry], file : String) -> Array[DiffEntry] {
  let result : Array[DiffEntry] = []
  for entry in entries {
    if entry.file == file {
      result.push(entry)
    }
  }
  result
}

/// 将编辑记录转为差异记录。
pub fn diff_from_edit(edit : SourceEdit) -> DiffEntry {
  DiffEntry::new(edit.file, edit.rule, edit.line, edit.column, edit.before, edit.after)
}
