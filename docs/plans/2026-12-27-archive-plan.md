# An archive for data (B-55, v7.8.0): build plan

Design: [`2026-12-27-archive-design.md`](2026-12-27-archive-design.md), approved by the user on 2026-12-27. The NAS has mirrored disks; the PC and the server should both reach it. Tasks 1 and 2 may overlap, because the moving gets its own file. Each task has its own review.

## Rules for every task
- KISS. In doubt nothing is moved and nothing is removed.
- **The original goes last.** At every moment one complete, compared copy exists, and an index says where.
- Test first, rows on both sides, throwaway folders, a throwaway `HOME`. bash 3.2, Git Bash and BSD tools must cope.
- Names and index cells are other people's text: print them through `dd_safe`.
- Short texts: one idea per bullet, no line over 400 characters, nothing said twice.

## Review focus
- A NAS that is not connected leaves an empty folder on the full drive.
- The connection breaks in the middle: during the copy, the comparison, the index update, the removal.
- The target is full. A name exists there, in another letter case too.
- A file changes while it is copied. A program writes into the entry.
- Names with blanks, a leading dash, a newline, `|`, `*`; an empty folder in the entry; an entry that is one single file.

## Task 1: the index column, free space, a drive that is not there
**Files:** `hooks/lib/data.sh`, `hooks/order-brief.sh`, `bin/cct-data`, `scripts/test-hooks.sh`.

- `dd_locate` also sets `DD_NAME`, the project's name (last part of the origin address, else the main checkout's name), also when `**Data folder**` is set.
- `dd_rows` prints a third field: `where`, empty when the column or the cell is missing. Columns are still found by their heading.
- `_dd_index`: a row with `where` = `archive` (any letter case) is not looked for here. Sets `DD_ARCHIVED` (their names), and `DD_BOTH`: rows marked `archive` whose entry is here too. Dates count for all rows. Another value in `where` counts as here.
- **Report:** `data folder: <path> (<size>, <free> free on this drive)`. Then the five largest entries, each with size, number of files and days since the last change, with the tools `--inventory` has (`_dd_scan`, `_dd_table`) and its time limit.
- **New sections of the report:** `in the archive`, `marked as archived, but also here`, and `unfinished copies` for `.part-*`, which are not "not in INDEX.md".
- **Little space:** `_dd_low` is true when the free space is under a tenth of the drive and under 100 GiB. `df -Pk` on the data folder; an unreadable answer is false. The line at session start then begins with `<free> free on this drive`.
- **A set `**Data folder**` that is not there:** `the data folder <path> is not there. Is its drive connected? For a new folder: cct-data --init`. The default folder keeps its text.

## Task 2: the archive place and moving
**Files:** new `hooks/lib/data-archive.sh`, sourced by `bin/cct-data` only; `hooks/lib/data.sh` where a check is shared; `scripts/test-hooks.sh`.

**The place.** `~/cct-data/archive-place` holds two lines: the path, and an id. The marker `.cct-archive` in the archive holds the same id.
- `--archive-to <folder>` wants an existing, writable folder with an absolute path: not in a repository, neither above nor below the data folder, and on another drive (first column of `df -P`).
- A marker that is there already is adopted; that is how two machines share one NAS. Otherwise it writes one with a new id.
- When a place is set already, only a folder whose marker has the same id is accepted.
- **Reachable** means: the folder is there and its marker has the id. Everything else reads as "not connected", and no command writes there.

**`--archive <entry>`,** in this order. Any failure stops with exit 1, says what is wrong and leaves the original alone:
1. The entry is the name of something directly in the data folder: not `INDEX.md`, not `tmp`, no `.part-*`, no symlink. It has a row, and the row does not say `archive`.
2. The place is reachable. Two lock folders `.archiving`, one in the data folder and one in `<place>/<DD_NAME>/`, are held for the whole run and name machine and process: two projects of one name, or two machines, never work on the same copy.
   A lock is taken over only when it is certainly of this system (machine id and process namespace) and its process is gone. Without a machine id none is. Every other lock is refused at once; the message names the holder and the folder to remove.
