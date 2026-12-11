// 路径、配置、计划与冲突检测模块测试。

test "路径：规范化反斜杠" {
  assert_eq(@mb-codemod-kit.normalize_path("src\\main.mbt"), "src/main.mbt")
  assert_eq(@mb-codemod-kit.normalize_path("a/b/c.mbt"), "a/b/c.mbt")
}

test "路径：取文件名与目录" {
  assert_eq(@mb-codemod-kit.base_name("src/main.mbt"), "main.mbt")
  assert_eq(@mb-codemod-kit.base_name("main.mbt"), "main.mbt")
  assert_eq(@mb-codemod-kit.dir_name("src/core/main.mbt"), "src/core")
  assert_eq(@mb-codemod-kit.dir_name("main.mbt"), "")
}

test "路径：扩展名与文件名主干" {
  assert_eq(@mb-codemod-kit.extension("src/main.mbt"), "mbt")
  assert_eq(@mb-codemod-kit.extension("README"), "")
  assert_eq(@mb-codemod-kit.stem("src/main.mbt"), "main")
  assert_eq(@mb-codemod-kit.stem("src/a.b.mbt"), "a.b")
}

test "路径：源文件类型判断" {
  assert_eq(@mb-codemod-kit.is_mbt_file("src/main.mbt"), true)
  assert_eq(@mb-codemod-kit.is_mbt_file("src/main.ts"), false)
  assert_eq(@mb-codemod-kit.is_moon_mod_file("moon.mod"), true)
}

test "路径：前后缀判断" {
  assert_eq(@mb-codemod-kit.starts_with_text("src/main.mbt", "src/"), true)
  assert_eq(@mb-codemod-kit.starts_with_text("src/main.mbt", "lib/"), false)
  assert_eq(@mb-codemod-kit.ends_with_text("src/main.mbt", ".mbt"), true)
  assert_eq(@mb-codemod-kit.ends_with_text("src/main.mbt", ".md"), false)
}

test "路径：拼接与子路径" {
  assert_eq(@mb-codemod-kit.join_path("src", "main.mbt"), "src/main.mbt")
  assert_eq(@mb-codemod-kit.join_path("src/", "main.mbt"), "src/main.mbt")
  assert_eq(@mb-codemod-kit.is_under_path("src", "src/core/main.mbt"), true)
  assert_eq(@mb-codemod-kit.is_under_path("src", "lib/main.mbt"), false)
}

test "glob：精确匹配" {
  assert_eq(@mb-codemod-kit.glob_match("main.mbt", "main.mbt"), true)
  assert_eq(@mb-codemod-kit.glob_match("main.mbt", "other.mbt"), false)
}

test "glob：单层通配" {
  assert_eq(@mb-codemod-kit.glob_match("*.mbt", "main.mbt"), true)
  assert_eq(@mb-codemod-kit.glob_match("*.mbt", "src/main.mbt"), false)
  assert_eq(@mb-codemod-kit.glob_match("src/*.mbt", "src/main.mbt"), true)
}

test "glob：递归通配" {
  assert_eq(@mb-codemod-kit.glob_match("**/*.mbt", "src/main.mbt"), true)
  assert_eq(@mb-codemod-kit.glob_match("**/*.mbt", "src/core/main.mbt"), true)
  assert_eq(@mb-codemod-kit.glob_match("src/**", "src/core/main.mbt"), true)
}

test "glob：单字符通配" {
  assert_eq(@mb-codemod-kit.glob_match("m?.mbt", "m1.mbt"), true)
  assert_eq(@mb-codemod-kit.glob_match("m?.mbt", "main.mbt"), false)
}

test "路径：批量匹配与过滤" {
  let patterns = ["src/**/*.mbt", "tests/*.mbt"]
  assert_eq(@mb-codemod-kit.matches_any(patterns, "src/core/a.mbt"), true)
  assert_eq(@mb-codemod-kit.matches_any(patterns, "docs/a.mbt"), false)
  let paths = ["src/a.mbt", "docs/a.mbt", "tests/b.mbt"]
  let selected = @mb-codemod-kit.filter_matching(paths, patterns)
  assert_eq(selected.length(), 2)
  let excluded = @mb-codemod-kit.filter_excluding(paths, patterns)
  assert_eq(excluded.length(), 1)
  assert_eq(@mb-codemod-kit.match_count(patterns, "src/a.mbt"), 1)
}

test "配置：默认值" {
  let config = @mb-codemod-kit.CodemodConfig::default()
  assert_eq(config.ruleset, "api-rename")
  assert_eq(config.dry_run, true)
  assert_eq(config.report_format, "text")
  assert_eq(config.has_issues(), false)
}

