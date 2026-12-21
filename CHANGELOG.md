# Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

For this toolkit:

- **Major**: an agent, skill or script option is removed or renamed.
- **Minor**: an agent, skill or option is added, or behaviour is extended.
- **Patch**: wording, documentation or script fixes.

## [Unreleased]

Planned as version 1.0.0.

### Added

- 13 specialist agents for software development, careers, e-commerce and freelancing
- 10 skills for documentation, job applications, freelancing, e-commerce, automation and video planning
- PowerShell scripts to install, update, back up and restore, with preview mode and conflict protection
- Guides, usage examples and templates
- Post-installation audit report

### Changed

- `ai-career-resume-specialist` and `f1-career-specialist` hold no candidate facts. They use what the user supplies and ask for what is missing
- `project-automation` has one approval policy based on action classes, which now covers moving, renaming and editing existing files
- `job-application-tracking` defines a stale entry as one with no dated note for more than 14 days
- `job-description-analysis` has ordered rules for Skip, Clarify first, Apply with caveats and Apply
- `freelance-project-planner` allows a plan marked Provisional while blockers are open

### Removed

- Shell access for `security-reviewer`. It can no longer run dependency audits or Git commands, and lists the commands for the user instead

### Security

- Personal education and career details removed from the two career agents
