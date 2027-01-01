.pragma library

// The logic of the widget, with no QML in it so that node can run it: reading the feed, the state of the bar, the texts of the card
// and the commands it sends. The feed is a file any program of the user's could have written, so nothing in it is trusted: every
// value is checked, cut to a length and given a default before a view sees it.

var APP = "dev.gitatlas.GitAtlas"
var MAX_TEXT = 300
var MAX_MESSAGE = 20000
var STALE_MS = 150000
var CAPS = { pulls: 8, threads: 6, repos: 8, files: 40, commits: 30, activities: 8, refs: 4, conflicts: 40, lanes: 12 }
var TINTS = ["alert", "running", "info", "success"]
var GROUPS = [
  { key: "conflicted", label: n_("Conflicted") },
  { key: "staged", label: n_("Staged") },
  { key: "changed", label: n_("Changed") },
  { key: "untracked", label: n_("Untracked") }
]

// The words of the card. A sentence is written whole in English with {name} places for what changes in it; the host of the widget hands
// over what turns it into the language of the user, and without one the English stays. n_ only marks a text that is translated where
// it is shown, so that the tool that collects the texts finds it. Each part of the host that holds catalogs adds its translator under a
// token of its own and takes it away when it goes (a bar on a screen that is unplugged); the latest one still there is used.
var translators = []

function removeTranslator(token) {
  translators = translators.filter(function (item) { return item.token !== token })
}

function addTranslator(token, one, many) {
  removeTranslator(token)
  if (typeof one === "function") translators.push({ token: token, one: one, many: typeof many === "function" ? many : null })
}

/// For a host with one translator for good (Plasma, GNOME): it replaces any other; without arguments the English comes back.
function setTranslator(one, many) {
  translators = []
  addTranslator("host", one, many)
}

function translateOne(text) {
  var found = translators.length ? translators[translators.length - 1] : null
  return found ? found.one(text) : text
}

function translateMany(one, many, n) {
  var found = translators.length ? translators[translators.length - 1] : null
  return found && found.many ? found.many(one, many, n) : (n === 1 ? one : many)
}

function n_(text) { return text }

function fill(text, values) {
  return String(text).replace(/\{(\w+)\}/g, function (whole, name) {
    return values && Object.prototype.hasOwnProperty.call(values, name) ? String(values[name]) : whole
  })
}

function tr(text, values) { return fill(translateOne(text), values) }

/// The text for a count: its singular and plural forms are both written out, {count} stands for the number.
function trn(n, one, many, values) {
  var all = { count: n }
  for (var name in values) all[name] = values[name]
  return fill(translateMany(one, many, n), all)
}

function text(value, max) {
  if (typeof value !== "string") return ""
  return value.length > (max || MAX_TEXT) ? value.slice(0, (max || MAX_TEXT) - 1) + "…" : value
}

function count(value) {
  return typeof value === "number" && isFinite(value) && value >= 0 ? Math.floor(value) : 0
}

function list(value, cap, each) {
  if (!Array.isArray(value)) return []
  var out = []
  for (var i = 0; i < value.length && out.length < cap; i++) {
    var item = value[i]
    if (item && typeof item === "object") out.push(each(item))
  }
  return out
}

function optional(value) {
  return typeof value === "string" && value !== "" ? text(value) : ""
}

function activity(item) {
  return {
    id: text(item.id),
    kind: text(item.kind, 40),
    repo: text(item.repo, 80),
    repoPath: optional(item.repoPath),
    title: text(item.title, 120),
    subtitle: text(item.subtitle, 200),
    icon: text(item.icon, 20),
    count: optional(item.count),
    tint: TINTS.indexOf(item.tint) >= 0 ? item.tint : "info",
    urgency: count(item.urgency),
    until: typeof item.until === "number" ? item.until : 0,
    body: item.body && typeof item.body === "object" ? item.body : {}
  }
}

