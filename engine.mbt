// 改写引擎：组合规则、匹配、改写与差异报告。

/// 引擎执行结果。
pub struct EngineResult {
  ruleset : String
  original : String
  mut rewritten : String
  edits : Array[SourceEdit]
  diffs : Array[DiffEntry]
  issues : Array[RuleIssue]
}

/// 创建空执行结果。
pub fn EngineResult::new(ruleset : String, original : String) -> EngineResult {
  { ruleset: ruleset, original: original, rewritten: original, edits: [], diffs: [], issues: [] }
}

/// 判断是否发生变化。
pub fn EngineResult::changed(self : EngineResult) -> Bool {
  self.original != self.rewritten
}

/// 统计修改数量。
pub fn EngineResult::change_count(self : EngineResult) -> Int {
  self.edits.length()
}

/// 判断是否有规则问题。
pub fn EngineResult::has_issues(self : EngineResult) -> Bool {
  self.issues.length() > 0
}

/// 对单个文件执行规则包。
pub fn run_codemod(file : SourceFile, ruleset : RuleSet) -> EngineResult {
  let result = EngineResult::new(ruleset.name, file.content)
  let issues = validate_ruleset(ruleset)
  for issue in issues {
    result.issues.push(issue)
  }
  let rules = safe_rules(ruleset.enabled_rules())
  let mut current = file.content
  for rule in rules {
    let before = current
    let hits = find_rule_hits(current, rule)
    let after = rewrite_once(current, rule)
    if before != after {
      let replacement_count = hits.length()
      if replacement_count > 0 {
        let hit = hits[0]
        let edit = SourceEdit::new(file.path, rule.name, hit.line, hit.column, rule.pattern, rule.replacement)
        result.edits.push(edit)
        result.diffs.push(diff_from_edit(edit))
      } else {
        let edit = SourceEdit::new(file.path, rule.name, 1, 1, rule.pattern, rule.replacement)
        result.edits.push(edit)
        result.diffs.push(diff_from_edit(edit))
      }
      current = after
    }
  }
  result.rewritten = current
  result
}

/// 批量执行规则包。
pub fn run_codemod_many(files : Array[SourceFile], ruleset : RuleSet) -> Array[EngineResult] {
  let results : Array[EngineResult] = []
  for file in files {
    results.push(run_codemod(file, ruleset))
  }
  results
}

/// 统计批量执行中的变更文件数。
pub fn changed_file_count(results : Array[EngineResult]) -> Int {
  let mut count = 0
  for result in results {
    if result.changed() {
      count += 1
    }
  }
  count
}

/// 生成批量执行报告。
pub fn render_batch_report(results : Array[EngineResult]) -> String {
  let mut text = "Codemod batch report\n"
  text = text + "Files: " + results.length().to_string() + "\n"
  text = text + "Changed: " + changed_file_count(results).to_string() + "\n\n"
  for result in results {
    if result.changed() {
      text = text + render_diff(result.diffs) + "\n"
    }
  }
  text
}

/// 预览单文件执行结果。
pub fn preview(file : SourceFile, ruleset : RuleSet) -> String {
  let result = run_codemod(file, ruleset)
  if result.changed() {
    render_diff(result.diffs)
  } else {
    empty_diff_text()
  }
}
