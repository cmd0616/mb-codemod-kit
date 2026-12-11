// 内置规则包。

/// 创建 API 改名规则包。
pub fn api_rename_ruleset() -> RuleSet {
  let set = RuleSet::new("api-rename", "0.1.0")
  set.add(Rule::word("old_api_to_new_api", "old_api", "new_api"))
  set.add(Rule::word("legacy_parse_to_parse_source", "legacy_parse", "parse_source"))
  set.add(Rule::word("run_old_to_run", "run_old", "run"))
  set
}

/// 创建模块迁移规则包。
pub fn module_path_ruleset() -> RuleSet {
  let set = RuleSet::new("module-path", "0.1.0")
  set.add(Rule::literal("mylib_v1_to_root", "@mylib.v1.", "@mylib."))
  set.add(Rule::literal("old_core_to_core", "@old_core.", "@core."))
  set.add(Rule::literal("legacy_utils_to_utils", "legacy_utils", "utils"))
  set
}

/// 创建语法迁移规则包。
pub fn syntax_ruleset() -> RuleSet {
  let set = RuleSet::new("syntax-upgrade", "0.1.0")
  set.add(Rule::word("var_to_let_mut", "var", "let mut").with_priority(10))
  set.add(Rule::word("func_to_fn", "func", "fn").with_priority(20))
  set.add(Rule::word("println_debug_to_log", "println_debug", "log_info").with_priority(30))
  set
}

/// 获取全部内置规则包。
pub fn builtin_rulesets() -> Array[RuleSet] {
  [api_rename_ruleset(), module_path_ruleset(), syntax_ruleset()]
}

/// 按名称查找内置规则包。
pub fn find_builtin_ruleset(name : String) -> RuleSet? {
  let sets = builtin_rulesets()
  for set in sets {
    if set.name == name {
      return Some(set)
    }
  }
  None
}

/// 列出全部内置规则包名称。
pub fn builtin_ruleset_names() -> Array[String] {
  let result : Array[String] = []
  for set in builtin_rulesets() {
    result.push(set.name)
  }
  result
}

/// 创建空规则包。
pub fn empty_ruleset() -> RuleSet {
  RuleSet::new("empty", "0.1.0")
}

/// 合并两个规则包。
pub fn merge_rulesets(left : RuleSet, right : RuleSet) -> RuleSet {
  let result = RuleSet::new(left.name + "+" + right.name, "0.1.0")
  for rule in left.rules {
    result.add(rule)
  }
  for rule in right.rules {
    result.add(rule)
  }
  result
}
