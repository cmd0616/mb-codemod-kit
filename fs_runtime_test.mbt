// 真实文件迁移层测试：验证 preview/apply 对磁盘文件的读写。

async test "文件迁移：preview 读取真实文件且不写盘" {
  let path = "_build/codemod_fs_preview.mbt"
  @fs.write_text(path, "let value = old_api()\n")
  let result = @mb-codemod-kit.preview_path(path, @mb-codemod-kit.find_builtin_ruleset("api-rename").unwrap())
  let content = @fs.read_text(path)
  assert_eq(content, "let value = old_api()\n")
  assert_eq(result.edits.length() > 0, true)
  @fs.remove(path, allow_missing=true)
}

async test "文件迁移：apply 把规则结果写回真实文件" {
  let path = "_build/codemod_fs_apply.mbt"
  @fs.write_text(path, "let value = old_api()\n")
  let result = @mb-codemod-kit.apply_path(path, @mb-codemod-kit.find_builtin_ruleset("api-rename").unwrap())
  let content = @fs.read_text(path)
  assert_eq(result.changed(), true)
  assert_eq(content == "let value = old_api()\n", false)
  assert_eq(content, result.rewritten)
  @fs.remove(path, allow_missing=true)
}

async test "文件迁移：apply 幂等，第二次不改变文件" {
  let path = "_build/codemod_fs_idempotent.mbt"
  @fs.write_text(path, "let value = old_api()\n")
  let set = @mb-codemod-kit.find_builtin_ruleset("api-rename").unwrap()
  let first = @mb-codemod-kit.apply_path(path, set)
  let after_first = @fs.read_text(path)
  let second = @mb-codemod-kit.apply_path(path, set)
  let after_second = @fs.read_text(path)
  assert_eq(first.changed(), true)
  assert_eq(second.changed(), false)
  assert_eq(after_first, after_second)
  @fs.remove(path, allow_missing=true)
}

async test "文件迁移：preview_dir 读取目录内 mbt 文件" {
  let dir = "_build/codemod_fs_dir"
  @fs.mkdir(dir, recursive=true, allow_existing=true)
  @fs.write_text(dir + "/a.mbt", "let value = old_api()\n")
  @fs.write_text(dir + "/b.txt", "old")
  let files = @mb-codemod-kit.read_sources(dir)
  assert_eq(files.length(), 1)
  assert_eq(files[0].path, dir + "/a.mbt")
  @fs.remove(dir, recursive=true, allow_missing=true)
}
