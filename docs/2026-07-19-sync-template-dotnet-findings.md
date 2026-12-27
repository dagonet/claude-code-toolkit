# Findings from the first large template sync (2026-07-19)

[Back to README](../README.md)

A .NET project took 24 updates and three conflicts from the toolkit and reported six problems. All are settled; the lessons still hold. The original text: `git show v7.5.0:docs/2026-07-19-sync-template-dotnet-findings.md`.

| Finding | Lesson | Settled by |
|---|---|---|
| 1. A settings file registered a hook that was not shipped, so the protection was silently off | Check that every registered hook exists | consistency checks 13 and 74, `hooks/verify-hooks.sh` |
| 2. Text that a project added to `CLAUDE.md` was a conflict in every sync | Project text needs its own file | `.claude/project-instructions.md` (v4.1.0) |
| 3. A change of the working model arrived without a word | Say what changes for a project and what it must do | the "Downstream migration" part of each CHANGELOG entry |
| 4. A stored "locally modified" flag was wrong | Compare the files, do not store the answer | manifest v3 and v4 have no such flag |
| 5. Line ends made whole files look changed | Ship LF only | `.gitattributes` in every template |
| 6. Hashes typed by hand corrupted the manifest | Check every value before writing | `template_finalize_sync` refuses bad hashes |
