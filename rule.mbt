// Codemod 规则模型。

/// 规则匹配方式。
#derive(Eq)
pub enum RuleKind {
  Literal
  Word
}

/// 构造字面量规则类型。
pub fn RuleKind::literal() -> RuleKind {
  Literal
}

/// 构造整词规则类型。
pub fn RuleKind::word() -> RuleKind {
  Word
}

/// 将规则类型转换为文本。
pub fn RuleKind::to_text(self : RuleKind) -> String {
  match self {
    Literal => "literal"
    Word => "word"
  }
}

/// 一条源码改写规则。
#derive(Eq)
pub struct Rule {
  name : String
  pattern : String
  replacement : String
  kind : RuleKind
  enabled : Bool
  priority : Int
}

/// 创建字面量规则。
pub fn Rule::literal(name : String, pattern : String, replacement : String) -> Rule {
  { name: name, pattern: pattern, replacement: replacement, kind: Literal, enabled: true, priority: 100 }
}

/// 创建整词规则。
pub fn Rule::word(name : String, pattern : String, replacement : String) -> Rule {
  { name: name, pattern: pattern, replacement: replacement, kind: Word, enabled: true, priority: 100 }
}

/// 设置规则优先级。
pub fn Rule::with_priority(self : Rule, priority : Int) -> Rule {
  { name: self.name, pattern: self.pattern, replacement: self.replacement, kind: self.kind, enabled: self.enabled, priority: priority }
}

/// 禁用规则。
pub fn Rule::disabled(self : Rule) -> Rule {
  { name: self.name, pattern: self.pattern, replacement: self.replacement, kind: self.kind, enabled: false, priority: self.priority }
}

/// 启用规则。
pub fn Rule::enabled(self : Rule) -> Rule {
  { name: self.name, pattern: self.pattern, replacement: self.replacement, kind: self.kind, enabled: true, priority: self.priority }
}

/// 判断规则是否为空模式。
pub fn Rule::has_empty_pattern(self : Rule) -> Bool {
  self.pattern.length() == 0
}

/// 判断规则是否为空替换。
pub fn Rule::has_empty_replacement(self : Rule) -> Bool {
  self.replacement.length() == 0
}

/// 规则摘要文本。
pub fn Rule::summary(self : Rule) -> String {
  self.name + " [" + self.kind.to_text() + "] " + self.pattern + " -> " + self.replacement
}

/// 规则包。
pub struct RuleSet {
  name : String
  version : String
  rules : Array[Rule]
}

/// 创建规则包。
pub fn RuleSet::new(name : String, version : String) -> RuleSet {
  { name: name, version: version, rules: [] }
}

/// 添加规则。
pub fn RuleSet::add(self : RuleSet, rule : Rule) -> Unit {
  self.rules.push(rule)
}

/// 规则数量。
pub fn RuleSet::len(self : RuleSet) -> Int {
  self.rules.length()
}

/// 获取规则。
pub fn RuleSet::at(self : RuleSet, index : Int) -> Rule {
  self.rules[index]
}

/// 按名称查找规则。
pub fn RuleSet::find(self : RuleSet, name : String) -> Rule? {
  let mut i = 0
  while i < self.rules.length() {
    let rule = self.rules[i]
    if rule.name == name {
      return Some(rule)
    }
    i += 1
  }
  None
}

/// 启用规则包中所有规则。
pub fn RuleSet::enable_all(self : RuleSet) -> Unit {
  let mut i = 0
  while i < self.rules.length() {
    let rule = self.rules[i]
    self.rules[i] = rule.enabled()
    i += 1
  }
}

/// 禁用规则包中所有规则。
pub fn RuleSet::disable_all(self : RuleSet) -> Unit {
  let mut i = 0
  while i < self.rules.length() {
    let rule = self.rules[i]
    self.rules[i] = rule.disabled()
    i += 1
  }
}

/// 收集启用规则。
pub fn RuleSet::enabled_rules(self : RuleSet) -> Array[Rule] {
  let result : Array[Rule] = []
  for rule in self.rules {
    if rule.enabled {
      result.push(rule)
    }
  }
  result
}

/// 规则问题。
pub struct RuleIssue {
  rule : String
  message : String
}

/// 创建规则问题。
pub fn RuleIssue::new(rule : String, message : String) -> RuleIssue {
  { rule: rule, message: message }
}

/// 校验规则包。
pub fn validate_ruleset(ruleset : RuleSet) -> Array[RuleIssue] {
  let issues : Array[RuleIssue] = []
  let seen : Array[String] = []
  for rule in ruleset.rules {
    if rule.name.length() == 0 {
      issues.push(RuleIssue::new("<anonymous>", "rule name is empty"))
    }
    if rule.has_empty_pattern() {
      issues.push(RuleIssue::new(rule.name, "pattern is empty"))
    }
    if rule.pattern == rule.replacement {
      issues.push(RuleIssue::new(rule.name, "pattern equals replacement"))
    }
    let mut duplicate = false
    for name in seen {
      if name == rule.name {
        duplicate = true
      }
    }
    if duplicate {
      issues.push(RuleIssue::new(rule.name, "duplicate rule name"))
    } else {
      seen.push(rule.name)
    }
  }
  issues
}
