# Contributing

Corrections, clearer instructions and script fixes are welcome. For a new agent or skill, open an issue first and explain what the existing ones do not cover.

## Rules for every change

- One agent for each file, and one folder for each skill.
- No secrets, personal data, client details or invented claims.
- Keep boundaries intact. Do not remove approval steps or widen an agent's tools without explaining why.
- Update the README, the matching guide and `CHANGELOG.md` when behaviour changes.

## Agents

- File: `agents/<name>.md`, where `name` in the file matches the file name (lowercase words with hyphens).
- Fields: `name`, `description`, `tools`, `color`. Put quotes around a description that contains a colon followed by a space.
- The description says what it does and includes "Use when" or a similar phrase.
- Sections: Role, Responsibilities, Workflow, Boundaries, Output.
- Agents cannot ask the user questions, so tell them to return questions in the report.

## Skills

- File: `skills/<name>/SKILL.md`, where `name` matches the folder. Keep it under 500 lines.
- Sections: When to use, Workflow, Output, Safety boundaries.
- Avoid a dollar sign followed by a number or word in the text, because Claude Code can replace it with an argument.

## Scripts

- Support Windows PowerShell 5.1 and use ASCII characters only.
- The "Shared helpers" region must stay identical in all four scripts.
- Keep the defaults safe: preview support, no silent overwrite, no deletion.
- Test in a temporary folder and never on your real installation:

  ```powershell
  .\scripts\install.ps1 -ClaudeHome "$env:TEMP\toolkit-test" -BackupRoot "$env:TEMP\toolkit-test-backups"
  ```

## Validate

```powershell
claude plugin validate .\agents --strict
claude plugin validate .\skills --strict
```

The validator does not report every mistake, such as an unknown field or an unquoted colon, so read the front matter yourself too.

## Pull requests

Use a branch, keep each pull request to one topic, and say what you tested and what you did not. By contributing, you agree to the [MIT License](LICENSE).