function repo(item) {
  return {
    name: text(item.name, 80),
    path: text(item.path, 1000),
    branch: optional(item.branch),
    ahead: count(item.ahead),
    behind: count(item.behind),
    changes: count(item.changes),
    staged: count(item.staged),
    headHash: optional(item.headHash),
    headSubject: optional(item.headSubject),
    fetchedAt: typeof item.fetchedAt === "number" ? item.fetchedAt : 0,
    operation: optional(item.operation),
    step: count(item.step),
    total: count(item.total),
    failure: optional(item.failure),
    prNumber: count(item.prNumber),
    prReview: optional(item.prReview),
    conflicts: Array.isArray(item.conflicts) ? item.conflicts.slice(0, CAPS.conflicts).map(function (path) { return text(path, 1000) }) : [],
    files: list(item.files, CAPS.files, function (file) {
      return {
        path: text(file.path, 1000),
        group: GROUPS.some(function (g) { return g.key === file.group }) ? file.group : "changed",
        status: typeof file.status === "string" ? file.status.slice(0, 1) : "",
        additions: typeof file.additions === "number" ? count(file.additions) : -1,
        deletions: typeof file.deletions === "number" ? count(file.deletions) : -1
      }
    }),
    commits: list(item.commits, CAPS.commits, function (commit) {
      return {
        hash: text(commit.hash, 64),
        subject: text(commit.subject, 200),
        author: text(commit.author, 80),
        time: typeof commit.time === "number" ? commit.time : 0,
        refs: Array.isArray(commit.refs) ? commit.refs.slice(0, CAPS.refs).map(function (ref) { return text(ref, 60) }) : [],
        column: count(commit.column),
        color: count(commit.color),
        merge: commit.merge === true,
        lanes: lanes(commit.lanes)
      }
    })
  }
}

/// The lines of a graph row as [kind, from, to, color, dashed] lists: kind 0 runs through, 1 comes into the dot, 2 leaves it.
function lanes(value) {
  if (!Array.isArray(value)) return []
  return value.slice(0, CAPS.lanes).filter(function (piece) { return Array.isArray(piece) && piece.length >= 4 }).map(function (piece) {
    return {
      kind: piece[0] === 1 || piece[0] === 2 ? piece[0] : 0,
      from: count(piece[1]) > 40 ? 40 : count(piece[1]),
      to: count(piece[2]) > 40 ? 40 : count(piece[2]),
      color: typeof piece[3] === "number" && piece[3] >= 0 ? Math.floor(piece[3]) : 0,
      dashed: piece[4] === 1
    }
  })
}

// The app writes a few kilobytes and every list is capped below; a file past this is not a feed.
var FEED_MAX_BYTES = 4 * 1024 * 1024

// What runs once the path is in $p: only a regular file, never past FEED_MAX_BYTES by more than one byte, and `timeout` ends a stalled
// read. A file of any size, an endless device or a pipe nobody writes to cannot fill or hold up the shell. It holds no single quote.
var FEED_READ_BODY = '[ -f "$p" ] || exit 3; exec timeout 2 head -c ' + (FEED_MAX_BYTES + 1) + ' -- "$p"'

/// The command that reads the feed. The path is an argument, never part of the script.
function feedReadCommand(path) {
  return ["sh", "-c", 'p=$1; ' + FEED_READ_BODY, "sh", String(path)]
}

/// The same read as one line for a shell that expands the path itself (the Plasma widget): `pathWord` is a shell word, quoted already.
function feedReadLine(pathWord) {
  return "p=" + pathWord + "; " + FEED_READ_BODY
}

/// The feed that command printed, given its size in bytes and its text: null when it was too big or is not a feed.
function readFeed(bytes, raw) {
  if (typeof bytes !== "number" || bytes > FEED_MAX_BYTES) return null
  return parseFeed(raw)
}

/// The bytes a string takes in UTF-8: a lone half of a surrogate pair takes three, as it does when it is encoded.
function utf8Length(text) {
  var bytes = 0
  for (var i = 0; i < text.length; i++) {
    var code = text.charCodeAt(i)
    if (code < 0x80) bytes += 1
    else if (code < 0x800) bytes += 2
    else if (code >= 0xd800 && code < 0xdc00 && i + 1 < text.length && text.charCodeAt(i + 1) >= 0xdc00 && text.charCodeAt(i + 1) < 0xe000) {
      bytes += 4
      i++
    } else bytes += 3
  }
  return bytes
}

/// readFeed for a reader that gets the text and not the bytes (the Plasma widget and the GNOME extension).
function readFeedText(text) {
  if (typeof text !== "string" || text.length > FEED_MAX_BYTES) return null
  return readFeed(utf8Length(text), text)
}

