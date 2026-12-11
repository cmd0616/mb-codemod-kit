// Codemod 配置文件解析。
// 使用简化 TOML 子集：键值对、数组、段标题与 # 注释。

/// 配置项问题。
#derive(Eq)
pub struct ConfigIssue {
  line : Int
  message : String
}

/// 创建配置项问题。
pub fn ConfigIssue::new(line : Int, message : String) -> ConfigIssue {
  { line: line, message: message }
}

/// 配置项问题转文本。
pub fn ConfigIssue::to_text(self : ConfigIssue) -> String {
  "line " + self.line.to_string() + ": " + self.message
}

/// Codemod 运行配置。
pub struct CodemodConfig {
  mut ruleset : String
  mut include_patterns : Array[String]
  mut exclude_patterns : Array[String]
  mut dry_run : Bool
  mut report_format : String
  issues : Array[ConfigIssue]
}

/// 创建默认配置。
pub fn CodemodConfig::default() -> CodemodConfig {
  {
    ruleset: "api-rename",
    include_patterns: ["**/*.mbt"],
    exclude_patterns: ["_build/**", "node_modules/**"],
    dry_run: true,
    report_format: "text",
    issues: [],
  }
}

/// 判断配置是否存在解析问题。
pub fn CodemodConfig::has_issues(self : CodemodConfig) -> Bool {
  self.issues.length() > 0
}

/// 生成配置摘要文本。
pub fn CodemodConfig::summary(self : CodemodConfig) -> String {
  "ruleset=" + self.ruleset +
  " dry_run=" + self.dry_run.to_string() +
  " include=" + self.include_patterns.length().to_string() +
  " exclude=" + self.exclude_patterns.length().to_string() +
  " format=" + self.report_format
}

/// 判断路径是否应被处理。
pub fn CodemodConfig::accepts(self : CodemodConfig, path : String) -> Bool {
  matches_any(self.include_patterns, path) && !matches_any(self.exclude_patterns, path)
}

/// 按配置筛选路径。
pub fn CodemodConfig::select(self : CodemodConfig, paths : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for path in paths {
    if self.accepts(path) {
      result.push(path)
    }
  }
  result
}

/// 配置文本按行拆分。
fn split_lines(text : String) -> Array[String] {
  let result : Array[String] = []
  let chars = text.to_array()
  let mut start = 0
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\n' {
      result.push(String::from_array(chars[start:i]))
      start = i + 1
    }
    i += 1
  }
  result.push(String::from_array(chars[start:chars.length()]))
  result
}

/// 去掉行首尾空白。
fn trim_line(line : String) -> String {
  let chars = line.to_array()
  let mut start = 0
  let mut end = chars.length()
  while start < end && is_blank(chars[start]) {
    start += 1
  }
  while end > start && is_blank(chars[end - 1]) {
    end -= 1
  }
  String::from_array(chars[start:end])
}

/// 判断字符是否为空白（不含换行）。
fn is_blank(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r'
}

/// 去掉字符串两端引号。
fn unquote(value : String) -> String {
  let t = trim_line(value)
  let chars = t.to_array()
  if chars.length() >= 2 && chars[0] == '"' && chars[chars.length() - 1] == '"' {
    String::from_array(chars[1:chars.length() - 1])
  } else {
    t
  }
}

/// 按逗号拆分数组内容。
fn split_commas(text : String) -> Array[String] {
  let result : Array[String] = []
  let chars = text.to_array()
  let mut start = 0
  let mut i = 0
  while i < chars.length() {
    if chars[i] == ',' {
      result.push(String::from_array(chars[start:i]))
      start = i + 1
    }
    i += 1
  }
  result.push(String::from_array(chars[start:chars.length()]))
  result
}

/// 解析字符串数组值。
fn parse_array(value : String) -> Array[String]? {
  let t = trim_line(value)
  let chars = t.to_array()
  if chars.length() < 2 || chars[0] != '[' || chars[chars.length() - 1] != ']' {
    return None
  }
  let inner = String::from_array(chars[1:chars.length() - 1])
  let parts = split_commas(inner)
  let result : Array[String] = []
  for part in parts {
    let item = unquote(part)
    if item.length() > 0 {
      result.push(item)
    }
  }
  Some(result)
}

/// 解析布尔值。
fn parse_bool(value : String) -> Bool? {
  let t = trim_line(value)
  if t == "true" {
    Some(true)
  } else if t == "false" {
    Some(false)
  } else {
    None
  }
}

/// 查找等号位置。
fn find_equal(text : String) -> Int {
  let chars = text.to_array()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '=' {
      return i
    }
    i += 1
  }
  -1
}

/// 解析配置文本。
pub fn parse_config(text : String) -> CodemodConfig {
  let config = CodemodConfig::default()
  let lines = split_lines(text)
  let mut section = ""
  let mut number = 0
  for raw in lines {
    number += 1
    let line = trim_line(raw)
    if line.length() == 0 {
      continue
    }
    let chars = line.to_array()
    if chars[0] == '#' {
      continue
    } else if chars[0] == '[' && chars[chars.length() - 1] == ']' {
      section = String::from_array(chars[1:chars.length() - 1])
      continue
    }
    let eq = find_equal(line)
    if eq < 0 {
      config.issues.push(ConfigIssue::new(number, "missing '='"))
      continue
    }
    let key = trim_line(String::from_array(chars[0:eq]))
    let value = trim_line(String::from_array(chars[eq + 1:chars.length()]))
    if section == "report" {
      if key == "format" {
        config.report_format = unquote(value)
      } else {
        config.issues.push(ConfigIssue::new(number, "unknown report key: " + key))
      }
    } else if section == "" {
      match key {
        "ruleset" => config.ruleset = unquote(value)
        "include" => {
          match parse_array(value) {
            Some(items) => config.include_patterns = items
            None => config.issues.push(ConfigIssue::new(number, "invalid include array"))
          }
        }
        "exclude" => {
          match parse_array(value) {
            Some(items) => config.exclude_patterns = items
            None => config.issues.push(ConfigIssue::new(number, "invalid exclude array"))
          }
        }
        "dry_run" => {
          match parse_bool(value) {
            Some(flag) => config.dry_run = flag
            None => config.issues.push(ConfigIssue::new(number, "invalid dry_run value"))
          }
        }
        _ => config.issues.push(ConfigIssue::new(number, "unknown key: " + key))
      }
    } else {
      config.issues.push(ConfigIssue::new(number, "unknown section: " + section))
    }
  }
  validate_config(config)
}

/// 校验配置语义。
pub fn validate_config(config : CodemodConfig) -> CodemodConfig {
  if config.ruleset.length() == 0 {
    config.issues.push(ConfigIssue::new(0, "ruleset is empty"))
  }
  if config.include_patterns.length() == 0 {
    config.issues.push(ConfigIssue::new(0, "include patterns are empty"))
  }
  if config.report_format.length() == 0 {
    config.issues.push(ConfigIssue::new(0, "report format is empty"))
  }
  config
}

/// 将配置问题列表渲染为文本。
pub fn render_config_issues(config : CodemodConfig) -> String {
  let mut text = ""
  for issue in config.issues {
    if text.length() > 0 {
      text = text + "\n"
    }
    text = text + issue.to_text()
  }
  text
}

/// 生成默认配置文本，便于项目初始化。
pub fn default_config_text() -> String {
  "ruleset = \"api-rename\"\n" +
  "dry_run = true\n" +
  "include = [\"**/*.mbt\"]\n" +
  "exclude = [\"_build/**\"]\n" +
  "\n[report]\n" +
  "format = \"text\"\n"
}
