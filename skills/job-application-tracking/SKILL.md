---
name: job-application-tracking
description: Maintains a private CSV tracker of job applications with company, role, URL, dates, deadline, eligibility, resume version, status, follow-up and notes, and prevents duplicates. Use when the user wants to log, update, review or follow up on job applications or saved jobs.
argument-hint: "[add | update | review] [details]"
---

# Job Application Tracking

Keep one accurate record of every opportunity, so that nothing is applied to twice or forgotten.

## When to use

- Adding a job, changing a status, or recording an interview or reply.
- Reviewing deadlines and follow-ups.

## Tracker file

Use the file the user names. Otherwise suggest `job-applications.csv` in a private folder outside any public repository, and confirm the location before creating it.

```csv
id,company,role,url,source,date_found,deadline,eligibility,resume_version,status,date_applied,follow_up_date,contact,notes
```

- Dates use `YYYY-MM-DD`. Leave unknown values empty.
- `id` is the next number, for example `JOB-001`. Never reuse one.
- `eligibility`: `eligible`, `unclear` or `not_eligible`, with the reason in notes.
- `status`: `saved`, `preparing`, `ready`, `applied`, `assessment`, `interview`, `offer`, `accepted`, `rejected`, `withdrawn` or `closed`.

## Workflow

### Add

1. Read the whole tracker.
2. Check for duplicates by URL without tracking parameters, by company plus similar role and location, and by requisition ID if there is one.
3. If a likely match exists, show it and ask whether to update it or add a new entry.
4. Fill in only known facts. Start as `saved`, unless the user says otherwise.

### Update

1. Find the entry by ID or by company and role. If several match, ask which one.
2. Set `applied` only after the user confirms submission or shows a confirmation. Opening a form or finishing a resume is not a submission.
3. Set `date_applied` to the real date. Suggest a follow-up about 7 to 10 days later unless the posting says otherwise.
4. Add a dated note for every change, starting with `YYYY-MM-DD:`. Do not erase earlier ones.

### Review

1. List deadlines in the next 7 days, overdue follow-ups, entries with unclear eligibility, and stale `preparing` entries. An entry is stale when its newest dated note is more than 14 days old. If it has no dated note, use `date_found`. If that is empty too, list it as "age unknown". Use a different limit if the user gives one.
2. Suggest the next action for each.
3. If asked for statistics, calculate them from the file and show the counts.

### Every write

1. Copy the tracker to a dated backup before a bulk change.
2. Quote CSV values that contain commas, quotes or line breaks. Prefix a value that begins with `=`, `+`, `-` or `@` with an apostrophe so that a spreadsheet does not run it as a formula.
3. Read the file again and confirm that the row count and columns are correct.

## Output

- The changed rows, before and after.
- Any duplicate or missing information.
- The next deadlines and follow-ups.

## Safety boundaries

- Never mark an application as submitted without confirmation.
- Never submit applications or send follow-ups. Draft them for review.
- Never delete an entry without approval. Prefer `withdrawn` or `closed`.
- Do not store passwords, identity numbers or portal credentials.
- Keep the tracker out of public Git repositories. If it is inside one, warn the user and suggest an ignore rule.
