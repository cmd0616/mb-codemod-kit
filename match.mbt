// 匹配器：负责在源码中寻找规则模式出现的位置。

/// 一次匹配结果。
#derive(Eq)
pub struct MatchHit {
  start : Int
  end : Int
  line : Int
  column : Int
  text : String
}

/// 创建匹配结果。
pub fn MatchHit::new(start : Int, end : Int, line : Int, column : Int, text : String) -> MatchHit {
  { start: start, end: end, line: line, column: column, text: text }
}

/// 匹配结果的字符长度。
pub fn MatchHit::len(self : MatchHit) -> Int {
  self.end - self.start
}

/// 查找字面量模式的所有出现位置（仅代码区，跳过注释与字符串）。
pub fn find_literal_hits(text : String, pattern : String) -> Array[MatchHit] {
  let hits : Array[MatchHit] = []
  let plen = char_length(pattern)
  if plen == 0 {
    return hits
  }
  let mask = code_mask(text)
  let mut pos = 0
  let mut done = false
  while !done {
    let found = find_from(text, pattern, pos)
    if found < 0 {
      done = true
    } else {
      let end = found + plen
      if is_code_range(mask, found, end) {
        let loc = line_column(text, found)
        hits.push(MatchHit::new(found, end, loc.0, loc.1, pattern))
      }
      pos = found + plen
    }
  }
  hits
}

/// 判断某个位置之前是否为整词边界。
fn is_left_word_boundary(chars : Array[Char], index : Int) -> Bool {
  if index <= 0 {
    return true
  }
  !is_ident_char(chars[index - 1])
}

/// 判断某个位置之后是否为整词边界。
fn is_right_word_boundary(chars : Array[Char], index : Int) -> Bool {
  if index >= chars.length() {
    return true
  }
  !is_ident_char(chars[index])
}

/// 查找整词模式的所有出现位置。
pub fn find_word_hits(text : String, word : String) -> Array[MatchHit] {
  let hits : Array[MatchHit] = []
  if word.length() == 0 {
    return hits
  }
  if word.to_array().length() == 0 {
    return hits
  }
  let chars = text.to_array()
  let mask = code_mask(text)
  let wlen = char_length(word)
  let mut pos = 0
  let mut done = false
  while !done {
    let found = find_from(text, word, pos)
    if found < 0 {
      done = true
    } else {
      let end = found + wlen
      if is_code_range(mask, found, end) &&
         is_left_word_boundary(chars, found) && is_right_word_boundary(chars, end) {
        let loc = line_column(text, found)
        hits.push(MatchHit::new(found, end, loc.0, loc.1, word))
      }
      pos = found + wlen
    }
  }
  hits
}

/// 按规则类型选择匹配器。
pub fn find_rule_hits(text : String, rule : Rule) -> Array[MatchHit] {
  match rule.kind {
    Literal => find_literal_hits(text, rule.pattern)
    Word => find_word_hits(text, rule.pattern)
  }
}

/// 统计命中数量。
pub fn count_hits(hits : Array[MatchHit]) -> Int {
  hits.length()
}

/// 取第一个命中。
pub fn first_hit(hits : Array[MatchHit]) -> MatchHit? {
  if hits.length() == 0 {
    None
  } else {
    Some(hits[0])
  }
}

/// 判断是否存在多行命中。
pub fn has_multiline_hit(_text : String, hits : Array[MatchHit]) -> Bool {
  let mut first_line = -1
  for hit in hits {
    if first_line < 0 {
      first_line = hit.line
    } else if hit.line != first_line {
      return true
    }
  }
  false
}

/// 命中位置转文本。
pub fn hit_location(hit : MatchHit) -> String {
  hit.line.to_string() + ":" + hit.column.to_string()
}
