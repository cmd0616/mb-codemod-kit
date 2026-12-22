// mb-codemod-kit 命令行入口。
// 运行：moon run cmd/codemod -- preview --ruleset api-rename --path <file>
//       moon run cmd/codemod -- apply --ruleset api-rename --path <file>
//       moon run cmd/codemod -- list-rules
// 预览只读取文件并输出 diff；apply 读取、执行规则并把结果写回真实文件。

async fn run_preview(req : @kit.CliRequest) -> Unit raise {
  let set = match @kit.find_builtin_ruleset(req.ruleset) {
    Some(set) => set
    None => {
      @stdio.stderr.text.write("Unknown ruleset: " + req.ruleset + "\n")
      return
    }
  }
  if @kit.is_mbt_file(req.path) {
    let result = @kit.preview_path(req.path, set)
    let text = if result.changed() {
      @kit.render_diff(result.diffs)
    } else {
      @kit.empty_diff_text()
    }
    @stdio.stdout.text.write(text)
  } else {
    @stdio.stdout.text.write(@kit.preview_dir(req.path, set))
  }
}

async fn run_apply(req : @kit.CliRequest) -> Unit raise {
  let set = match @kit.find_builtin_ruleset(req.ruleset) {
    Some(set) => set
    None => {
      @stdio.stderr.text.write("Unknown ruleset: " + req.ruleset + "\n")
      return
    }
  }
  if @kit.is_mbt_file(req.path) {
    let result = @kit.apply_path(req.path, set)
    let line = req.path + ": " + result.change_count().to_string() + " edit(s)\n"
    @stdio.stdout.text.write(line)
  } else {
    let changed = @kit.apply_dir(req.path, set)
    @stdio.stdout.text.write("Files changed: " + changed.to_string() + "\n")
  }
}

/// 去掉 @env.args() 中的可执行文件路径，仅保留用户参数。
fn user_args(argv : Array[String]) -> Array[String] {
  let result : Array[String] = []
  let mut i = 0
  while i < argv.length() {
    if i > 0 {
      result.push(argv[i])
    }
    i += 1
  }
  result
}

async fn main {
  let argv = user_args(@env.args())
  match @kit.parse_cli(argv) {
    None => @stdio.stderr.text.write(@kit.help_text())
    Some(req) => {
      if req.command == @kit.CliCommand::help() {
        @stdio.stdout.text.write(@kit.help_text())
      } else if req.command == @kit.CliCommand::list_rules() {
        @stdio.stdout.text.write(@kit.list_rules_text())
      } else if req.command == @kit.CliCommand::preview() {
        try run_preview(req) catch {
          _ => @stdio.stderr.text.write("failed to preview: " + req.path + "\n")
        }
      } else if req.command == @kit.CliCommand::apply() {
        try run_apply(req) catch {
          _ => @stdio.stderr.text.write("failed to apply: " + req.path + "\n")
        }
      }
    }
  }
}
