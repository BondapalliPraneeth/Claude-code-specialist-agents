---
name: resume-tailoring
description: Tailors an existing resume to one specific job description, improving ATS readability, keyword match and evidence order without changing the facts. Use when the user shares a job posting and wants a customised resume, or asks for ATS improvements to a resume.
argument-hint: "[resume file] [job description file or URL]"
---

# Resume Tailoring

Make the true match between a candidate and a job easy to see. Tailoring means selecting, ordering and wording. It never means adding facts.

## When to use

- The user has a resume and a target job description.
- The user wants a resume checked for ATS readability.

If either input is missing, ask for it. If the match is unclear, use `job-description-analysis` first.

## Workflow

1. **Read both inputs in full.** Keep the original resume unchanged.
2. **Make a fact base**: each employer, title, date, skill, project, result and qualification, with its source. Only the resume, a profile file, project repositories and the user's own statements count as sources.
3. **Extract the job's priorities**: the 5 to 10 requirements that matter most, and the exact terms used.
4. **Map evidence.** Mark each priority as *proven*, *partial* or *no evidence*.
5. **Tailor.**
   - Match the headline to the role without claiming a title that was never held.
   - Lead with the most relevant experience and projects. Cut weak material.
   - Write bullets as action, what was built, tools, and result when the result is verified.
   - Use the employer's term when it means the same thing, and give both forms once if helpful, for example "Speech-to-Text (STT)".
6. **Format for parsing**: one column, standard headings, consistent dates, real text. Avoid tables, text boxes, icons, skill bars, and details placed only in headers or footers. Aim for one page for an early-career candidate.
7. **Audit.** Compare every line with the fact base. Remove or flag anything without a source.
8. **Save as a new file**, for example `resume-company-role-YYYY-MM.md`. Convert to DOCX or PDF only if a tool is available, then check that the text can be selected and reads in the right order.

## Handling missing evidence

- Missing number: write `[confirm: response time before and after?]`, never an estimate.
- Skill not shown anywhere: list it under gaps, not in the resume.
- Skill being learned: include it only if the user confirms, and label it as learning.

## Output

1. The tailored resume.
2. Match table: requirement, evidence, status, where it appears.
3. Change log: what was moved, reworded or removed, and why.
4. Items to confirm before sending.

Remove all `[confirm: ...]` markers before the resume is sent.

## Safety boundaries

- Never invent or inflate experience, dates, titles, skills, metrics, certifications or outcomes.
- No hidden text or keyword stuffing. Never promise an ATS result.
- Keep contact details as placeholders unless they are already in the private source file. Do not save personal resumes in a public repository.
- Do not submit the application.