test "配置：解析完整文本" {
  let text = "ruleset = \"syntax-upgrade\"\ndry_run = false\ninclude = [\"src/**/*.mbt\"]\nexclude = [\"_build/**\"]\n\n[report]\nformat = \"json\"\n"
  let config = @mb-codemod-kit.parse_config(text)
  assert_eq(config.has_issues(), false)
  assert_eq(config.ruleset, "syntax-upgrade")
  assert_eq(config.dry_run, false)
  assert_eq(config.report_format, "json")
  assert_eq(config.include_patterns.length(), 1)
  assert_eq(config.exclude_patterns.length(), 1)
}

test "配置：注释与空行" {
  let text = "# comment\n\nruleset = \"api-rename\"\n"
  let config = @mb-codemod-kit.parse_config(text)
  assert_eq(config.has_issues(), false)
  assert_eq(config.ruleset, "api-rename")
}

test "配置：解析错误记录" {
  let text = "unknown_key = 1\ninclude = bad\n[report]\nbad = 1\n"
  let config = @mb-codemod-kit.parse_config(text)
  assert_eq(config.has_issues(), true)
  let report = @mb-codemod-kit.render_config_issues(config)
  assert_eq(report.contains("unknown key"), true)
  assert_eq(report.contains("invalid include array"), true)
}

test "配置：路径筛选" {
  let config = @mb-codemod-kit.CodemodConfig::default()
  assert_eq(config.accepts("src/main.mbt"), true)
  assert_eq(config.accepts("_build/generated.mbt"), false)
  let paths = ["src/a.mbt", "_build/a.mbt", "docs/a.md"]
  let selected = config.select(paths)
  assert_eq(selected.length(), 1)
  assert_eq(selected[0], "src/a.mbt")
}

test "配置：摘要与默认文本" {
  let config = @mb-codemod-kit.CodemodConfig::default()
  let summary = config.summary()
  assert_eq(summary.contains("ruleset=api-rename"), true)
  let text = @mb-codemod-kit.default_config_text()
  assert_eq(text.contains("dry_run = true"), true)
  let parsed = @mb-codemod-kit.parse_config(text)
  assert_eq(parsed.has_issues(), false)
}

test "计划：条目构造与文本" {
  let entry = @mb-codemod-kit.PlanEntry::new("a.mbt", "rename", 3, true)
  assert_eq(entry.estimated_edits, 3)
  assert_eq(entry.to_text().contains("a.mbt"), true)
}

test "计划：编辑统计" {
  let e1 = @mb-codemod-kit.PlanEdit::new("a.mbt", "r1", 1, 1, "old", "new")
  let e2 = @mb-codemod-kit.PlanEdit::new("a.mbt", "r1", 2, 1, "old", "new")
  let e3 = @mb-codemod-kit.PlanEdit::new("b.mbt", "r2", 1, 1, "x", "y")
  let edits = [e1, e2, e3]
  assert_eq(@mb-codemod-kit.plan_file_count(edits), 2)
  let usages = @mb-codemod-kit.count_rule_usage(edits)
  assert_eq(usages.length(), 2)
  assert_eq(usages[0].count, 2)
}

test "计划：摘要与渲染" {
  let edit = @mb-codemod-kit.PlanEdit::new("a.mbt", "r1", 1, 1, "old", "new")
  let edits = [edit]
  let summary = @mb-codemod-kit.plan_summary("test-set", edits, true)
  assert_eq(summary.contains("dry-run"), true)
  assert_eq(summary.contains("Edits: 1"), true)
  let text = @mb-codemod-kit.render_plan("test-set", edits, false)
  assert_eq(text.contains("apply"), true)
  assert_eq(text.contains("r1 x1"), true)
  assert_eq(@mb-codemod-kit.plan_is_empty([]), true)
}

test "计划：从执行结果生成" {
  let set = @mb-codemod-kit.api_rename_ruleset()
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "let x = old_api(1)")
  let result = @mb-codemod-kit.run_codemod(file, set)
  let edits = @mb-codemod-kit.plan_edits_from_result(file, result)
  assert_eq(edits.length() > 0, true)
  assert_eq(edits[0].file, "main.mbt")
}

test "冲突：类型文本" {
  assert_eq(@mb-codemod-kit.ConflictKind::same_pattern().to_text(), "same-pattern")
  assert_eq(@mb-codemod-kit.ConflictKind::overlapping().to_text(), "overlapping-pattern")
  assert_eq(@mb-codemod-kit.ConflictKind::reverse().to_text(), "reverse-pattern")
  assert_eq(@mb-codemod-kit.ConflictKind::chain_risk().to_text(), "chain-risk")
}

