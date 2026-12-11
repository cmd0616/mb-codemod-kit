// 源文件与编辑记录模型。

/// 源文件。
#derive(Eq)
pub struct SourceFile {
  path : String
  content : String
}

/// 创建源文件。
pub fn SourceFile::new(path : String, content : String) -> SourceFile {
  { path: path, content: content }
}

/// 计算源码行数。
pub fn SourceFile::line_count(self : SourceFile) -> Int {
  line_starts(self.content).length()
}

/// 取指定行文本，行号从 1 开始。
pub fn SourceFile::line(self : SourceFile, number : Int) -> String {
  let starts = line_starts(self.content)
  if number < 1 || number > starts.length() {
    return ""
  }
  let start = starts[number - 1]
  let end = if number < starts.length() { starts[number] } else { self.content.length() }
  slice_string(self.content, start, end)
}

/// 判断源文件是否为空。
pub fn SourceFile::is_empty(self : SourceFile) -> Bool {
  self.content.length() == 0
}

/// 单条编辑记录。
#derive(Eq)
pub struct SourceEdit {
  file : String
  rule : String
  line : Int
  column : Int
  before : String
  after : String
}

/// 创建编辑记录。
pub fn SourceEdit::new(file : String, rule : String, line : Int, column : Int, before : String, after : String) -> SourceEdit {
  { file: file, rule: rule, line: line, column: column, before: before, after: after }
}

/// 编辑摘要。
pub fn SourceEdit::summary(self : SourceEdit) -> String {
  self.file + ":" + self.line.to_string() + ":" + self.column.to_string() + " [" + self.rule + "] " + self.before + " -> " + self.after
}

/// 统计编辑列表中指定规则的数量。
pub fn count_edits_by_rule(edits : Array[SourceEdit], rule : String) -> Int {
  let mut count = 0
  for edit in edits {
    if edit.rule == rule {
      count += 1
    }
  }
  count
}

/// 统计指定文件的编辑数量。
pub fn count_edits_by_file(edits : Array[SourceEdit], file : String) -> Int {
  let mut count = 0
  for edit in edits {
    if edit.file == file {
      count += 1
    }
  }
  count
}

/// 计算所有行的起始字符偏移。
pub fn line_starts(text : String) -> Array[Int] {
  let result : Array[Int] = [0]
  let chars = text.to_array()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\n' {
      result.push(i + 1)
    }
    i += 1
  }
  result
}

/// 根据字符偏移计算行列。
pub fn line_column(text : String, offset : Int) -> (Int, Int) {
  let starts = line_starts(text)
  let mut line = 1
  let mut i = 0
  while i < starts.length() {
    if starts[i] <= offset {
      line = i + 1
    } else {
      i = starts.length()
    }
    i += 1
  }
  let column = offset - starts[line - 1] + 1
  (line, column)
}

/// 字符串切片。
pub fn slice_string(text : String, start : Int, end : Int) -> String {
  let chars = text.to_array()
  let mut lo = start
  let mut hi = end
  if lo < 0 {
    lo = 0
  }
  if hi > chars.length() {
    hi = chars.length()
  }
  if lo >= hi {
    return ""
  }
  String::from_array(chars[lo:hi])
}

/// 替换指定范围。
pub fn replace_range(text : String, start : Int, end : Int, replacement : String) -> String {
  slice_string(text, 0, start) + replacement + slice_string(text, end, text.length())
}

/// 判断字符是否为字母数字或下划线。
pub fn is_ident_char(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_'
}

/// 统计字符串中某个子串出现次数。
pub fn count_occurrences(text : String, pattern : String) -> Int {
  if pattern.length() == 0 {
    return 0
  }
  let mut count = 0
  let mut pos = 0
  let mut done = false
  while !done {
    let found = find_from(text, pattern, pos)
    if found < 0 {
      done = true
    } else {
      count += 1
      pos = found + pattern.length()
    }
  }
  count
}

/// 从指定位置查找子串。
pub fn find_from(text : String, pattern : String, from : Int) -> Int {
  if pattern.length() == 0 || from < 0 || from > text.length() {
    return -1
  }
  let chars = text.to_array()
  let pat = pattern.to_array()
  let mut i = from
  while i + pat.length() <= chars.length() {
    let mut ok = true
    let mut j = 0
    while j < pat.length() {
      if chars[i + j] != pat[j] {
        ok = false
        j = pat.length()
      }
      j += 1
    }
    if ok {
      return i
    }
    i += 1
  }
  -1
}