/// The feed as the views read it, or null when the text is not a feed this widget knows (another version, not JSON).
function parseFeed(raw) {
  var data
  try { data = JSON.parse(String(raw || "")) } catch (e) { return null }
  if (!data || typeof data !== "object" || data.version !== 1) return null
  var needs = data.needs || {}
  var inbox = data.inbox || {}
  return {
    running: data.running === true,
    // The user turned the widget off in the app's Settings: it hides itself while the app says so.
    widget: data.widget !== false,
    signedIn: data.signedIn === true,
    login: optional(data.login),
    generatedAt: typeof data.generatedAt === "string" ? Date.parse(data.generatedAt) || 0 : 0,
    needs: { total: count(needs.total), reviews: count(needs.reviews), failing: count(needs.failing), changesRequested: count(needs.changesRequested) },
    inbox: { unread: count(inbox.unread), reviewRequested: count(inbox.reviewRequested), ciFailures: count(inbox.ciFailures) },
    pulls: list(data.pulls, CAPS.pulls, function (pull) {
      return {
        number: count(pull.number), title: text(pull.title, 200), repo: text(pull.repo, 120), url: text(pull.url, 500),
        author: text(pull.author, 80), section: pull.section === "review" ? "review" : "mine", checks: text(pull.checks, 20),
        review: text(pull.review, 30), updatedAt: text(pull.updatedAt, 30)
      }
    }),
    threads: list(data.threads, CAPS.threads, function (thread) {
      return {
        id: text(thread.id, 100), repo: text(thread.repo, 120), title: text(thread.title, 200), reason: text(thread.reason, 40),
        subjectType: text(thread.subjectType, 40), unread: thread.unread === true, updatedAt: text(thread.updatedAt, 30), url: text(thread.url, 500)
      }
    }),
    activities: list(data.activities, CAPS.activities, activity),
    repos: list(data.repos, CAPS.repos, repo)
  }
}

/// Whether the app is there to answer: it says it runs and its last write is recent (a crash leaves "running" true).
function isLive(feed, nowMs) {
  return !!feed && feed.running && feed.generatedAt > 0 && nowMs - feed.generatedAt < STALE_MS
}

/// What the bar shows: "away" when the app is not there, "rest" with the count of what needs the user, "pill" with the two most
/// urgent activities (the left one speaks, the right one is only an icon and a count).
function barState(feed, live) {
  if (!feed || !live) return { mode: "away", count: 0, left: null, right: null, text: "", alert: false }
  if (!feed.widget) return { mode: "hidden", count: 0, left: null, right: null, text: "", alert: false }
  var found = feed.activities
  if (found.length === 0) return { mode: "rest", count: feed.needs.total, left: null, right: null, text: "", alert: false }
  var left = found[0]
  return {
    mode: "pill",
    count: feed.needs.total,
    left: left,
    right: found.length > 1 ? found[1] : null,
    text: left.subtitle ? left.title + " · " + left.subtitle : left.title,
    alert: left.tint === "alert"
  }
}

function tooltip(feed, state) {
  if (state.mode === "away") return tr("Git Atlas is not running")
  if (state.mode === "pill") return state.text
  var n = feed.needs
  if (n.total === 0) return tr("Nothing needs you")
  var parts = []
  if (n.reviews) parts.push(trn(n.reviews, "{count} review asked", "{count} reviews asked"))
  if (n.failing) parts.push(trn(n.failing, "{count} pull request failing", "{count} pull requests failing"))
  if (n.changesRequested) parts.push(tr("{count} with changes requested", { count: n.changesRequested }))
  if (feed.inbox.unread) parts.push(tr("{count} unread", { count: feed.inbox.unread }))
  return trn(n.total, "{count} thing needs you", "{count} things need you") + (parts.length ? ": " + parts.join(", ") : "")
}

function ago(seconds) {
  if (!(seconds >= 0)) return ""
  if (seconds < 60) return tr("just now")
  if (seconds < 3600) return tr("{count} min ago", { count: Math.floor(seconds / 60) })
  if (seconds < 86400) return tr("{count} h ago", { count: Math.floor(seconds / 3600) })
  return tr("{count} d ago", { count: Math.floor(seconds / 86400) })
}

// The words of the tooltips. Each says what the thing under the pointer is, from what the feed holds: nothing is made up, and a
// value the feed does not give leaves its line out.

function checksWords(state) {
  if (state === "success") return tr("All checks passed")
  if (state === "failure") return tr("Some checks failed")
  if (state === "pending") return tr("Checks are running")
  return tr("No checks on this pull request")
}

// The glyph of a pull request's checks. The state is in its shape as well as its colour: a tick, a cross, or a ring of dots while they
// run or when there are none, as the macOS app draws them.
function checksIcon(state) {
  if (state === "success") return "passed"
  if (state === "failure") return "failed"
  return "dotted"
}

