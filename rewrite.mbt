// 改写执行：把匹配结果转成新的源码字符串。

/// 替换所有字面量出现（仅代码区，跳过注释与字符串）。
pub fn replace_literal(text : String, pattern : String, replacement : String) -> String {
  let hits = find_literal_hits(text, pattern)
  if hits.length() == 0 {
    return text
  }
  let mut result = ""
  let mut cursor = 0
  for hit in hits {
    result = result + slice_string(text, cursor, hit.start) + replacement
    cursor = hit.end
  }
  result + slice_string(text, cursor, text.length())
}

/// 按被批准的位置替换，跳过乱序与重叠命中，避免破坏原文。
fn replace_at_safe(text : String, replacement : String, allowed : Array[MatchHit]) -> String {
  if allowed.length() == 0 {
    return text
  }
  let sorted = sort_hits(allowed)
  let mut result = ""
  let mut cursor = 0
  for hit in sorted {
    if hit.start < cursor || hit.end <= hit.start {
      continue
    }
    result = result + slice_string(text, cursor, hit.start) + replacement
    cursor = hit.end
  }
  result + slice_string(text, cursor, char_length(text))
}

/// 按命中位置升序排序。
fn sort_hits(hits : Array[MatchHit]) -> Array[MatchHit] {
  let result : Array[MatchHit] = []
  for hit in hits {
    result.push(hit)
  }
  let n = result.length()
  let mut i = 0
  while i < n {
    let mut min = i
    let mut j = i + 1
    while j < n {
      if result[j].start < result[min].start {
        min = j
      }
      j += 1
    }
    if min != i {
      let tmp = result[i]
      result[i] = result[min]
      result[min] = tmp
    }
    i += 1
  }
  result
}

/// 按被批准的位置替换字面量，用于逐处审阅。
pub fn replace_literal_at(text : String, replacement : String, allowed : Array[MatchHit]) -> String {
  replace_at_safe(text, replacement, allowed)
}

/// 按被批准的位置替换整词，用于逐处审阅。
pub fn replace_word_at(text : String, replacement : String, allowed : Array[MatchHit]) -> String {
  replace_at_safe(text, replacement, allowed)
}

/// 替换整词出现。
pub fn replace_word(text : String, word : String, replacement : String) -> String {
  let hits = find_word_hits(text, word)
  if hits.length() == 0 {
    return text
  }
  let mut result = ""
  let mut cursor = 0
  for hit in hits {
    result = result + slice_string(text, cursor, hit.start) + replacement
    cursor = hit.end
  }
  result + slice_string(text, cursor, text.length())
}

/// 根据规则执行替换。
pub fn rewrite_once(text : String, rule : Rule) -> String {
  match rule.kind {
    Literal => replace_literal(text, rule.pattern, rule.replacement)
    Word => replace_word(text, rule.pattern, rule.replacement)
  }
}

/// 按优先级对规则做选择排序。
pub fn sort_rules(rules : Array[Rule]) -> Array[Rule] {
  let result : Array[Rule] = []
  for rule in rules {
    result.push(rule)
  }
  let n = result.length()
  let mut i = 0
  while i < n {
    let mut min = i
    let mut j = i + 1
    while j < n {
      if result[j].priority < result[min].priority {
        min = j
      }
      j += 1
    }
    if min != i {
      let tmp = result[i]
      result[i] = result[min]
      result[min] = tmp
    }
    i += 1
  }
  result
}

/// 按规则包改写源码。
pub fn rewrite_with_rules(text : String, rules : Array[Rule]) -> String {
  let ordered = sort_rules(rules)
  let mut result = text
  for rule in ordered {
    if rule.enabled && !rule.has_empty_pattern() {
      result = rewrite_once(result, rule)
    }
  }
  result
}

/// 判断改写是否改变文本。
pub fn rewrite_changed(before : String, after : String) -> Bool {
  before != after
}

/// 估算文本字符数变化。
pub fn rewrite_delta(before : String, after : String) -> Int {
  after.length() - before.length()
}

/// 应用一条规则并返回是否发生变化。
pub fn apply_rule_checked(text : String, rule : Rule) -> (String, Bool) {
  let after = rewrite_once(text, rule)
  (after, rewrite_changed(text, after))
}

/// 从规则包中筛选可安全执行规则。
pub fn safe_rules(rules : Array[Rule]) -> Array[Rule] {
  let result : Array[Rule] = []
  for rule in rules {
    if rule.enabled && !rule.has_empty_pattern() && rule.pattern != rule.replacement {
      result.push(rule)
    }
  }
  result
}

/// 生成规则应用顺序文本。
pub fn rule_order_text(rules : Array[Rule]) -> String {
  let ordered = sort_rules(rules)
  let mut result = ""
  let mut i = 0
  while i < ordered.length() {
    if i > 0 {
      result = result + " -> "
    }
    result = result + ordered[i].name
    i += 1
  }
  result
}
