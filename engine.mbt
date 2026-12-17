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

/// 逐处审阅时，判断某条规则的某个命中是否被批准。
/// 未提供审批函数时默认全部批准。
fn hit_approved(approve : ((String, Int) -> Bool)?, rule_name : String, index : Int) -> Bool {
  match approve {
    Some(f) => f(rule_name, index)
    None => true
  }
}

/// 把一批命中（升序、互不重叠）替换进文本，并返回坐标映射。
/// 新映射[i] 表示新文本第 i 个字符对应原文本的字符偏移，用于把后续规则的位置映射回原文件。
fn apply_hits_with_map(
  text : String,
  origin : Array[Int],
  hits : Array[MatchHit],
  replacement : String,
) -> (String, Array[Int]) {
  let chars = text.to_array()
  let repl = replacement.to_array()
  let out : Array[Char] = []
  let omap : Array[Int] = []
  let mut hi = 0
  let mut cursor = 0
  while cursor < chars.length() {
    if hi < hits.length() && cursor == hits[hi].start {
      let orig_at = origin[cursor]
      for ch in repl {
        out.push(ch)
        omap.push(orig_at)
      }
      cursor = hits[hi].end
      hi += 1
    } else {
      out.push(chars[cursor])
      omap.push(origin[cursor])
      cursor += 1
    }
  }
  (String::from_array(out), omap)
}

/// 对单个文件执行规则包。
pub fn run_codemod(file : SourceFile, ruleset : RuleSet) -> EngineResult {
  run_codemod_with_approval(file, ruleset, None)
}

/// 对单个文件执行规则包，并允许按 (规则名, 命中序号) 逐处批准或跳过。
/// approve 为 None 时等价于 run_codemod（全部批准）。
pub fn run_codemod_with_approval(
  file : SourceFile,
  ruleset : RuleSet,
  approve : ((String, Int) -> Bool)?,
) -> EngineResult {
  let result = EngineResult::new(ruleset.name, file.content)
  let issues = validate_ruleset(ruleset)
  for issue in issues {
    result.issues.push(issue)
  }
  let rules = sort_rules(safe_rules(ruleset.enabled_rules()))
  let mut current = file.content
  let mut origin : Array[Int] = []
  let mut oi = 0
  while oi < char_length(current) {
    origin.push(oi)
    oi += 1
  }
  for rule in rules {
    let hits = find_rule_hits(current, rule)
    let approved : Array[MatchHit] = []
    let mut index = 0
    for hit in hits {
      if hit_approved(approve, rule.name, index) {
        approved.push(hit)
      }
      index += 1
    }
    if approved.length() > 0 {
      // 位置映射回原文件坐标后再记录，确保预览行列与原始源码一致。
      for hit in approved {
        let (line, col) = line_column(file.content, origin[hit.start])
        let edit = SourceEdit::new(file.path, rule.name, line, col, rule.pattern, rule.replacement)
        result.edits.push(edit)
        result.diffs.push(diff_from_edit(edit))
      }
      let (after, new_origin) = apply_hits_with_map(current, origin, approved, rule.replacement)
      current = after
      origin = new_origin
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

/// 判断规则包对文件是否幂等：重复执行不应产生新的变化。
pub fn is_idempotent(file : SourceFile, ruleset : RuleSet) -> Bool {
  let first = run_codemod(file, ruleset)
  let second_file = SourceFile::new(file.path, first.rewritten)
  let second = run_codemod(second_file, ruleset)
  first.rewritten == second.rewritten
}

/// 生成幂等性检查报告。
pub fn idempotency_report(file : SourceFile, ruleset : RuleSet) -> String {
  let stable = is_idempotent(file, ruleset)
  let status = if stable { "stable" } else { "unstable" }
  "Idempotency: " + status + "\nRuleset: " + ruleset.name + "\nFile: " + file.path
}

/// 批量幂等性检查：返回不稳定的文件数量。
pub fn count_unstable_files(files : Array[SourceFile], ruleset : RuleSet) -> Int {
  let mut count = 0
  for file in files {
    if !is_idempotent(file, ruleset) {
      count += 1
    }
  }
  count
}