3. The entry holds no symlink, no special file, no repository, nothing mounted, nothing unreadable, and no running program uses it. The checks of `_dd_look` for this become one function that both use.
4. `<place>/<DD_NAME>/<entry>` does not exist, in no letter case, and the archive's index has no such row. The target has the entry's size plus 5 % free. The changes of both indexes are tried on a scratch copy.
5. Note path, size, rights, mtime and ctime of everything in the entry.
6. Copy with `cp -p` into a new folder of this run, `<place>/<DD_NAME>/.part-<machine>+<entry>.<random>`. No run uses or renames a part that is there already: the `cp` of a killed run may still write into it.
   If `cp -p` fails, the run says so and copies once more into another new part, without times and rights. Then `sync -f` on both drives; where `sync` has no `-f`, plain `sync`, which reports no write error.
7. Compare: the same folders, the same files, the same SHA-256 (`sha256sum`, else `shasum -a 256`; neither: refuse). A difference stops the run and is named. The copy is noted before it is read (paths, sizes, mtimes) and must read the same afterwards.
8. The note of step 5 is still true: only now the comparison is complete. The place is still reachable, and both locks are still held.
9. Rename the part to its name, never over something. The folder under the final name must be as noted in step 7. Write the row into the archive's `INDEX.md`, with the machine's name (`uname -n`). Then `sync` and all checks of step 11.
10. Set `where` to `archive` in the local index, through a new file and a rename. Only this cell changes; a missing column is added to the table. Read it back.
11. `sync`. Then once more: nothing uses the entry, the place is reachable, the locks are held, both indexes say the right thing, the copy is as noted in step 7 and the original as in step 5.
12. Only now remove the original, in a subshell that entered the data folder and checked where it is. What cannot be removed is named, exit 1.

**Its own part** is removed at the end of every run that stops, also by an interrupt, while the original still has every path it had at the start. Otherwise the part stays and is named: it may be the only copy.

**The original vanishes during the run,** removed by somebody else. Before step 8: the run stops and its part stays. After it, with the place reachable and the copy as compared: the indexes are finished, the copy keeps its name, and the run says so.

**Undo.**
- Whatever goes wrong between the steps 9 and 12, an interrupt too, is taken back: the mark here, the archive's row, and the copy goes back into its part if it is still as noted. The original counts, and the next run starts over. If the rename never happened, what has the final name, and its row, belong to somebody else and stay. What cannot be taken back is named, with the copy that counts.
- After a hard kill its part stays; the report and "not enough space" name it. Nothing is taken over by itself: the next message says which one counts and which one to remove.

**`--fetch <entry>`** is the same way back, with these differences:
- The row says `archive`, and the archive's row names this machine. For another machine it says who archived the entry and that it can be read there.
- Nothing with this name is here. The copy goes to `.part-<entry>.<random>` in the data folder.
- The local row is cleared before the archive's row and copy are removed. If the archive is gone after that, or the entry is changed here already, nothing is taken back: the entry here counts.

**Both:**
- They say what they do: `copying 1.2 G`, `comparing`, `archived: <entry>`. An interrupt says that the original is untouched, removes the locks and its own part.
- The report uses the place: `in the archive (<path>)`, or `in the archive, which is not connected`.
- An archived entry that is missing in a reachable archive is listed as missing. Rows inside an archived folder count as archived. Unfinished copies in a reachable archive are listed.

**Tests** use a stand-in for `df`, because the suite has one drive. The breaks of the review focus are made with stand-ins for `cp`, `mv`, `rm`, `sync` and the checksum tool, each at the step it names. After every one: a row that says `archive` means a complete copy there, an empty cell means a complete entry here.

## Task 3: rules, documents, release
- `AGENT_TEAM.md` in all six variants: an agent proposes entries and runs `--archive` or `--fetch` only after the user's yes for these entries, in the background when they are large. The size limit of the file may not go up.
- `README.md`, `docs/verification.md`, `docs/templates.md`, `docs/architecture.md`, `cct-data --help`: what is new, once each.
- `CHANGELOG.md`, version 7.8.0, `PROJECT_STATE.md`. Known gap to name: the comparison may read a file from this machine's memory instead of the NAS's disk.
- Full tests, whole-feature review, a real move between two drives of this server (`/dev/shm` and the disk). The NAS itself is tried with the user.
