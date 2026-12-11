// 迁移计划：在实际写回之前生成可审阅的执行计划。

/// 单文件计划条目。
#derive(Eq)
pub struct PlanEntry {
  path : String
  ruleset : String
  estimated_edits : Int
  selected : Bool
}

/// 创建计划条目。
pub fn PlanEntry::new(path : String, ruleset : String, edits : Int, selected : Bool) -> PlanEntry {
  { path: path, ruleset: ruleset, estimated_edits: edits, selected: selected }
}

/// 计划条目转文本。
pub fn PlanEntry::to_text(self : PlanEntry) -> String {
  let flag = if self.selected { "run" } else { "skip" }
  self.path + " [" + flag + "] edits=" + self.estimated_edits.to_string() + " (" + self.ruleset + ")"
}

/// 迁移计划。
pub struct MigrationPlan {
  name : String
  dry_run : Bool
  entries : Array[PlanEdit]
}

/// 创建迁移计划。
pub fn MigrationPlan::new(name : String, dry_run : Bool) -> MigrationPlan {
  { name: name, dry_run: dry_run, entries: [] }
}

/// 渲染迁移计划。
pub fn MigrationPlan::to_text(self : MigrationPlan) -> String {
  render_plan(self.name, self.entries, self.dry_run)
}

/// 迁移计划中的文件编辑项。
#derive(Eq)
pub struct PlanEdit {
  file : String
  rule : String
  line : Int
  column : Int
  before : String
  after : String
}

/// 创建编辑项。
pub fn PlanEdit::new(file : String, rule : String, line : Int, column : Int, before : String, after : String) -> PlanEdit {
  { file: file, rule: rule, line: line, column: column, before: before, after: after }
}

/// 编辑项转文本。
pub fn PlanEdit::to_text(self : PlanEdit) -> String {
  self.file + ":" + self.line.to_string() + ":" + self.column.to_string() +
  " [" + self.rule + "] " + self.before + " -> " + self.after
}

/// 规则使用统计。
pub struct RuleUsage {
  name : String
  count : Int
}

/// 创建规则使用统计。
pub fn RuleUsage::new(name : String, count : Int) -> RuleUsage {
  { name: name, count: count }
}

/// 统计计划中每个规则的使用次数。
pub fn count_rule_usage(edits : Array[PlanEdit]) -> Array[RuleUsage] {
  let result : Array[RuleUsage] = []
  for edit in edits {
    let mut found = -1
    let mut i = 0
    while i < result.length() {
      if result[i].name == edit.rule {
        found = i
      }
      i += 1
    }
    if found < 0 {
      result.push(RuleUsage::new(edit.rule, 1))
    } else {
      let usage = result[found]
      result[found] = RuleUsage::new(usage.name, usage.count + 1)
    }
  }
  result
}

/// 统计计划中的文件数量。
pub fn plan_file_count(edits : Array[PlanEdit]) -> Int {
  let files : Array[String] = []
  for edit in edits {
    let mut exists = false
    for file in files {
      if file == edit.file {
        exists = true
      }
    }
    if !exists {
      files.push(edit.file)
    }
  }
  files.length()
}

/// 生成计划摘要。
pub fn plan_summary(ruleset_name : String, edits : Array[PlanEdit], dry_run : Bool) -> String {
  let mode = if dry_run { "dry-run" } else { "apply" }
  "Migration plan: " + ruleset_name +
  "\nMode: " + mode +
  "\nFiles: " + plan_file_count(edits).to_string() +
  "\nEdits: " + edits.length().to_string()
}

/// 渲染完整计划。
pub fn render_plan(ruleset_name : String, edits : Array[PlanEdit], dry_run : Bool) -> String {
  let mut text = plan_summary(ruleset_name, edits, dry_run)
  let usages = count_rule_usage(edits)
  if usages.length() > 0 {
    text = text + "\nRules:"
    for usage in usages {
      text = text + "\n  " + usage.name + " x" + usage.count.to_string()
    }
  }
  text = text + "\n\nEdits:\n"
  for edit in edits {
    text = text + "- " + edit.to_text() + "\n"
  }
  text
}

/// 判断计划是否为空。
pub fn plan_is_empty(edits : Array[PlanEdit]) -> Bool {
  edits.length() == 0
}

/// 从源文件与执行结果构建计划编辑。
pub fn plan_edits_from_result(file : SourceFile, result : EngineResult) -> Array[PlanEdit] {
  let edits : Array[PlanEdit] = []
  for diff in result.diffs {
    edits.push(PlanEdit::new(file.path, diff.rule, diff.line, diff.column, diff.before, diff.after))
  }
  edits
}
