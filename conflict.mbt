// 规则冲突检测：发现规则包内部的模式重叠与循环改写风险。

/// 冲突类型。
#derive(Eq)
pub enum ConflictKind {
  SamePattern
  OverlappingPattern
  ReversePattern
  ChainRisk
}

/// 构造同模式冲突。
pub fn ConflictKind::same_pattern() -> ConflictKind {
  SamePattern
}

/// 构造重叠模式冲突。
pub fn ConflictKind::overlapping() -> ConflictKind {
  OverlappingPattern
}

/// 构造反向模式冲突。
pub fn ConflictKind::reverse() -> ConflictKind {
  ReversePattern
}

/// 构造链式改写风险。
pub fn ConflictKind::chain_risk() -> ConflictKind {
  ChainRisk
}

/// 冲突类型转文本。
pub fn ConflictKind::to_text(self : ConflictKind) -> String {
  match self {
    SamePattern => "same-pattern"
    OverlappingPattern => "overlapping-pattern"
    ReversePattern => "reverse-pattern"
    ChainRisk => "chain-risk"
  }
}

/// 一条规则冲突。
#derive(Eq)
pub struct RuleConflict {
  left : String
  right : String
  kind : ConflictKind
  detail : String
}

/// 创建规则冲突。
pub fn RuleConflict::new(left : String, right : String, kind : ConflictKind, detail : String) -> RuleConflict {
  { left: left, right: right, kind: kind, detail: detail }
}

/// 规则冲突转文本。
pub fn RuleConflict::to_text(self : RuleConflict) -> String {
  self.left + " <-> " + self.right + " [" + self.kind.to_text() + "] " + self.detail
}

/// 检测两条规则之间的冲突。
pub fn check_rule_pair(left : Rule, right : Rule) -> RuleConflict? {
  if left.pattern == right.pattern {
    return Some(RuleConflict::new(left.name, right.name, SamePattern, "identical pattern"))
  }
  if left.pattern == right.replacement && right.pattern == left.replacement {
    return Some(RuleConflict::new(left.name, right.name, ReversePattern, "rules may rewrite back and forth"))
  }
  if left.pattern.contains(right.pattern) {
    return Some(RuleConflict::new(left.name, right.name, OverlappingPattern, "left pattern contains right pattern"))
  }
  if right.pattern.contains(left.pattern) {
    return Some(RuleConflict::new(left.name, right.name, OverlappingPattern, "right pattern contains left pattern"))
  }
  if left.replacement.contains(right.pattern) || right.replacement.contains(left.pattern) {
    return Some(RuleConflict::new(left.name, right.name, ChainRisk, "replacement may trigger another rule"))
  }
  None
}

/// 检测规则包内全部冲突。
pub fn detect_conflicts(ruleset : RuleSet) -> Array[RuleConflict] {
  let conflicts : Array[RuleConflict] = []
  let rules = ruleset.enabled_rules()
  let mut i = 0
  while i < rules.length() {
    let mut j = i + 1
    while j < rules.length() {
      match check_rule_pair(rules[i], rules[j]) {
        Some(conflict) => conflicts.push(conflict)
        None => ()
      }
      j += 1
    }
    i += 1
  }
  conflicts
}

/// 统计指定冲突类型的数量。
pub fn count_conflicts_by_kind(conflicts : Array[RuleConflict], kind : ConflictKind) -> Int {
  let mut count = 0
  for conflict in conflicts {
    if conflict.kind == kind {
      count += 1
    }
  }
  count
}

/// 判断规则包是否存在严重冲突。
pub fn has_severe_conflicts(ruleset : RuleSet) -> Bool {
  let conflicts = detect_conflicts(ruleset)
  count_conflicts_by_kind(conflicts, SamePattern) > 0 ||
  count_conflicts_by_kind(conflicts, ReversePattern) > 0
}

/// 渲染冲突报告。
pub fn render_conflicts(conflicts : Array[RuleConflict]) -> String {
  if conflicts.length() == 0 {
    return "No rule conflicts."
  }
  let mut text = "Rule conflicts: " + conflicts.length().to_string() + "\n"
  for conflict in conflicts {
    text = text + "- " + conflict.to_text() + "\n"
  }
  text
}

/// 生成冲突检查摘要。
pub fn conflict_summary(ruleset_name : String, conflicts : Array[RuleConflict]) -> String {
  ruleset_name + ": " + conflicts.length().to_string() + " conflict(s)"
}
