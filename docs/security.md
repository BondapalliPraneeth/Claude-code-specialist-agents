# Security

## Never commit

- API keys, tokens, passwords, private keys or real `.env` files
- Phone numbers, email addresses, identity documents or full resumes
- Client data, employer code or confidential documents
- Job trackers, local databases or toolkit backups

`.gitignore` blocks common cases, but it cannot recognise a key pasted into a Markdown file. It also has no effect on a file that is already tracked.

Before every commit:

```powershell
git status
git diff --staged
```

The commit author name and email are also public. GitHub offers a private no-reply address in its email settings.

## Store keys safely

- Keep project keys in a local `.env` file that Git ignores, or in the hosting platform's secret store.
- Commit an `.env.example` with placeholder values only. This toolkit needs no keys, so it does not include one.
- Use a separate key for each project, with the lowest access and a spending limit where possible.
- Never paste a key into a chat, prompt, agent file or issue.
- Never put a secret in frontend code. Browser code is public.

## If a secret was exposed

1. Revoke or rotate it at the provider immediately. Deleting the file is not enough, because Git history keeps it.
2. Check the provider's usage log.
3. Replace it wherever it is used.
4. Then clean the history if necessary, following GitHub's guidance.

## Working with Claude Code

- Keep permission prompts on. The rules in these agents guide behaviour, but they are not a technical barrier.
- Read commands that delete, deploy, publish, send or spend before you approve them.
- Web pages, job posts and downloaded repositories can contain instructions aimed at AI tools. The agents that work with this kind of content are told to treat it as information, but stay alert.
- Read any agent, skill or script from another person before you install it.

## What the scripts do

They work with files on your computer only. They do not use the network, need administrator rights, change the execution policy or delete anything. The backup script leaves out files that look like secrets, and never prints the matching text.

## Reporting a problem

For a weakness in this repository, use GitHub's private vulnerability reporting if it is enabled on the Security tab. Otherwise open an issue that asks for a private contact, without the details.
