# An archive for data: design (B-55, v7.8.0)

Status: approved by the user on 2026-12-27. Extends the [data design](2026-12-27-data-design.md) of v7.7.0.

**Why.** A project that analyses a lot fills the drive. It happened in one project, and the data had to go to another place by hand. With v7.7.0 only the whole data folder can lie elsewhere. Moved parts show as "missing", nothing warns when the drive gets full, and a drive that is not connected reads as "no data folder".

**Goal.** Large data can move to a NAS or a second drive and come back, without losing any and without forgetting where it is.

```mermaid
flowchart LR
  F["The drive gets full:<br/>a line at session start"] --> L["cct-data lists<br/>the largest entries"]
  L --> U{"You choose"}
  U -->|"archive"| A["copy, compare,<br/>then remove here"]
  U -->|"not needed"| X["you delete it"]
  A --> I["The index says:<br/>in the archive"]
  I -->|"needed again"| B["cct-data --fetch:<br/>the same way back"]
```

## 1. One archive place per machine
- `cct-data --archive-to <folder>` sets it once, for all projects of this machine. The PC may use a drive letter and the server a mounted folder; both can mean the same NAS.
- It must be on another drive. A later change is accepted only when the marker of the old archive is in the new place; the entries themselves are not checked.
- Each project gets `<folder>/<project>/`, with its own `INDEX.md`. The row of an entry goes along, with the name of the machine, so the archive explains itself, also after a new installation.
- Another machine can read an entry there. Only the machine that archived it brings it back, so that no index goes wrong.
- The command puts a small marker file there. **No marker, no move:** without it, a NAS that is not connected would look like an empty folder, and the data would land on the full drive again.

## 2. The index keeps everything
- `INDEX.md` gets a column `where`: empty means here, `archive` means moved. Old indexes stay valid; the first move adds the column.
- An entry is always in exactly one of the two places.
- NAS not connected: `cct-data` says "3 entries are in the archive, which is not connected". It never calls them missing.
- "Keep until" counts for archived entries too. They are listed, never deleted.

## 3. Moving
| Command | What it does |
|---|---|
| `cct-data --archive <entry>` | copies it, compares every file by checksum, then removes the original |
| `cct-data --fetch <entry>` | the same in the other direction |

- **It refuses** when the entry has no row in the index, a program uses it, it changed during the copy, the target has too little space, or the name exists there already. Nothing is ever overwritten.
- **It also refuses** an entry with links or a git repository in it, because a NAS often cannot store them faithfully.
- **Broken off?** The original is still there, and the next call starts with a fresh copy. Decided by the user on 2026-12-27 after the safety review: two runs must never share an unfinished copy.
- **Large data takes time:** it is read twice, so 150 GB over a gigabit network take about an hour. It can run in the background.
- **Who decides:** an agent proposes entries and runs the command only after your yes for these entries.
- Data in the archive can also be read there directly, without fetching it.

## 4. A warning before the drive is full
- `cct-data` always shows the free space, and the five largest entries with the date of their last change.
- One line at session start when less than a tenth of the drive is free, at most 100 GB: `data: 40 GB free on this drive (cct-data shows the largest entries)`.
- Nothing is moved by itself.

## 5. A whole data folder on another drive
- When `**Data folder**` is set and the folder is not there, `cct-data` asks whether the drive is connected. Today it proposes to create a new folder.

## Consequences
- **An archive is not a backup.** After the move the NAS holds the only copy. If it has no mirrored disks, a broken disk loses the data.
- About 800 lines more in `cct-data`: 670 for the archive place and the moving, the rest for the report. They delete originals. So the part gets its own review, and tests with a broken connection and a full target.

## Considered and dropped
- **Only a rule, moving by hand:** no code, but nobody compares the copy, and the index cannot tell "archived" from "lost".
- **Links from the data folder to the NAS:** a dead link looks like data, and Windows needs special rights for links.
- **Everything on the NAS:** possible since v7.7.0, but analyses run slowly and nothing works without the network.
- **Moving by age, without asking:** an old save game can be the one that is needed next.
- **Packing into one file:** saves time with many small files, but then nothing can be read in place. Who wants it packs the entry first.

## Done when
- One real entry has gone to the NAS and back, on the PC and on the server if both reach it, with equal checksums.
- With the NAS disconnected, nothing is moved and nothing is called missing.

## Answered by the user
- The NAS has mirrored disks. The PC and the server should both reach it; the paths are set when it is tried.
