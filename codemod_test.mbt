// mb-codemod-kit 单元测试。

test "规则模型：创建字面量规则" {
  let r = @mb-codemod-kit.Rule::literal("rename", "old", "new")
  assert_eq(r.name, "rename")
  assert_eq(r.pattern, "old")
  assert_eq(r.replacement, "new")
  assert_eq(r.kind == @mb-codemod-kit.RuleKind::literal(), true)
  assert_eq(r.enabled, true)
}

test "规则模型：创建整词规则" {
  let r = @mb-codemod-kit.Rule::word("api", "foo", "bar")
  assert_eq(r.kind == @mb-codemod-kit.RuleKind::word(), true)
  assert_eq(r.priority, 100)
}

test "规则模型：优先级与禁用" {
  let r = @mb-codemod-kit.Rule::literal("x", "a", "b").with_priority(5)
  assert_eq(r.priority, 5)
  let d = r.disabled()
  assert_eq(d.enabled, false)
  let e = d.enabled()
  assert_eq(e.enabled, true)
}

test "规则模型：空模式检测" {
  let r = @mb-codemod-kit.Rule::literal("empty", "", "x")
  assert_eq(r.has_empty_pattern(), true)
  assert_eq(r.has_empty_replacement(), false)
}

test "规则包：添加与查找" {
  let set = @mb-codemod-kit.RuleSet::new("test", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("r1", "a", "b"))
  assert_eq(set.len(), 1)
  match set.find("r1") {
    Some(r) => assert_eq(r.name, "r1")
    None => assert_eq(1, 0)
  }
}

test "规则包：启用过滤" {
  let set = @mb-codemod-kit.RuleSet::new("test", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("on", "a", "b"))
  set.add(@mb-codemod-kit.Rule::literal("off", "c", "d").disabled())
  let enabled = set.enabled_rules()
  assert_eq(enabled.length(), 1)
  assert_eq(enabled[0].name, "on")
}

test "规则校验：重复名称" {
  let set = @mb-codemod-kit.RuleSet::new("dup", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("r", "a", "b"))
  set.add(@mb-codemod-kit.Rule::literal("r", "c", "d"))
  let issues = @mb-codemod-kit.validate_ruleset(set)
  assert_eq(issues.length() > 0, true)
}

test "源码模型：行列计算" {
  let loc = @mb-codemod-kit.line_column("abc\ndef", 5)
  assert_eq(loc.0, 2)
  assert_eq(loc.1, 2)
}

test "源码模型：切片" {
  assert_eq(@mb-codemod-kit.slice_string("hello world", 0, 5), "hello")
  assert_eq(@mb-codemod-kit.slice_string("hello", 10, 20), "")
}

test "源码模型：替换范围" {
  assert_eq(@mb-codemod-kit.replace_range("abc def", 4, 7, "xyz"), "abc xyz")
}

test "匹配器：字面量命中" {
  let hits = @mb-codemod-kit.find_literal_hits("old old new", "old")
  assert_eq(hits.length(), 2)
  assert_eq(hits[0].line, 1)
  assert_eq(hits[0].column, 1)
}

test "匹配器：整词边界" {
  let hits = @mb-codemod-kit.find_word_hits("foo foobar foo", "foo")
  assert_eq(hits.length(), 2)
}

test "改写：字面量替换" {
  assert_eq(@mb-codemod-kit.replace_literal("a.b.c", "b", "x"), "a.x.c")
}

test "改写：整词替换" {
  assert_eq(@mb-codemod-kit.replace_word("foo foobar", "foo", "bar"), "bar foobar")
}

test "改写：规则排序" {
  let a = @mb-codemod-kit.Rule::literal("a", "a", "b").with_priority(50)
  let b = @mb-codemod-kit.Rule::literal("b", "c", "d").with_priority(10)
  let rules = @mb-codemod-kit.sort_rules([a, b])
  assert_eq(rules[0].name, "b")
}

test "内置规则包：API 改名" {
  let set = @mb-codemod-kit.api_rename_ruleset()
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "let x = old_api(1)")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.changed(), true)
  assert_eq(result.rewritten.contains("new_api"), true)
}

test "内置规则包：模块路径迁移" {
  let set = @mb-codemod-kit.module_path_ruleset()
  assert_eq(@mb-codemod-kit.rewrite_with_rules("@mylib.v1.parse", set.rules), "@mylib.parse")
}

test "引擎：无变化" {
  let set = @mb-codemod-kit.RuleSet::new("noop", "1.0")
  let file = @mb-codemod-kit.SourceFile::new("a.mbt", "let x = 1")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.changed(), false)
}

test "引擎：批量报告" {
  let set = @mb-codemod-kit.api_rename_ruleset()
  let files = [@mb-codemod-kit.SourceFile::new("a.mbt", "old_api(1)"), @mb-codemod-kit.SourceFile::new("b.mbt", "let x = 1")]
  let results = @mb-codemod-kit.run_codemod_many(files, set)
  assert_eq(@mb-codemod-kit.changed_file_count(results), 1)
  assert_eq(@mb-codemod-kit.render_batch_report(results).contains("Changed: 1"), true)
}

