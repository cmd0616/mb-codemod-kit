// 简单命令行参数解析（纯字符串层，不依赖平台 API）。

/// 命令类型。
#derive(Eq)
pub enum CliCommand {
  Preview
  Apply
  ListRules
  Help
}

/// 命令行请求。
pub struct CliRequest {
  command : CliCommand
  ruleset : String
  path : String
}

/// 创建命令行请求。
pub fn CliRequest::new(command : CliCommand, ruleset : String, path : String) -> CliRequest {
  { command: command, ruleset: ruleset, path: path }
}

/// 构造 preview 命令。
pub fn CliCommand::preview() -> CliCommand {
  Preview
}

/// 构造 apply 命令。
pub fn CliCommand::apply() -> CliCommand {
  Apply
}

/// 构造 list-rules 命令。
pub fn CliCommand::list_rules() -> CliCommand {
  ListRules
}

/// 构造 help 命令。
pub fn CliCommand::help() -> CliCommand {
  Help
}

/// 命令文本。
pub fn CliCommand::to_text(self : CliCommand) -> String {
  match self {
    Preview => "preview"
    Apply => "apply"
    ListRules => "list-rules"
    Help => "help"
  }
}

/// 解析命令行参数。
pub fn parse_cli(args : Array[String]) -> CliRequest? {
  if args.length() == 0 {
    return Some(CliRequest::new(Help, "", ""))
  }
  let command = match args[0] {
    "preview" => Preview
    "apply" => Apply
    "list-rules" => ListRules
    "help" => Help
    "-h" => Help
    "--help" => Help
    _ => return None
  }
  if command == Help || command == ListRules {
    return Some(CliRequest::new(command, "", ""))
  }
  let mut ruleset = "api-rename"
  let mut path = ""
  let mut i = 1
  while i < args.length() {
    let arg = args[i]
    if arg == "--ruleset" && i + 1 < args.length() {
      ruleset = args[i + 1]
      i += 2
    } else if arg == "--path" && i + 1 < args.length() {
      path = args[i + 1]
      i += 2
    } else if path.length() == 0 {
      path = arg
      i += 1
    } else {
      return None
    }
  }
  if path.length() == 0 {
    return None
  }
  Some(CliRequest::new(command, ruleset, path))
}

/// 帮助文本。
pub fn help_text() -> String {
  "mb-codemod-kit\n\nUsage:\n  preview --ruleset <name> --path <file>\n  apply --ruleset <name> --path <file>\n  list-rules\n  help\n"
}

/// 列出规则包文本。
pub fn list_rules_text() -> String {
  let mut text = "Builtin rulesets:\n"
  for name in builtin_ruleset_names() {
    text = text + "- " + name + "\n"
  }
  text
}