function reviewWords(state) {
  if (state === "approved") return tr("Approved")
  if (state === "changesRequested") return tr("Changes requested")
  if (state === "required") return tr("Review required")
  return ""
}

var REASONS = {
  review_requested: n_("You were asked to review it"), mention: n_("You were mentioned"), team_mention: n_("Your team was mentioned"),
  assign: n_("It was assigned to you"), author: n_("You opened it"), comment: n_("Someone commented"), ci_activity: n_("A check run finished"),
  state_change: n_("Its state changed"), subscribed: n_("You are watching it"), manual: n_("You subscribed to it"), invitation: n_("You were invited"),
  security_alert: n_("A security alert"), security_advisory_credit: n_("You were credited in a security advisory")
}

function reasonWords(reason) { return REASONS[reason] ? tr(REASONS[reason]) : String(reason || "").replace(/_/g, " ") }

var SUBJECTS = {
  PullRequest: n_("Pull request"), Issue: n_("Issue"), Commit: n_("Commit"), Release: n_("Release"), Discussion: n_("Discussion"),
  CheckSuite: n_("Check suite")
}

/// How long ago something was updated, as words, or "" when the date is not one; `capital` asks for the sentence form that starts a line.
function updated(iso, nowMs, capital) {
  var at = Date.parse(iso)
  if (isNaN(at)) return ""
  var when = ago(Math.max(0, (nowMs - at) / 1000))
  return capital ? tr("Updated {when}", { when: when }) : tr("updated {when}", { when: when })
}

/// The four tooltips of a row of the Pulls tab: the checks icon, the number, the title and the repository with its author.
function pullTips(pull, nowMs) {
  var review = reviewWords(pull.review)
  var when = updated(pull.updatedAt, nowMs)
  return {
    checks: checksWords(pull.checks) + (review ? "\n" + review : ""),
    number: pull.repo ? tr("Pull request #{number} in {repo}", { number: pull.number, repo: pull.repo }) : tr("Pull request #{number}", { number: pull.number }),
    title: pull.title + (pull.author || when ? "\n" + [pull.author ? tr("By {author}", { author: pull.author }) : "", when].filter(Boolean).join(", ") : ""),
    meta: (pull.repo ? tr("Repository {repo}", { repo: pull.repo }) : "") + (pull.author ? "\n" + tr("Opened by {author}", { author: pull.author }) : "")
  }
}

/// The tooltips of a row of the Graph tab: the subject, whole, with the short hash, and the author with how long ago.
function commitTips(commit, nowMs) {
  var when = commit.time > 0 ? ago(Math.max(0, (nowMs - commit.time * 1000) / 1000)) : ""
  return {
    subject: commit.subject + (commit.hash ? "\n" + commit.hash.slice(0, 7) : ""),
    meta: tr("By {author}", { author: commit.author }) + (when ? "\n" + when : "")
  }
}

/// The tooltips of a row of the Inbox tab: the dot, the title and the repository with the reason.
function threadTips(thread, nowMs) {
  var kind = SUBJECTS[thread.subjectType] ? tr(SUBJECTS[thread.subjectType]) : ""
  var when = updated(thread.updatedAt, nowMs, true)
  return {
    dot: thread.unread ? tr("Unread") : tr("Read"),
    title: thread.title + (kind ? "\n" + (thread.repo ? tr("{kind} in {repo}", { kind: kind, repo: thread.repo }) : kind) : ""),
    meta: reasonWords(thread.reason) + (when ? "\n" + when : "")
  }
}

var KIND_WORDS = {
  operation: n_("Git stopped half way and waits for you to finish it"), push: n_("A push is running"), sync: n_("A fetch or a pull is running"),
  checks: n_("Checks on one of your pull requests"), merged: n_("A pull request was merged"), reviewRequested: n_("Someone asked you to review a pull request")
}

/// The tooltips of a pill of the card: its icon, its count and its text.
function activityTips(activity) {
  var count = ""
  var body = activity.body || {}
  if (activity.count && activity.kind === "operation") count = trn(parseInt(activity.count, 10) || 0, "{count} file in conflict", "{count} files in conflict")
  else if (activity.count && activity.kind === "checks" && typeof body.passed === "number") count = checksFinished(body)
  return {
    icon: KIND_WORDS[activity.kind] ? tr(KIND_WORDS[activity.kind]) : activity.title,
    count: count,
    text: activity.title + (activity.subtitle ? "\n" + activity.subtitle : "") + (activity.repo ? "\n" + tr("In {repo}", { repo: activity.repo }) : "")
  }
}

