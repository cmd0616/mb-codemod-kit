# MoonBit Codemod Kit

> 给 MoonBit 生态提供 API 升级、框架迁移和批量源码改写能力的基础工具。

## 项目定位

`mb-codemod-kit` 不是格式化器，也不是 linter，而是面向 MoonBit 项目的**源码迁移基础设施**。

当库或框架发生 API 变化时，用户往往需要手动修改大量旧写法。本项目通过规则化、可预览、可审计的方式，把这些重复性修改自动化。

通俗地说：

```text
旧 API 改名了？
旧模块迁移了？
废弃语法要替换？
Codemod Kit 帮你批量改，并且先让你看清楚会改哪里。
```

## 直接效用

本项目解决三个高频痛点：

1. **库作者发布 breaking change 后，用户迁移成本高**
2. **框架升级时，旧 API 散落在多个文件里，人工替换容易漏**
3. **项目维护者缺少可审计的批量改写工具，不敢直接自动改代码**

## 目标用户

- MoonBit 库作者；
- Web 框架 / ORM / SDK 作者；
- 需要升级依赖版本的 MoonBit 项目维护者；
- 赛事、教学中需要批量修正示例代码的维护者。

## MVP 范围

首版只承诺以下能力：

### 1. 规则模型

```moonbit
Rule {
  name : String
  pattern : String
  replacement : String
}
```

MVP 支持字符串规则和简单 token 规则，不承诺完整 AST 改写。

### 2. Dry Run

只预览修改，不写文件：

```text
文件路径
行号
旧代码
新代码
命中规则
```

### 3. Diff 报告

输出统一 diff：

```text
src/main.mbt:12
- old_api(x)
+ new_api(x)
```

### 4. Apply 模式

用户确认后批量写回文件。

### 5. 内置示例规则

至少提供 2–3 条示例规则：

```text
旧函数名 → 新函数名
旧模块路径 → 新模块路径
废弃调用写法 → 新调用写法
```

## 非目标

首版不做：

- 完整 MoonBit AST 重写；
- 类型感知重构；
- 自动修复所有编译错误；
- IDE refactor；
- 自动提交 Git commit。

## 对应其他生态

| 生态 | 对应工具 |
|---|---|
| Go | `go fix`、`gofmt -r`、`gopls rename` |
| Rust | `cargo fix`、`clippy --fix`、`rust-analyzer` |
| Python | `2to3`、`pyupgrade`、`ruff --fix` |
| TypeScript/JavaScript | `jscodeshift`、`eslint --fix` |
| Java | `OpenRewrite` |

说明：本项目不是复制这些工具，而是为 MoonBit 生态补齐同类工程能力。

## 目录规划

```text
mb-codemod-kit/
├── README.md
├── docs/
│   └── architecture.md
├── src/
│   ├── rule.mbt           # 规则模型
│   ├── matcher.mbt        # 规则匹配
│   ├── rewrite.mbt        # 改写执行
│   ├── diff.mbt           # 差异报告
│   └── cli.mbt            # 命令行入口（后续）
├── tests/
│   └── codemod_test.mbt
└── examples/
    └── rename_api/
```

当前阶段：MVP 已实现，`moon check` 与 `moon test` 均通过，共 62 个测试。

## 验收标准

MVP 完成时至少满足：

1. 能加载一组规则；
2. 能对指定源码执行 dry-run；
3. 能输出可读 diff；
4. 能应用规则并写回文件；
5. 至少有一条内置迁移规则可直接演示；
6. `moon check` 与 `moon test` 通过。
