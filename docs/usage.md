# mb-codemod-kit 使用指南

## 定位

`mb-codemod-kit` 是一个面向 MoonBit 项目的规则驱动源码迁移工具。它把
"批量改名 / 模块路径迁移 / 语法升级"这类重复劳动写成可复用规则包，并输出
可审阅的 diff 报告。

当前 MVP 以 MoonBit 库的形式提供核心能力：规则模型、匹配器、改写引擎、
配置解析、路径筛选、冲突检测与迁移计划。命令行解析层是纯字符串实现，
不依赖平台 IO，便于在 native 与 wasm 目标下复用。

## 核心概念

| 概念 | 说明 |
| --- | --- |
| Rule | 一条改写规则，包含名称、模式、替换文本、匹配方式与优先级 |
| RuleSet | 一组规则，带名称与版本，例如 `api-rename` |
| SourceFile | 待处理的源文件，包含路径和内容 |
| EngineResult | 单文件执行结果，包含改写后文本、编辑记录与差异 |
| CodemodConfig | 项目级配置，决定使用哪个规则包以及哪些路径 |
| MigrationPlan | 执行前生成的编辑清单，供人工审阅 |

## 典型工作流

1. 用 `Rule::literal` 或 `Rule::word` 定义规则，设置优先级。
2. 用 `RuleSet::add` 把规则加入规则包。
3. 用 `validate_ruleset` 检查空模式、重复名称等问题。
4. 用 `detect_conflicts` 检查规则之间的模式重叠和循环改写风险。
5. 用 `CodemodConfig` 或 `parse_config` 决定路径范围。
6. 用 `run_codemod` / `run_codemod_many` 执行改写。
7. 用 `render_diff` / `render_batch_report` 审阅变更。
8. 用 `is_idempotent` 确认重复执行不会引入新变化。

## 配置文件格式

配置文件使用简化的 TOML 子集：

```toml
ruleset = "api-rename"
dry_run = true
include = ["**/*.mbt"]
exclude = ["_build/**", "node_modules/**"]

[report]
format = "text"
```

支持的键：

- `ruleset`：内置规则包名称，例如 `api-rename`、`module-path`、`syntax-upgrade`。
- `dry_run`：是否只生成计划而不写回。
- `include`：glob 模式数组，决定处理哪些路径。
- `exclude`：glob 模式数组，排除不需要处理的路径。
- `[report] format`：报告格式标识，当前 MVP 使用 `text`。

glob 支持 `*`、`**` 与 `?`。`**/` 可以匹配零层或多级目录，因此
`src/**/*.mbt` 同时匹配 `src/a.mbt` 与 `src/core/a.mbt`。

## 内置规则包

| 名称 | 用途 | 示例 |
| --- | --- | --- |
| `api-rename` | API 改名 | `old_api` → `new_api` |
| `module-path` | 模块路径迁移 | `@mylib.v1.` → `@mylib.` |
| `syntax-upgrade` | 语法升级 | `var` → `let mut` |

## 规则匹配方式

- `RuleKind::literal()`：字面量匹配，适合包含点和符号的模块路径。
- `RuleKind::word()`：整词匹配，只替换完整标识符，避免误伤前缀或后缀。
- 两种匹配都只作用于**代码区**：行注释、块注释、双引号字符串和单引号字符
  内的内容会被自动跳过，不会因文本相同而被改写。
- 每条命中都会单独记录到 `result.edits` / `result.diffs`，包含改写前的真实
  行列位置，不会出现预览漏报。

## 逐处审阅

`run_codemod_with_approval(file, ruleset, approve)` 接受一个
`(规则名, 命中序号) -> Bool` 的批准函数：返回 `true` 才改写该处，返回
`false` 则跳过。未批准的命中不会进入改写结果，也不会出现在 diff 报告中。
`run_codemod` 等价于全部批准。

```moonbit
let approve = fn(rule_name : String, index : Int) -> Bool { index != 1 }
let result = @mb-codemod-kit.run_codemod_with_approval(file, ruleset, Some(approve))
```

## 安全建议

- 先运行 `preview` 或 `execute_config_preview` 审阅报告。
- 使用逐处审阅跳过不该改的命中，避免整体替换带来的误改。
- 检查 `validate_ruleset` 输出，避免空模式造成全文件替换。
- 检查 `detect_conflicts` 输出，避免规则互相覆盖或循环改写。
- 对批量迁移使用 `count_unstable_files` 验证幂等性。
- 在版本控制干净的分支上执行 `apply`，便于回滚。

## 真实文件迁移

`fs_runtime.mbt` 提供对磁盘文件的读写能力，让规则引擎直接作用于真实文件：

```moonbit
// 预览单个文件（只读，不写盘）
let result = @mb-codemod-kit.preview_path("src/main.mbt", ruleset)

// 应用规则并写回磁盘（仅内容变化时写盘，幂等）
let result = @mb-codemod-kit.apply_path("src/main.mbt", ruleset)

// 批量预览 / 应用目录下的 .mbt 文件
let report = @mb-codemod-kit.preview_dir("src", ruleset)
let changed = @mb-codemod-kit.apply_dir("src", ruleset)
```

也可直接使用可执行 CLI：

```text
moon run cmd/codemod -- list-rules
moon run cmd/codemod -- preview --ruleset api-rename --path src/main.mbt
moon run cmd/codemod -- apply --ruleset api-rename --path src/main.mbt
```

`preview` 输出逐处定位的 diff，`apply` 读取文件、执行规则并把结果写回原文件。
真实文件 IO 依赖 `moonbitlang/core/async/fs` 实验性包，已在 `moon.pkg` 声明
`allow-experimental-packages`。核心算法库仍保持纯字符串处理，可在不同宿主环境复用。

## 当前边界

不支持完整 AST 重写、类型感知重构、网络调用与并行执行。真实文件迁移针对
`.mbt` 文本文件；更复杂的二进制或生成文件需由上层应用处理。