/// "4 of 6 checks finished", with ", 1 failed" when some did: how far the checks of a pull request are.
function checksFinished(body) {
  var done = body.passed + (body.failed || 0)
  var values = { done: done, total: done + (body.pending || 0), failed: body.failed || 0 }
  return body.failed ? tr("{done} of {total} checks finished, {failed} failed", values) : tr("{done} of {total} checks finished", values)
}

function two(n) { return (n < 10 ? "0" : "") + n }

/// "12 s", "1 min 05 s" or "1 h 02 min": how long something has run, from when it began.
function elapsedText(startedMs, nowMs) {
  if (!(startedMs > 0) || !(nowMs >= startedMs)) return ""
  var seconds = Math.floor((nowMs - startedMs) / 1000)
  if (seconds < 60) return tr("{seconds} s", { seconds: seconds })
  var minutes = Math.floor(seconds / 60)
  if (minutes < 60) return tr("{minutes} min {seconds} s", { minutes: minutes, seconds: two(seconds % 60) })
  return tr("{hours} h {minutes} min", { hours: Math.floor(minutes / 60), minutes: two(minutes % 60) })
}

/// What the card shows under the pills for the most urgent activity that is not a stopped operation (that one has a block of its own):
/// its icon and tint, up to three lines, a bar of the checks by outcome, and when it began if it runs and counts up.
function leadView(activities) {
  var item = null
  for (var i = 0; i < activities.length && !item; i++) if (activities[i].kind !== "operation") item = activities[i]
  if (!item) return null
  var body = item.body || {}
  var view = { id: item.id, kind: item.kind, icon: item.icon, tint: item.tint, title: item.title, lines: [], bar: [], startedAt: 0, args: activityArgs(item), words: "" }
  var number = typeof body.number === "number" ? "#" + body.number + " " : ""
  if (item.kind === "checks") {
    view.lines.push(number + text(body.title, 120))
    view.lines.push(text(body.repo, 80))
    if (typeof body.passed === "number") {
      view.bar = [{ tint: "success", n: body.passed }, { tint: "alert", n: body.failed || 0 }, { tint: "running", n: body.pending || 0 }]
      view.words = item.icon === "passed" ? tr("{count} of {total} checks passed", { count: body.passed, total: body.passed }) : checksFinished(body)
    }
  } else if (item.kind === "push" || item.kind === "sync") {
    var from = text(body.branch, 120)
    var remote = text(body.remote, 80)
    var route = item.kind === "push" ? "{branch} to {remote}" : "{branch} from {remote}"
    view.lines.push(item.subtitle || (remote ? tr(route, { branch: from, remote: remote }) : from))
    view.startedAt = typeof body.startedAt === "number" ? body.startedAt : 0
  } else {
    view.lines.push(number + text(body.title, 120))
    var who = text(body.author, 60)
    var branch = text(body.branch, 80)
    var detail = [who ? tr("by {author}", { author: who }) : "", branch, text(body.repo, 80)].filter(function (word) { return word !== "" })
    view.lines.push(detail.join(" · "))
  }
  view.lines = view.lines.filter(function (line) { return line !== "" })
  return view
}

var OPERATION_FILES = 5
var OPERATION_SEGMENTS = 40

/// One word for each step of a rebase: done, the one git stopped at (stuck while files are in conflict), and the ones to come.
function segmentStates(step, total, stuck) {
  var out = []
  for (var i = 1; i <= total; i++) out.push(i < step ? "done" : i === step ? (stuck ? "stuck" : "now") : "todo")
  return out
}

function baseName(path) {
  var at = path.lastIndexOf("/")
  return at < 0 ? path : path.slice(at + 1)
}

// A whole sentence for each operation, under git's name for it: the word does not slot into every language.
var OPERATION_WORDS = {
  merge: { title: n_("A merge is in progress"), proceed: n_("Continue the merge"), abort: n_("Abort merge"), hint: n_("Abort the merge. Git Atlas asks first.") },
  rebase: { title: n_("A rebase is in progress"), proceed: n_("Continue the rebase"), abort: n_("Abort rebase"), hint: n_("Abort the rebase. Git Atlas asks first.") },
  "cherry-pick": { title: n_("A cherry-pick is in progress"), proceed: n_("Continue the cherry-pick"), abort: n_("Abort cherry-pick"), hint: n_("Abort the cherry-pick. Git Atlas asks first.") },
  revert: { title: n_("A revert is in progress"), proceed: n_("Continue the revert"), abort: n_("Abort revert"), hint: n_("Abort the revert. Git Atlas asks first.") }
}

