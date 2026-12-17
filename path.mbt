// 路径规范化与 glob 模式匹配工具。
// 用于配置文件中的 include/exclude 模式匹配。

/// 将 Windows 风格反斜杠转换为正斜杠。
pub fn normalize_path(path : String) -> String {
  replace_literal_raw(path, "\\", "/")
}

/// 去掉路径开头的多余斜杠。
pub fn trim_leading_slash(path : String) -> String {
  let chars = normalize_path(path).to_array()
  let mut start = 0
  while start < chars.length() && chars[start] == '/' {
    start += 1
  }
  String::from_array(chars[start:chars.length()])
}

/// 取路径最后一段文件名。
pub fn base_name(path : String) -> String {
  let normalized = normalize_path(path)
  let chars = normalized.to_array()
  let mut last = 0
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '/' {
      last = i + 1
    }
    i += 1
  }
  String::from_array(chars[last:chars.length()])
}

/// 取路径的目录部分；无目录时返回空串。
pub fn dir_name(path : String) -> String {
  let normalized = normalize_path(path)
  let chars = normalized.to_array()
  let mut last = -1
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '/' {
      last = i
    }
    i += 1
  }
  if last < 0 {
    ""
  } else {
    String::from_array(chars[0:last])
  }
}

/// 取扩展名（不含点），无扩展名时返回空串。
pub fn extension(path : String) -> String {
  let name = base_name(path)
  let chars = name.to_array()
  let mut dot = -1
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '.' {
      dot = i
    }
    i += 1
  }
  if dot < 0 {
    ""
  } else {
    String::from_array(chars[dot + 1:chars.length()])
  }
}

/// 去掉扩展名后的文件名。
pub fn stem(path : String) -> String {
  let name = base_name(path)
  let chars = name.to_array()
  let mut dot = chars.length()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '.' {
      dot = i
    }
    i += 1
  }
  String::from_array(chars[0:dot])
}

/// 判断是否为 MoonBit 源文件。
pub fn is_mbt_file(path : String) -> Bool {
  extension(path) == "mbt"
}

/// 判断是否为 MoonBit 模块描述文件。
pub fn is_moon_mod_file(path : String) -> Bool {
  base_name(path) == "moon.mod"
}

/// 判断字符串是否以指定前缀开头。
pub fn starts_with_text(text : String, prefix : String) -> Bool {
  let t = text.to_array()
  let p = prefix.to_array()
  if p.length() > t.length() {
    return false
  }
  let mut i = 0
  while i < p.length() {
    if t[i] != p[i] {
      return false
    }
    i += 1
  }
  true
}

/// 判断字符串是否以指定后缀结尾。
pub fn ends_with_text(text : String, suffix : String) -> Bool {
  let t = text.to_array()
  let s = suffix.to_array()
  if s.length() > t.length() {
    return false
  }
  let offset = t.length() - s.length()
  let mut i = 0
  while i < s.length() {
    if t[offset + i] != s[i] {
      return false
    }
    i += 1
  }
  true
}

/// 拼接两个路径片段。
pub fn join_path(left : String, right : String) -> String {
  let l = normalize_path(left)
  let r = normalize_path(right)
  if l.length() == 0 {
    r
  } else if r.length() == 0 {
    l
  } else if ends_with_text(l, "/") {
    l + r
  } else {
    l + "/" + r
  }
}

/// 判断路径是否为子路径。
pub fn is_under_path(parent : String, child : String) -> Bool {
  let p = normalize_path(parent)
  let c = normalize_path(child)
  if p == c {
    return true
  }
  if p.length() == 0 {
    return true
  }
  starts_with_text(c, p + "/")
}

/// glob 模式匹配入口。
pub fn glob_match(pattern : String, path : String) -> Bool {
  let p = normalize_path(pattern).to_array()
  let s = trim_leading_slash(normalize_path(path)).to_array()
  glob_from(p, s, 0, 0)
}

/// 从指定位置递归执行 glob 匹配。
fn glob_from(p : Array[Char], s : Array[Char], pi : Int, si : Int) -> Bool {
  if pi == p.length() {
    return si == s.length()
  }
  if p[pi] == '*' {
    let double_star = pi + 1 < p.length() && p[pi + 1] == '*'
    if double_star {
      // `**/` 允许匹配零层目录，例如 src/**/*.mbt 匹配 src/a.mbt
      if pi + 2 < p.length() && p[pi + 2] == '/' {
        if glob_from(p, s, pi + 3, si) {
          return true
        }
      }
      let mut k = si
      while k <= s.length() {
        if glob_from(p, s, pi + 2, k) {
          return true
        }
        k += 1
      }
      false
    } else {
      let mut k = si
      while k <= s.length() {
        if k > si && s[k - 1] == '/' {
          return false
        }
        if glob_from(p, s, pi + 1, k) {
          return true
        }
        k += 1
      }
      false
    }
  } else if p[pi] == '?' {
    if si < s.length() && s[si] != '/' {
      glob_from(p, s, pi + 1, si + 1)
    } else {
      false
    }
  } else {
    if si < s.length() && p[pi] == s[si] {
      glob_from(p, s, pi + 1, si + 1)
    } else {
      false
    }
  }
}

/// 判断路径是否匹配任一模式。
pub fn matches_any(patterns : Array[String], path : String) -> Bool {
  let mut matched = false
  let mut i = 0
  while i < patterns.length() && !matched {
    if glob_match(patterns[i], path) {
      matched = true
    }
    i += 1
  }
  matched
}

/// 统计路径匹配的模式数量。
pub fn match_count(patterns : Array[String], path : String) -> Int {
  let mut count = 0
  for pattern in patterns {
    if glob_match(pattern, path) {
      count += 1
    }
  }
  count
}

/// 过滤出匹配给定模式的路径。
pub fn filter_matching(paths : Array[String], patterns : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for path in paths {
    if matches_any(patterns, path) {
      result.push(path)
    }
  }
  result
}

/// 过滤出不匹配给定模式的路径。
pub fn filter_excluding(paths : Array[String], patterns : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for path in paths {
    if !matches_any(patterns, path) {
      result.push(path)
    }
  }
  result
}
