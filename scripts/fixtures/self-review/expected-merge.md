claude_code_versions: 2.1.9, 2.1.10, 2.2.0
window: 2026-11-01 .. 2026-12-06
windows differ: linux-aaaaaa 2026-11-01..2026-11-30; windows-bbbbbb 2026-11-08..2026-12-06
counter versions: 7.2.1, unknown

| measure | linux-aaaaaa | windows-bbbbbb | total |
| --- | ---: | ---: | ---: |
| agent_calls Explore | 0 | 2 | 2 |
| agent_calls coder | 3 | 1 | 4 |
| backlog_item_none | 3 | 1 | 4 |
| backlog_refusals file/no-item | 2 | 1 | 3 |
| backlog_refusals file/not-pushed | 1 | 0 | 1 |
| backlog_refusals issue/no-item | 0 | 2 | 2 |
| backlog_refusals other/title | 0 | 1 | 1 |
| correction_candidates | 6 | 4 | 10 |
| correction_kind ignored-instruction | 0 | 3 | 3 |
| correction_kind scope-creep | 0 | 1 | 1 |
| followups | 2 | 0 | 2 |
| hang_shapes heredoc | 0 | 1 | 1 |
| hang_shapes other | 0 | 1 | 1 |
| hook_blocks deny-hang-shapes | 0 | 2 | 2 |
| hook_blocks gate-before-merge | 4 | 1 | 5 |
| hook_blocks machine-load | 0 | 1 | 1 |
| hook_blocks other | 1 | 3 | 4 |
| jev applied | 4 | 1 | 5 |
| jev down | 1 | 1 | 2 |
| jev events | 10 | 3 | 13 |
| jev skipped_files | 0 | 2 | 2 |
| jev up | 2 | 0 | 2 |
| notes helped .claude/rules/project.md count | 0 | 2 | 2 |
| notes helped .claude/rules/project.md projects (sum over machines) | 0 | 1 | 1 |
| notes helped commit count | 3 | 1 | 4 |
| notes helped commit projects (sum over machines) | 2 | 1 | 3 |
| notes recurring_failure gate-before-merge count | 2 | 3 | 5 |
| notes recurring_failure gate-before-merge projects (sum over machines) | 1 | 2 | 3 |
| notes rule_unused other count | 0 | 4 | 4 |
| notes rule_unused other projects (sum over machines) | 0 | 2 | 2 |
| notes_malformed | 1 | 2 | 3 |
| skill commit | 5 | 2 | 7 |
| skill sprint | 0 | 1 | 1 |
| start_models Explore claude-haiku-5-5 | 4 | 2 | 6 |
| start_models cct:coder claude-opus-5-5 | 3 | 1 | 4 |
| start_models cct:coder claude-sonnet-5-5 | 2 | 0 | 2 |
| start_models other claude-sonnet-5-5 | 0 | 2 | 2 |
| start_models project-local coder claude-sonnet-5-5 | 0 | 1 | 1 |
| start_models unknown claude-sonnet-5-5 | 1 | 0 | 1 |
| start_models web-fetch claude-haiku-5-5 | 0 | 1 | 1 |
| starts_above cct:coder sonnet->opus | 0 | 1 | 1 |
| starts_above general-purpose sonnet->opus | 0 | 2 | 2 |
| step_ups cct:coder fable->user | 0 | 1 | 1 |
| step_ups cct:coder opus->fable | 1 | 0 | 1 |
| step_ups cct:coder sonnet->opus | 2 | 1 | 3 |
| step_ups other haiku->sonnet | 0 | 2 | 2 |
| sub_share | 0.3571 | 0.1449 | 0.3294 |
| tokens claude-haiku-5-5 cache_read | 0 | 1000 | 1000 |
| tokens claude-haiku-5-5 input | 0 | 100 | 100 |
| tokens claude-haiku-5-5 output | 0 | 50 | 50 |
| tokens claude-opus-5-5 cache_read | 20000 | 3000 | 23000 |
| tokens claude-opus-5-5 cache_write | 0 | 40 | 40 |
| tokens claude-opus-5-5 input | 1000 | 200 | 1200 |
| tokens claude-opus-5-5 output | 500 | 100 | 600 |
| tokens claude-sonnet-5-5 cache_read | 8000 | 0 | 8000 |
| tokens claude-sonnet-5-5 input | 400 | 0 | 400 |
| tokens claude-sonnet-5-5 output | 200 | 0 | 200 |
| tokens other-model cache_read | 0 | 30 | 30 |
| tokens other-model input | 0 | 3 | 3 |
| tokens other-model output | 0 | 3 | 3 |
| tokens_by_agent general-purpose cache_read | 0 | 50 | 50 |
| tokens_by_agent general-purpose cache_write | 0 | 3 | 3 |
| tokens_by_agent general-purpose input | 0 | 5 | 5 |
| tokens_by_agent general-purpose output | 0 | 2 | 2 |
| tokens_by_agent project-local coder cache_read | 0 | 80 | 80 |
| tokens_by_agent project-local coder cache_write | 0 | 0 | 0 |
| tokens_by_agent project-local coder input | 0 | 8 | 8 |
| tokens_by_agent project-local coder output | 0 | 4 | 4 |
| typed_user_rows | 0 | 40 | 40 |
| unreadable_files | 0 | 2 | 2 |