/// What the card shows for the operation git is stopped in, in the repository it shows, cut to sizes the card can hold; null when
/// nothing is stopped there. The steps come as segments for a rebase of up to 40 steps and as one bar beyond that.
function operationView(feed, repoItem) {
  if (!feed || !repoItem || !Object.prototype.hasOwnProperty.call(OPERATION_WORDS, repoItem.operation)) return null
  var words = OPERATION_WORDS[repoItem.operation]
  var body = {}
  for (var i = 0; i < feed.activities.length; i++) {
    var item = feed.activities[i]
    if (item.kind === "operation" && item.repoPath === repoItem.path && item.body) body = item.body
  }
  var conflicts = repoItem.conflicts
  var stuck = conflicts.length > 0
  var step = repoItem.step
  var total = repoItem.total
  var onto = text(body.onto, 80)
  var parts = []
  var capped = conflicts.length >= CAPS.conflicts
  if (total > 1) parts.push(onto ? tr("Step {step} of {total}, onto {onto}.", { step: step, total: total, onto: onto }) : tr("Step {step} of {total}.", { step: step, total: total }))
  if (!stuck) parts.push(tr("No file is in conflict."))
  else if (capped) parts.push(tr("{count} or more files in conflict.", { count: CAPS.conflicts }))
  else parts.push(trn(conflicts.length, "{count} file in conflict.", "{count} files in conflict."))
  if (stuck) parts.push(tr("Resolve them in your editor, then stage them."))
  return {
    kind: repoItem.operation,
    title: tr(words.title),
    continueTip: tr(words.proceed),
    abortLabel: tr(words.abort),
    abortTip: tr(words.hint),
    repoPath: repoItem.path,
    step: step,
    total: total,
    segments: total > 1 && total <= OPERATION_SEGMENTS ? segmentStates(step, total, stuck) : [],
    fraction: total > OPERATION_SEGMENTS ? Math.max(0, Math.min(1, (step - 1) / total)) : 0,
    stuck: stuck,
    stoppedHash: text(body.stoppedHash, 12),
    stoppedSubject: text(body.stoppedSubject, 120),
    detail: parts.join(" "),
    files: conflicts.slice(0, OPERATION_FILES).map(function (path) {
      var name = baseName(path)
      return { path: path, name: name, dir: path.slice(0, path.length - name.length).replace(/\/$/, "") }
    }),
    more: Math.max(0, conflicts.length - OPERATION_FILES),
    canContinue: !stuck
  }
}

/// The repository the card shows: the one that was asked for by path, else the first with an operation stopped, else the first.
function pickRepo(feed, path) {
  if (!feed || feed.repos.length === 0) return null
  for (var i = 0; i < feed.repos.length; i++) if (feed.repos[i].path === path) return feed.repos[i]
  for (var j = 0; j < feed.repos.length; j++) if (feed.repos[j].operation) return feed.repos[j]
  return feed.repos[0]
}

var TABS = ["Graph", "Changes", "Pulls", "Inbox"]
var TAB_LABELS = { Graph: n_("Graph"), Changes: n_("Changes"), Pulls: n_("Pulls"), Inbox: n_("Inbox") }

function tabLabel(tab) { return TAB_LABELS[tab] ? tr(TAB_LABELS[tab]) : tab }

function badge(feed, tab, repoItem) {
  if (!feed) return 0
  if (tab === "Changes") return repoItem ? repoItem.changes : 0
  if (tab === "Pulls") return feed.needs.reviews + feed.needs.failing + feed.needs.changesRequested
  if (tab === "Inbox") return feed.inbox.unread
  return 0
}

/// The line under the header, as the apps have it: what is shown, in numbers, before the table.
function statusLine(tab, feed, repoItem, nowMs) {
  if (!feed) return ""
  if (tab === "Pulls") {
    if (!feed.signedIn) return tr("Sign in to GitHub in Git Atlas to see pull requests")
    return tr("{count} waiting for your review", { count: feed.needs.reviews }) + " · " + tr("{count} of yours failing", { count: feed.needs.failing })
  }
  if (tab === "Inbox") {
    if (!feed.signedIn) return tr("Sign in to GitHub in Git Atlas to see notifications")
    return tr("{count} unread", { count: feed.inbox.unread }) + " · " + trn(feed.inbox.reviewRequested, "{count} review request", "{count} review requests")
  }
  if (!repoItem) return tr("No repository is open in Git Atlas")
  if (tab === "Graph") {
    var head = repoItem.headHash ? repoItem.headHash.slice(0, 7) + (repoItem.headSubject ? " " + repoItem.headSubject : "") : tr("no commits yet")
    return (repoItem.branch || tr("detached HEAD")) + " · " + head
  }
  var bits = [trn(repoItem.changes, "{count} change", "{count} changes"), tr("{count} staged", { count: repoItem.staged })]
  if (repoItem.ahead) bits.push(tr("{count} ahead", { count: repoItem.ahead }))
  if (repoItem.behind) bits.push(tr("{count} behind", { count: repoItem.behind }))
  if (repoItem.fetchedAt > 0) bits.push(tr("fetched {when}", { when: ago((nowMs - repoItem.fetchedAt) / 1000) }))
  return bits.join(" · ")
}

