# Potoo for Mac

A potoo is a bird with huge eyes that sits very still and watches.
The logo is its face: one eye is a removed line, the other an added line.
Edit `Resources/Potoo.svg` first; the PNG and the ICNS are made from it.
The bundle id stays `local.review.mac`, because the saved settings and the token belong to it.

The ten screens in the Stitch interface redesign export define the workspace.
Themes live in `Sources/Components/Theme.swift`: Tokyo Night (default), Cobalt Black, Ember, Catppuccin, GitHub and Rosé Pine, each dark and light.
A theme picks ten colors and the rest are blended from them, so every theme has the same contrast steps.
They override the colors in the Stitch export.
The app bundles its logo, Solar icons, Geist for the interface, DM Sans for headings and DM Mono for code.
Use DM Mono only for things you could paste into a terminal: code, paths, branches, hashes and queries.
Counts, sizes and times use Geist with fixed-width digits.
Keep the 48 pt title bar flat and the 32 pt status bar full width.
The window buttons are centered in that bar by `WindowDragArea`.
Switch modes with `ModeDock`, which floats over the bottom left corner and shows names under the pointer.
`StudioSplit` ends its sidebar above it, so it never covers a row.
`ActivityBar` is a 48 pt icon strip on the left edge of Viewer only: Files and Changes.
An icon opens its panel in the sidebar, and a click on the open one hides the sidebar.
Start with a 272 pt sidebar in Inbox and 280 pt in Review and Viewer.
Start in dark mode with split diffs, line numbers and 14 pt code.
Settings (⌘,) has six pages: General, Appearance, Code, Reviews, GitHub and Shortcuts.
It opens on the page you used last.
Your GitHub picture sits at the right end of the title bar and opens the GitHub page.
The default reviewer group only preselects members in the request menu.

## Code structure

Views draw and call a store; stores hold state and actions.
A store has no layout.
Only Inbox and Review are big enough to need one.
State that only one view needs, such as hover or typed text, stays in that view as `@ViewState`.
Each file has one main type and carries its name; small parts of one kind share a file, such as `Buttons.swift`.
File names must be unique across all folders, because the build compiles them as one module.

| Folder in `Sources` | Holds |
| --- | --- |
| `App` | The app itself: start, window and menu commands |
| `Screens` | The views, one folder each for Inbox, Review, Viewer and Settings |
| `Stores` | `InboxStore` and `ReviewStore`: the state and actions of those screens |
| `Components` | Parts every screen shares, with tokens, themes and Markdown |
| `Diff` | Parsing, drawing, coloring and selecting code |
| `GitHub` | Requests to GitHub and the types they return |
| `Git` | Reading local repositories |

## Components

Every screen is built from the parts in `Sources/Components`; tokens live in `Tokens.swift` and `Motion.swift` there.
Add or change a control there, never inside a screen.

| Token | Values |
| --- | --- |
| Space | 4, 8, 12, 16, 24 |
| Control height | 32, or 28 inside a card or header row |
| Text | 13 caption, 14 label, 15 body, 16 title |
| Icons | 12, 18, 24 or 36, so they land on whole pixels |
| Bars | 48 toolbar, 32 footer |
| Motion | `Motion.hover`, `quick` and `page`; off with Reduce Motion |
| Radius | 6 small, 10 control, 14 card or dropdown |

| Need | Use |
| --- | --- |
| Action | `StudioButton`, with `primary` for the one main action in a bar |
| Icon action | `IconButton` |
| Pick one of a few | `Segmented` |
| Switch between PRs and Viewer | `ModeDock` |
| Switch panel in Viewer | `ActivityBar` |
| Dropdown trigger and rows | `MenuFace`, `MenuRow`, `OptionList` |
| Sidebar row and heading | `ListRow`, `SectionHeader` |
| Search and jump dialog | `Palette` |
| Label, branch or hash, changes | `Tag`, `CodeTag`, `DiffStat` |
| Message, blank screen | `Notice`, `EmptyState` |
| Person or team | `Avatar`, with `picture` when GitHub gave one |
| Anything that scrolls | `ThinScroll`, not `ScrollView`; only the Viewer tab strip hides its bar |

Use sentence case for headings.
Use Solar Linear icons (480 Design, CC BY 4.0), never SF Symbols, and keep the credit in Settings.
The file names stay ours, so a new set only replaces the files in `Resources`.

## Calm by design

Each rule has a study behind it, and its limits are written down too.