test "CLI：解析 preview" {
  let req = @mb-codemod-kit.parse_cli(["preview", "--ruleset", "api-rename", "--path", "src"])
  match req {
    Some(r) => {
      assert_eq(r.command == @mb-codemod-kit.CliCommand::preview(), true)
      assert_eq(r.ruleset, "api-rename")
      assert_eq(r.path, "src")
    }
    None => assert_eq(1, 0)
  }
}

test "CLI：帮助与规则列表" {
  assert_eq(@mb-codemod-kit.help_text().contains("Usage"), true)
  assert_eq(@mb-codemod-kit.list_rules_text().contains("api-rename"), true)
}

test "缺陷修复：预览报告记录每一处改写" {
  let set = @mb-codemod-kit.RuleSet::new("rename", "1.0")
  set.add(@mb-codemod-kit.Rule::word("old_api", "old_api", "new_api"))
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "old_api(1); old_api(2); old_api(3)")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.rewritten, "new_api(1); new_api(2); new_api(3)")
  assert_eq(result.edits.length(), 3)
  assert_eq(result.diffs.length(), 3)
  assert_eq(result.change_count(), 3)
  assert_eq(result.diffs[0].column, 1)
  assert_eq(result.diffs[1].column, 13)
  assert_eq(result.diffs[2].column, 25)
}

test "缺陷修复：整词替换不改动行注释" {
  let set = @mb-codemod-kit.RuleSet::new("rename", "1.0")
  set.add(@mb-codemod-kit.Rule::word("old_api", "old_api", "new_api"))
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "// old_api is old\nlet x = old_api(1)")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.rewritten.contains("// old_api is old"), true)
  assert_eq(result.rewritten.contains("let x = new_api(1)"), true)
  assert_eq(result.edits.length(), 1)
}

test "缺陷修复：整词替换不改动字符串字面量" {
  let set = @mb-codemod-kit.RuleSet::new("rename", "1.0")
  set.add(@mb-codemod-kit.Rule::word("old_api", "old_api", "new_api"))
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "let s = \"old_api\"\nlet y = old_api(2)")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.rewritten.contains("\"old_api\""), true)
  assert_eq(result.rewritten.contains("let y = new_api(2)"), true)
}

test "缺陷修复：字面量替换不改动块注释与字符串" {
  let set = @mb-codemod-kit.RuleSet::new("path", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("legacy_utils", "legacy_utils", "utils"))
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "/* legacy_utils */\nlet s = \"legacy_utils\"\nuse legacy_utils")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.rewritten.contains("/* legacy_utils */"), true)
  assert_eq(result.rewritten.contains("\"legacy_utils\""), true)
  assert_eq(result.rewritten.contains("use utils"), true)
  assert_eq(result.edits.length(), 1)
}

test "缺陷修复：多规则按优先级执行且位置映射回原文件" {
  let set = @mb-codemod-kit.syntax_ruleset()
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "var x = 1; func f() = x")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.rewritten, "let mut x = 1; fn f() = x")
  assert_eq(result.edits.length(), 2)
  let var_edit = result.edits[0]
  let func_edit = result.edits[1]
  assert_eq(var_edit.line, 1)
  assert_eq(var_edit.column, 1)
  assert_eq(func_edit.line, 1)
  assert_eq(func_edit.column, 12)
}

test "缺陷修复：含emoji的字面量替换不越界" {
  let set = @mb-codemod-kit.RuleSet::new("emoji", "1.0")
  set.add(@mb-codemod-kit.Rule::literal("old_emoji_to_new", "A😀B", "XY"))
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "let s = \"A😀B\"\nlet t = A😀B")
  let result = @mb-codemod-kit.run_codemod(file, set)
  assert_eq(result.rewritten.contains("\"A😀B\""), true)
  assert_eq(result.rewritten.contains("let t = XY"), true)
  assert_eq(result.edits.length(), 1)
}

test "缺陷修复：路径含撇号时规范化正常" {
  assert_eq(@mb-codemod-kit.normalize_path("C:\\Users\\O'Reilly\\a.mbt"), "C:/Users/O'Reilly/a.mbt")
}

test "缺陷修复：逐处审阅可跳过指定命中" {
  let set = @mb-codemod-kit.RuleSet::new("rename", "1.0")
  set.add(@mb-codemod-kit.Rule::word("old_api", "old_api", "new_api"))
  let file = @mb-codemod-kit.SourceFile::new("main.mbt", "old_api(1); old_api(2); old_api(3)")
  let approve = fn(rule_name : String, index : Int) -> Bool {
    let _ = rule_name
    index != 1
  }
  let result = @mb-codemod-kit.run_codemod_with_approval(file, set, Some(approve))
  assert_eq(result.rewritten, "new_api(1); old_api(2); new_api(3)")
  assert_eq(result.edits.length(), 2)
  assert_eq(result.diffs[0].column, 1)
  assert_eq(result.diffs[1].column, 25)
}