/// Why the Commit button is off, as the commit box of the apps says it; empty when it may be pressed.
function commitReason(repoItem, message, amend) {
  if (!repoItem) return tr("No repository is open.")
  if (!amend && String(message).trim() === "") return tr("Enter a commit message.")
  if (!amend && repoItem.staged === 0) return tr("Nothing is staged. Stage some changes first.")
  if (String(message).length > MAX_MESSAGE) return tr("The message is too long.")
  return ""
}

/// The files of a repository in the groups of the Changes list, each with its rows; a group with none is left out.
function groupedFiles(repoItem) {
  if (!repoItem) return []
  var out = []
  for (var i = 0; i < GROUPS.length; i++) {
    var rows = repoItem.files.filter(function (file) { return file.group === GROUPS[i].key })
    if (rows.length) out.push({ key: GROUPS[i].key, label: tr(GROUPS[i].label), rows: rows })
  }
  return out
}

/// A string as GVariant text: JSON's own escapes are GVariant's. A character GVariant cannot hold (NUL, a lone surrogate) is dropped.
function gv(value) {
  var source = String(value)
  var out = ""
  for (var i = 0; i < source.length; i++) {
    var unit = source.charCodeAt(i)
    if (unit === 0) continue
    if (unit >= 0xd800 && unit <= 0xdbff) {
      var next = source.charCodeAt(i + 1)
      if (next >= 0xdc00 && next <= 0xdfff) {
        out += source[i] + source[i + 1]
        i++
      }
      continue
    }
    if (unit >= 0xdc00 && unit <= 0xdfff) continue
    out += source[i]
  }
  return JSON.stringify(out)
}

function action(name, parameter) {
  var argv = ["gapplication", "action", APP, name]
  if (parameter !== undefined) argv.push(parameter)
  return argv
}

function stageArgs(repoPath, file, stage) { return action("repo-stage", "(" + gv(repoPath) + ", " + gv(file) + ", " + (stage ? "true" : "false") + ")") }
function commitArgs(repoPath, message, amend) {
  return action("repo-commit", "(" + gv(repoPath) + ", " + gv(String(message).slice(0, MAX_MESSAGE)) + ", " + (amend ? "true" : "false") + ")")
}
function continueArgs(repoPath) { return action("continue-operation", gv(repoPath)) }
function abortArgs(repoPath) { return action("abort-operation", gv(repoPath)) }
function threadArgs(id, mute) { return action("thread-done", "(" + gv(id) + ", " + (mute ? "true" : "false") + ")") }
// What a click asks the app to show: a kind and a value, as one line the app splits at the first bar.
function noticeArgs(kind, value) { return action("notice", gv(kind + "|" + value)) }
function plainArgs(name) { return action(name) }

/// What a click on an activity asks the app to show, or null when there is nothing safe to ask for: a stopped operation shows the
/// changes, a push the graph, a pull request its page only when the address is an https one.
function activityArgs(item) {
  if (!item) return null
  if (item.kind === "operation" && item.repoPath) return noticeArgs("changes", item.repoPath)
  if (item.kind === "push" && item.repoPath) return noticeArgs("graph", item.repoPath)
  var url = item.body && typeof item.body.url === "string" ? item.body.url : ""
  if (url.indexOf("https://") === 0 && url.length <= 500) return noticeArgs("pull", url)
  return null
}
function startArgs() { return ["gapplication", "launch", APP] }

// The menu of a row: what the app's own menu of that row offers, as far as a card can do it without a window of its own. An entry is
// a label and the command it runs; `show` says it shows something in the app, so the card gets out of the way. A separator is an
// entry with nothing else. Nothing here is ever run by a shell: every command is a list of words.
var SEPARATOR = { separator: true }
var MAX_COPY = 2000