| Rule | Why | Strength |
| --- | --- | --- |
| Round corners and round icons | People like curves more: [61 studies, g = 0.39](https://pmc.ncbi.nlm.nih.gov/articles/PMC10091794/). They do not [click more](https://arxiv.org/abs/2512.24521) | Good for liking, not for speed |
| `Glass` only on things that float, 82% tint, never behind code | The gloss and water idea [did not hold up in a retest](https://www.mdpi.com/2076-328X/11/4/44/htm), and glass [can hurt reading](https://www.nngroup.com/articles/glassmorphism/) | Taste, so it must cost nothing |
| Code stays visible in the comment panel | Split attention: [58 comparisons, g = 0.63](https://doi.org/10.1007/s10648-018-9435-9) | Strong, but from learning studies |
| A PR opens where you stopped | Cues [shorten the restart](https://www.microsoft.com/en-us/research/publication/evaluating-cues-for-resuming-interrupted-programming-tasks/) after an interruption | Good |
| Approving names the files not viewed | A bug in the last file had [64% lower odds](https://arxiv.org/abs/2208.04259) of being found, for one of two bug types | Good |
| Grey icons and counts in lists, Whole file only on the current file or under the pointer | [Clutter slows search](https://apps.dtic.mil/sti/pdfs/ADA517879.pdf) | Good |

The unread reminder stays away until one file is marked viewed, so people who skip the marks never learn to ignore it.

## Inbox

The sidebar opens My PRs, To review, Mentioned and saved filters.
Start a new filter with the plus beside My Filters.
The status menu decides which PRs you see: Open leaves drafts out, Draft shows only drafts, Closed leaves merged ones out.
A status typed in the search field, such as `is:closed`, counts only under Any state.
Use the top search field for keywords or [GitHub qualifiers](https://docs.github.com/en/search-github/searching-on-github/searching-issues-and-pull-requests) across accessible repositories.
For example, `repo:octo/studio is:open draft:false` includes other authors.
Click a condition to change it or use the cross to remove it.
Save a name, conditions, search text, state and sort order together.

| Group | Conditions |
| --- | --- |
| People | Author, reviewer requested, no reviewer, reviewed by, assignee, mentions |
| Status | CI checks, review state, drafts, conflicts, label, linked issue |
| Code | Repository, base branch, size, files changed, path |
| Time | Updated, opened, comment count, new commits since last opened |

The GitHub query shows the remote search.
Checked here shows the extra conditions applied to loaded pages.
Unknown data is excluded from filters that require it.
File paths are matched against the current names in the PR.
New commits compares the head with the last head opened on this Mac.
GitHub sorts before local filtering, so load another page to check more results.

## Tabs

Each PR opens in its own tab under the title bar, and Inbox is always the first one.
⌘-click a row to open it in a background tab.
A tab loads on its first visit and then stays alive, so switching keeps the scroll place, folds and typed text.
Coming back to a tab checks for new commits and says so, but never reloads by itself.
The amber number counts comments and replies that are not sent yet.
Tabs come back when Potoo starts, and closing one keeps its unsent text on this Mac.
Only the visible tab listens to the keyboard and to swipes.

## Stacks

A PR built on another open PR sits indented under it in the inbox, when both are in the list.
In a review, Stack lists the PRs below and above this one, with the first to merge on top.
A branch in a fork is never treated as a base.

## Notifications

Notifications in the sidebar lists the 50 newest unread GitHub notifications.
Click one to open the PR on its conversation, or on its files when a review was requested.
Issues and releases open in the browser.
Opening one marks it read on GitHub; the tick marks it read without opening.
The list loads at start, on refresh and when you open the page.
GitHub gives notifications only to classic tokens.

## Reviewer requests

Create and edit groups in the sidebar or save a selection in the request dropdown.
Groups stay on this Mac.
Select a PR’s request button or check several rows and use Request review.
Review lists the target PRs and selected handles before submission.
Use GitHub logins for people and organization/team slugs for teams.
Potoo verifies each repository’s teams and re-reads the PR before [requesting reviews](https://docs.github.com/en/rest/pulls/review-requests).
It skips the author, existing requests and stale or closed PRs.
Bulk requests are separate operations.
Check each result in the dropdown and verify unconfirmed requests on GitHub before retrying.

## Reading

The file sidebar shows changes as a tree.
Click a folder to fold it; a closed folder shows how many files it holds.
Folders with a single folder inside share one row.
Scroll through file diffs or open a whole file, conversation, commit list or PR description.
Click a line number to comment or drag over line numbers in the same section and on the same side of a diff.
Add to review keeps the comment on this Mac until you send the review; Comment now posts it alone.
Waiting comments sit under their line and survive quitting Potoo.
Suggest change puts the chosen lines in the comment, and the author can accept your edit with one click on GitHub.
Suggestions work on added and unchanged lines, not on removed ones.
Drag over code to select it across lines, double-click for a word, triple-click for a line, and Shift-click to extend.
⌘C copies the code without line numbers or diff markers.
In split view a selection stays on the side it started on.
Swipe sideways over code, or drag the bar under the diff, to read long lines.
All lines of a file move together and comments stay in place.
Diff code keeps its syntax colors; only the background and the line numbers show added or removed.
Conversation shows the saved GitHub diff snippet above each inline thread when available.
Viewed marks are shared with github.com.
GitHub clears a mark when a push changes that file.
A mark that can't be sent stays on this Mac and goes out when you reopen the PR.
The app rechecks the PR before [posting comments](https://docs.github.com/en/rest/pulls/comments) or [approving](https://docs.github.com/en/rest/pulls/reviews).
Reply text and the open comment panel are saved on this Mac as you type, and come back after a refresh or a restart.
Text of a waiting comment being edited is not saved until you press Save.
Lockfiles and generated files start folded and carry a Generated tag; Settings can turn the folding off.

New since your review is experimental.
It compares the PR's own patch at your last review with the patch now, so a rebase or a merge from main adds nothing.
It shows new lines with three lines around them and keeps the PR's line numbers, so comments still land in the right place.
Your last review is the newest one with a verdict or a summary, or the last one sent from Potoo.
A file taken out of the PR is not listed, and a line taken back shows only its neighbours.

## Checks

Checks lists every CI check on the latest commit, failed ones first, and refreshes every 20 seconds while one runs.
Log opens a GitHub Actions log at its first error; other services open in the browser.
Select across lines and press ⌘C to copy.
Run again restarts a failed job.
The token is never sent to the storage host that GitHub redirects logs to.

## Review and Viewer

The floating switch keeps the current PR and the read-only file viewer open independently.
Review reads the PR commit directly from GitHub.
In Viewer, press ⌘O, or click the repository in the bottom bar, to open one or more folders on this Mac.
A Git repository opens on its uncommitted changes: staged, unstaged and new files together, compared with the last commit.
They refresh every few seconds while on screen, so edits from an editor or terminal show up by themselves.
Files shows every file, and Changes goes back.
The bottom bar shows the repository, branch and worktree; click one to change it.
Right-click a repository in that list to show it in Finder or remove it.
Whole file opens a changed file in a tab.
Potoo never stages, discards or commits.
Local folders show files on disk, including uncommitted edits, and skip symbolic links and Git metadata.
For local Git repositories, open the repository root and use Worktree to browse an existing checkout.
Viewer remembers the selected worktree and never creates one.
Use Branch to check out a local branch in the selected folder.
If another worktree already has that branch, Viewer opens that worktree instead.
Checkout requires a clean worktree, including untracked files, and leaves submodules at their existing commits.
Press ⌘R after switching branches outside Viewer.
Expand folders or search paths to open files in tabs.
Previews support UTF-8 text up to 2 MB.
Right-click a repository and choose Remove from Viewer to forget it without deleting anything.

## Keyboard

| Keys | Action |
| --- | --- |
| ⌘K | Search GitHub in the inbox or jump to files, PRs and commands in a review |
| F / ⌘S | Add a condition or save a filter |
| ↑ / ↓ / Return | Navigate and open an inbox row |
| X / R | Select a row or open the reviewer dropdown |
| ⌘B | Switch between PRs and Viewer |
| ⌘1 to ⌘9 | Go to a tab; ⌘1 is the inbox |
| ⌘W | Close the tab |
| ⌘O | Open local folders in Viewer |
| ⌘P | Focus file search in Review or open the file picker in Viewer |
| ↑ / ↓ / Return / Esc | Move, open or dismiss in the Viewer file picker |
| J / K or ⌘⌥↓ / ⌘⌥↑ | Next or previous changed file |
| ⌘D | Toggle diff and file |
| V | Toggle viewed for the current change |
| C | Comment on the line under the pointer |
| ⌘C | Copy the selected code |
| ⌘Return | Add the comment to the review, or send the review |
| ⌘G | Suggest a change while writing a comment |
| ⌘[ / ⌘R / ⌘, | Back, refresh, settings |

## Approve and merge

The header shows only what the signed-in person can do.
Approve is hidden on your own PR, because GitHub refuses it.
It comes back after a new push, since the old approval was for older code.
Squash and merge needs write access; when GitHub would refuse, it is dimmed and its tooltip says why.
Review sends the summary, a verdict and all waiting comments in one request, so GitHub takes all of it or none.
Request changes needs a summary.
Approve opens the same panel when comments are waiting.
Approve and merge ask first and send the commit you are reading, so a commit you have not seen is never approved or merged.
Branches with a merge queue are merged on GitHub.