test "冲突：相同模式检测" {
  let a = @mb-codemod-kit.Rule::literal("a", "old", "new")
  let b = @mb-codemod-kit.Rule::literal("b", "old", "newer")
  match @mb-codemod-kit.check_rule_pair(a, b) {
    Some(c) => assert_eq(c.kind == @mb-codemod-kit.ConflictKind::same_pattern(), true)
    None => assert_eq(1, 0)
  }
}

test "冲突：反向改写检测" {
  let a = @mb-codemod-kit.Rule::literal("a", "foo", "bar")
  let b = @mb-codemod-kit.Rule::literal("b", "bar", "foo")
  match @mb-codemod-kit.check_rule_pair(a, b) {
    Some(c) => assert_eq(c.kind == @mb-codemod-kit.ConflictKind::reverse(), true)
    None => assert_eq(1, 0)
  }
}

test "冲突：重叠模式检测" {
  let a = @mb-codemod-kit.Rule::literal("a", "foobar", "x")
  let b = @mb-codemod-kit.Rule::literal("b", "foo", "y")
  match @mb-codemod-kit.check_rule_pair(a, b) {
    Some(c) => assert_eq(c.kind == @mb-codemod-kit.ConflictKind::overlapping(), true)
    None => assert_eq(1, 0)
  }
}

test "冲突：链式改写风险" {
  let a = @mb-codemod-kit.Rule::literal("a", "old", "middle_new")
  let b = @mb-codemod-kit.Rule::literal("b", "new", "final")
  match @mb-codemod-kit.check_rule_pair(a, b) {
    Some(c) => assert_eq(c.kind == @mb-codemod-kit.ConflictKind::chain_risk(), true)
    None => assert_eq(1, 0)
  }
}

test "冲突：规则包检测与报告" {
  let set = @mb-codemod-kit.RuleSet::new("conflict", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("a", "old", "new"))
  set.add(@mb-codemod-kit.Rule::literal("b", "old", "newer"))
  let conflicts = @mb-codemod-kit.detect_conflicts(set)
  assert_eq(conflicts.length() > 0, true)
  assert_eq(@mb-codemod-kit.has_severe_conflicts(set), true)
  assert_eq(@mb-codemod-kit.render_conflicts(conflicts).contains("conflict"), true)
  assert_eq(@mb-codemod-kit.conflict_summary("conflict", conflicts).contains("conflict(s)"), true)
}

test "冲突：无冲突规则包" {
  let set = @mb-codemod-kit.RuleSet::new("clean", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("a", "foo", "bar"))
  set.add(@mb-codemod-kit.Rule::literal("b", "cat", "dog"))
  assert_eq(@mb-codemod-kit.detect_conflicts(set).length(), 0)
  assert_eq(@mb-codemod-kit.render_conflicts([]), "No rule conflicts.")
}

test "引擎：幂等性检查" {
  let set = @mb-codemod-kit.api_rename_ruleset()
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "let x = old_api(1)")
  assert_eq(@mb-codemod-kit.is_idempotent(file, set), true)
  let report = @mb-codemod-kit.idempotency_report(file, set)
  assert_eq(report.contains("stable"), true)
  assert_eq(report.contains("api-rename"), true)
}

test "引擎：批量幂等性统计" {
  let set = @mb-codemod-kit.api_rename_ruleset()
  let files = [
    @mb-codemod-kit.SourceFile::new("a.mbt", "old_api(1)"),
    @mb-codemod-kit.SourceFile::new("b.mbt", "no change"),
  ]
  assert_eq(@mb-codemod-kit.count_unstable_files(files, set), 0)
}

test "CLI：规则包详情" {
  let text = @mb-codemod-kit.ruleset_detail_text("api-rename")
  assert_eq(text.contains("Ruleset: api-rename"), true)
  let unknown = @mb-codemod-kit.ruleset_detail_text("missing")
  assert_eq(unknown.contains("Unknown ruleset"), true)
}

test "CLI：配置驱动批量预览" {
  let config = @mb-codemod-kit.CodemodConfig::default()
  let files = [
    @mb-codemod-kit.SourceFile::new("src/a.mbt", "old_api(1)"),
    @mb-codemod-kit.SourceFile::new("_build/b.mbt", "old_api(2)"),
  ]
  let report = @mb-codemod-kit.execute_config_preview(config, files)
  assert_eq(report.contains("Codemod batch report"), true)
  assert_eq(report.contains("Files: 1"), true)
}

test "CLI：请求摘要" {
  let req = @mb-codemod-kit.CliRequest::new(
    @mb-codemod-kit.CliCommand::preview(),
    "api-rename",
    "src/main.mbt",
  )
  let text = @mb-codemod-kit.request_summary(req)
  assert_eq(text.contains("command=preview"), true)
  assert_eq(text.contains("ruleset=api-rename"), true)
}