function httpsUrl(url) { return typeof url === "string" && url.indexOf("https://") === 0 && url.length <= 500 }
function entry(label, argv, show) { return { label: label, argv: argv, show: !!show } }
// `wl-copy` takes the text as the word after `--`, so a text that starts with a dash is still text; a NUL cannot be in a word.
function copyArgs(text) { return ["wl-copy", "--", String(text).replace(/\u0000/g, "").slice(0, MAX_COPY)] }
function copyEntry(label, text) { return text === undefined || text === null || String(text) === "" ? null : entry(label, copyArgs(text), false) }
function menuOf(groups) {
  var out = []
  for (var i = 0; i < groups.length; i++) {
    var group = groups[i].filter(function (item) { return item !== null })
    if (!group.length) continue
    if (out.length) out.push(SEPARATOR)
    out = out.concat(group)
  }
  return out
}

function pullMenu(pull) {
  if (!pull) return []
  var web = httpsUrl(pull.url)
  return menuOf([
    [web ? entry(tr("Open on GitHub"), noticeArgs("web", pull.url), true) : null, web ? entry(tr("Show in Git Atlas"), noticeArgs("pull", pull.url), true) : null],
    [web ? copyEntry(tr("Copy Link"), pull.url) : null, copyEntry(tr("Copy Reference"), pull.repo && pull.number ? pull.repo + "#" + pull.number : "")]
  ])
}

function threadMenu(thread) {
  if (!thread) return []
  var web = httpsUrl(thread.url)
  return menuOf([
    [web ? entry(tr("Open on GitHub"), noticeArgs("web", thread.url), true) : null],
    [thread.id ? entry(tr("Done"), threadArgs(thread.id, false), false) : null, thread.id ? entry(tr("Mute"), threadArgs(thread.id, true), false) : null],
    [web ? copyEntry(tr("Copy Link"), thread.url) : null]
  ])
}

function commitMenu(commit, repoItem) {
  if (!commit || !repoItem) return []
  return menuOf([
    [entry(tr("Show in Graph"), noticeArgs("graph", repoItem.path), true)],
    [copyEntry(tr("Copy Commit Hash"), commit.hash), copyEntry(tr("Copy Subject"), commit.subject)]
  ])
}

// A file in conflict is staged once it is resolved, from its own row in the app: no Stage here either.
function fileMenu(file, repoItem) {
  if (!file || !repoItem) return []
  var staged = file.group === "staged"
  return menuOf([
    [file.group === "conflicted" ? null : entry(staged ? tr("Unstage") : tr("Stage"), stageArgs(repoItem.path, file.path, !staged), false), entry(tr("Show in Git Atlas"), noticeArgs("changes", repoItem.path), true)],
    [copyEntry(tr("Copy Path"), file.path)]
  ])
}

var exported = {
  parseFeed: parseFeed, feedReadCommand: feedReadCommand, feedReadLine: feedReadLine, readFeed: readFeed, readFeedText: readFeedText, utf8Length: utf8Length,
  FEED_MAX_BYTES: FEED_MAX_BYTES, isLive: isLive, barState: barState, tooltip: tooltip, ago: ago, pickRepo: pickRepo, badge: badge,
  checksWords: checksWords, checksIcon: checksIcon, reviewWords: reviewWords, reasonWords: reasonWords, pullTips: pullTips, commitTips: commitTips, threadTips: threadTips, activityTips: activityTips, leadView: leadView, elapsedText: elapsedText, operationView: operationView, segmentStates: segmentStates, continueArgs: continueArgs, abortArgs: abortArgs,
  statusLine: statusLine, commitReason: commitReason, groupedFiles: groupedFiles, gv: gv, stageArgs: stageArgs,
  commitArgs: commitArgs, threadArgs: threadArgs, noticeArgs: noticeArgs, plainArgs: plainArgs, startArgs: startArgs, activityArgs: activityArgs,
  copyArgs: copyArgs, pullMenu: pullMenu, threadMenu: threadMenu, commitMenu: commitMenu, fileMenu: fileMenu, SEPARATOR: SEPARATOR,
  TABS: TABS, GROUPS: GROUPS, STALE_MS: STALE_MS, CAPS: CAPS,
  tr: tr, trn: trn, n_: n_, fill: fill, setTranslator: setTranslator, addTranslator: addTranslator, removeTranslator: removeTranslator, tabLabel: tabLabel
}
if (typeof module !== "undefined") module.exports = exported
