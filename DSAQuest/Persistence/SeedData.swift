import Foundation

/// Builds the initial 12-problem seed + 6 pattern one-pagers, ported from the
/// web app's `buildSeed()` / `ONE_PAGERS`. Seeded SRS states are produced by the
/// same SM-2 → FSRS migration the web app applied on load.
enum SeedData {

    /// Recreates the web app's `mk()` + `migrateSrs()` for a seeded card.
    /// - state: lifecycle label (informational — real state is derived)
    /// - dueDays: days from now the card is due
    /// - ease: SM-2 ease
    /// - reps / interval / lastGrade
    static func mk(_ state: String, _ dueDays: Double, ease: Double = 2.5,
                   reps: Int = 0, interval: Int = 0, lastGrade: Grade? = nil) -> SRSState {
        let now = Date()
        let due = now.addingTimeInterval(dueDays * 86_400)
        let last: Date? = reps > 0 ? now.addingTimeInterval((dueDays - Double(interval)) * 86_400) : nil
        // SM-2 -> FSRS (matches migrateSrs): stability ≈ interval, difficulty from ease.
        let S = reps > 0 ? max(0.5, Double(interval)) : 0
        let D = FSRSEngine.clamp(5 + (2.5 - ease) * (5 / 1.2), 1, 10)
        var srs = SRSState()
        srs.D = (D * 100).rounded() / 100
        srs.S = (S * 100).rounded() / 100
        srs.due = due
        srs.last = last
        srs.reps = reps
        srs.lapses = 0
        srs.lastGrade = lastGrade
        srs.interval = interval
        srs.state = FSRSEngine.stateOf(S, reps: reps)
        _ = state
        return srs
    }

    static func problems() -> [Problem] {
        [
            Problem(
                id: "p1", title: "Longest Substring Without Repeating Characters",
                pattern: "Sliding Window", difficulty: .medium, lang: .python,
                statement: "Given a string `s`, find the length of the longest substring without repeating characters.",
                triggers: ["longest/shortest substring", "no repeats", "contiguous window", "set/last-seen map"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| What expands and what shrinks? | Right pointer expands; left shrinks on a duplicate. |\n| How do you detect a repeat in O(1)? | A hash map of `char -> last index`. |\n| Invariant held inside the loop? | Window `[left, right]` always has unique chars. |",
                qaPairs: [
                    QAPair(q: "Why is the window only ever *grown* from the right?", a: "`right` scans forward once; `left` only jumps forward on a duplicate. Both pointers move in one direction, so the whole pass is O(n)."),
                    QAPair(q: "Why compare `last[ch] >= left` instead of just `ch in last`?", a: "A duplicate outside the current window is irrelevant. The `>= left` check ignores stale indices so the window never shrinks incorrectly.")
                ],
                theory: "**When:** longest/shortest contiguous run under a constraint.\n\n- Move `right` to grow the window.\n- On violation, move `left` just past the last offending index.\n- Track the best window length seen.",
                diagramAscii: "s = a b c a b c b b\n        L---R         window grows\n          L-----R     dup 'a' -> jump L",
                code: "def length_of_longest(s: str) -> int:\n    last = {}\n    left = best = 0\n    for right, ch in enumerate(s):\n        if ch in last and last[ch] >= left:\n            left = last[ch] + 1\n        last[ch] = right\n        best = max(best, right - left + 1)\n    return best",
                srs: mk("review", 0, ease: 2.36, reps: 3, interval: 9, lastGrade: .good)
            ),
            Problem(
                id: "p2", title: "Minimum Window Substring",
                pattern: "Sliding Window", difficulty: .hard, lang: .python,
                statement: "Given strings `s` and `t`, return the minimum window in `s` covering all chars of `t`.",
                triggers: ["cover all of t", "minimum window", "need/have counts", "formed == required"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| How track 'enough' chars? | `need` counter + `formed` vs `required` distinct count. |\n| When do you shrink? | While the window is valid, shrink to minimize. |",
                theory: "**When:** smallest window containing a required multiset.\n\n- Grow right, decrement needs.\n- When `formed == required`, record + shrink from left.",
                diagramAscii: "need = {A:1,B:1,C:1}\n s = A D O B E C ...\n      L---------R  valid -> try shrink",
                code: "from collections import Counter\n\ndef min_window(s, t):\n    need = Counter(t); required = len(need)\n    formed = 0; have = {}\n    best = (float('inf'), 0, 0); left = 0\n    for right, ch in enumerate(s):\n        have[ch] = have.get(ch, 0) + 1\n        if ch in need and have[ch] == need[ch]:\n            formed += 1\n        while formed == required:\n            if right - left + 1 < best[0]:\n                best = (right - left + 1, left, right)\n            have[s[left]] -= 1\n            if s[left] in need and have[s[left]] < need[s[left]]:\n                formed -= 1\n            left += 1\n    return '' if best[0] == float('inf') else s[best[1]:best[2]+1]",
                srs: mk("learning", 0, ease: 1.9, reps: 1, interval: 1, lastGrade: .hard)
            ),
            Problem(
                id: "p3", title: "Two Sum II - Input Array Is Sorted",
                pattern: "Two Pointers", difficulty: .easy, lang: .python,
                statement: "Given a 1-indexed sorted array, return indices of the two numbers adding to `target`.",
                triggers: ["sorted input", "pair sum", "converging pointers"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| Why two pointers over hashmap? | Sorted input -> O(1) space, O(n) time. |\n| Move which pointer when sum too big? | Move `right` left. |",
                qaPairs: [
                    QAPair(q: "Why do two pointers beat a hash map here?", a: "The array is sorted, so the sum moves predictably: `lo += 1` raises it, `hi -= 1` lowers it. That gives O(n) time and O(1) space."),
                    QAPair(q: "When the sum is too large, which pointer moves and why?", a: "Move `hi` left. The largest candidate is too big, so discarding it is safe — every pair using `hi` would only be larger.")
                ],
                theory: "## Problem\nFind two numbers in a **sorted** array that sum to `target`; return their 1-based indices.\n\n## Why two pointers\n- The sorted order makes the sum monotonic: moving `lo` right raises it, moving `hi` left lowers it.\n- So we never need a hash map -> O(1) space, O(n) time.\n\n## Approach\n1. Start `lo = 0`, `hi = n - 1`.\n2. Compare `nums[lo] + nums[hi]` with `target`.\n3. Too small -> `lo += 1`; too big -> `hi -= 1`; equal -> return.",
                diagramAscii: "[2 7 11 15]  target=9\n  L        R   sum=17 -> R--\n  L   R        sum=9  -> found",
                code: "def two_sum(nums, target):\n    lo, hi = 0, len(nums) - 1\n    while lo < hi:\n        s = nums[lo] + nums[hi]\n        if s == target: return [lo + 1, hi + 1]\n        if s < target: lo += 1\n        else: hi -= 1\n    return []",
                srs: mk("mastered", 12, ease: 2.7, reps: 6, interval: 34, lastGrade: .easy)
            ),
            Problem(
                id: "p4", title: "3Sum",
                pattern: "Two Pointers", difficulty: .medium, lang: .python,
                statement: "Return all unique triplets `[a,b,c]` such that `a + b + c == 0`.",
                triggers: ["triplets sum to 0", "sort + two pointers", "skip duplicates"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| How avoid duplicate triplets? | Sort, then skip equal neighbors for all three indices. |\n| Complexity? | O(n^2) time, O(1) extra. |",
                theory: "**When:** k-sum with k>=3 -> fix one, two-pointer the rest.\n\n- Sort first; for each `i`, two-pointer the remainder.",
                diagramAscii: "fix i -> two-pointer (lo, hi) on suffix\nskip nums[i]==nums[i-1] to dedupe",
                code: "def three_sum(nums):\n    nums.sort(); res = []\n    for i in range(len(nums) - 2):\n        if i and nums[i] == nums[i-1]: continue\n        lo, hi = i + 1, len(nums) - 1\n        while lo < hi:\n            s = nums[i] + nums[lo] + nums[hi]\n            if s < 0: lo += 1\n            elif s > 0: hi -= 1\n            else:\n                res.append([nums[i], nums[lo], nums[hi]])\n                lo += 1; hi -= 1\n                while lo < hi and nums[lo] == nums[lo-1]: lo += 1\n    return res",
                srs: mk("review", 1, ease: 2.2, reps: 3, interval: 8, lastGrade: .good)
            ),
            Problem(
                id: "p5", title: "Linked List Cycle",
                pattern: "Fast & Slow Pointers", difficulty: .easy, lang: .python,
                statement: "Detect whether a linked list has a cycle.",
                triggers: ["cycle detection", "tortoise & hare", "meet inside loop"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| Why must they meet if a cycle exists? | Relative speed is 1/step, so the gap closes. |\n| Space? | O(1). |",
                theory: "**When:** cycle detection / middle of list / cycle start.\n\n- `slow += 1`, `fast += 2`; collision => cycle.",
                diagramAscii: "1->2->3->4\n      ^-----v   slow & fast meet inside",
                code: "def has_cycle(head):\n    slow = fast = head\n    while fast and fast.next:\n        slow = slow.next\n        fast = fast.next.next\n        if slow is fast: return True\n    return False",
                srs: mk("new", 0)
            ),
            Problem(
                id: "p6", title: "Search in Rotated Sorted Array",
                pattern: "Binary Search", difficulty: .medium, lang: .python,
                statement: "Search `target` in a rotated ascending array of distinct ints; return index or -1.",
                triggers: ["rotated sorted", "one half is sorted", "binary search variant"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| Key insight each step? | At least one half `[lo,mid]` or `[mid,hi]` is sorted. |\n| How decide which half? | Compare target to the sorted half's range. |",
                theory: "**When:** sorted-ish array with a pivot.\n\n- Find the sorted half, check if target lies within it, recurse accordingly.",
                diagramAscii: "[4 5 6 7 0 1 2]\n       mid=7 -> left half sorted",
                code: "def search(nums, target):\n    lo, hi = 0, len(nums) - 1\n    while lo <= hi:\n        mid = (lo + hi) // 2\n        if nums[mid] == target: return mid\n        if nums[lo] <= nums[mid]:\n            if nums[lo] <= target < nums[mid]: hi = mid - 1\n            else: lo = mid + 1\n        else:\n            if nums[mid] < target <= nums[hi]: lo = mid + 1\n            else: hi = mid - 1\n    return -1",
                srs: mk("learning", 0, ease: 2.0, reps: 2, interval: 3, lastGrade: .good)
            ),
            Problem(
                id: "p7", title: "Number of Islands",
                pattern: "Graphs (BFS/DFS)", difficulty: .medium, lang: .python,
                statement: "Count connected components of '1's in a 2D grid (4-directional).",
                triggers: ["grid connectivity", "flood fill", "count components"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| BFS or DFS for huge grids? | BFS (iterative) avoids recursion stack overflow. |\n| Complexity? | O(rows * cols). |",
                theory: "**When:** connectivity / region counting on a grid or graph.\n\n- Iterate cells; on an unvisited '1', flood-fill and increment count.",
                diagramAscii: "1 1 0      island A = {(0,0),(0,1),(1,0)}\n1 0 0      island B = {(2,2)}\n0 0 1",
                code: "from collections import deque\n\ndef num_islands(grid):\n    if not grid: return 0\n    R, C = len(grid), len(grid[0]); count = 0\n    for r in range(R):\n        for c in range(C):\n            if grid[r][c] == '1':\n                count += 1; q = deque([(r, c)]); grid[r][c] = '0'\n                while q:\n                    i, j = q.popleft()\n                    for di, dj in ((1,0),(-1,0),(0,1),(0,-1)):\n                        ni, nj = i+di, j+dj\n                        if 0 <= ni < R and 0 <= nj < C and grid[ni][nj] == '1':\n                            grid[ni][nj] = '0'; q.append((ni, nj))\n    return count",
                srs: mk("review", 3, ease: 2.4, reps: 4, interval: 14, lastGrade: .good)
            ),
            Problem(
                id: "p8", title: "Edit Distance",
                pattern: "Dynamic Programming", difficulty: .hard, lang: .python,
                statement: "Min number of insert/delete/replace ops to convert `word1` to `word2`.",
                triggers: ["min operations", "two-string DP", "Levenshtein", "grid dp"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| State definition? | `dp[i][j]` = edit distance of prefixes `w1[:i]`, `w2[:j]`. |\n| Transition when chars match? | `dp[i][j] = dp[i-1][j-1]`. |",
                theory: "**When:** transform one sequence into another with weighted ops.\n\n- Base: empty prefix costs index.\n- Else `1 + min(insert, delete, replace)`.",
                diagramAscii: "      ''  h  o  r  s  e\n  ''   0  1  2  3  4  5\n  r    1  1  2  2  3  4 ...",
                code: "def min_distance(w1, w2):\n    m, n = len(w1), len(w2)\n    dp = [[0]*(n+1) for _ in range(m+1)]\n    for i in range(m+1): dp[i][0] = i\n    for j in range(n+1): dp[0][j] = j\n    for i in range(1, m+1):\n        for j in range(1, n+1):\n            if w1[i-1] == w2[j-1]: dp[i][j] = dp[i-1][j-1]\n            else: dp[i][j] = 1 + min(dp[i-1][j], dp[i][j-1], dp[i-1][j-1])\n    return dp[m][n]",
                srs: mk("learning", 0, ease: 1.75, reps: 1, interval: 1, lastGrade: .hard)
            ),
            Problem(
                id: "p9", title: "Top K Frequent Elements",
                pattern: "Heap / Top-K", difficulty: .medium, lang: .python,
                statement: "Return the `k` most frequent elements of an array.",
                triggers: ["top k", "most/least frequent", "heap or bucket sort"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| Heap complexity? | O(n log k) with a size-k min-heap. |\n| Faster alternative? | Bucket sort by frequency -> O(n). |",
                theory: "**When:** k largest/smallest/most-frequent.\n\n- Size-k heap keeps the running best; or bucket by count for linear time.",
                diagramAscii: "counts -> [_,_,[2],_,[1,3]] (bucket=freq)\n read buckets from high freq -> first k",
                code: "import heapq\nfrom collections import Counter\n\ndef top_k_frequent(nums, k):\n    cnt = Counter(nums)\n    return [v for v, _ in heapq.nlargest(k, cnt.items(), key=lambda x: x[1])]",
                srs: mk("new", 0)
            ),
            Problem(
                id: "p10", title: "Subsets",
                pattern: "Backtracking", difficulty: .medium, lang: .python,
                statement: "Return all possible subsets (the power set) of a list of distinct ints.",
                triggers: ["all combinations", "power set", "include/exclude", "backtrack"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| Branching factor at each index? | 2 - include or skip the element. |\n| Total subsets? | 2^n. |",
                theory: "**When:** enumerate combinations/permutations/partitions.\n\n- DFS with a `start` index; append the running path at every node.",
                diagramAscii: "[]\n+ 1 -> [1] -> [1,2] -> [1,2,3]\n+ skip -> [2] ...",
                code: "def subsets(nums):\n    res = []\n    def bt(start, path):\n        res.append(path[:])\n        for i in range(start, len(nums)):\n            path.append(nums[i]); bt(i + 1, path); path.pop()\n    bt(0, [])\n    return res",
                srs: mk("review", 2, ease: 2.3, reps: 3, interval: 11, lastGrade: .good)
            ),
            Problem(
                id: "p11", title: "Department Top-3 Salaries",
                pattern: "SQL Window Functions", difficulty: .medium, lang: .sql,
                statement: "For each department, return employees among the top 3 distinct salaries.",
                triggers: ["per-group ranking", "top-n per partition", "DENSE_RANK", "PARTITION BY"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| RANK vs DENSE_RANK here? | `DENSE_RANK` so tied salaries share a rank and don't skip. |\n| Why a subquery/CTE? | You can't filter on a window function in `WHERE`. |",
                theory: "**When:** top-N within partitions, gaps & islands, running totals.\n\n- Compute the window rank in a CTE, then filter in the outer query.",
                diagramAscii: "PARTITION BY dept ORDER BY salary DESC\n-> DENSE_RANK() -> keep rk <= 3",
                code: "WITH ranked AS (\n  SELECT e.name, e.salary, d.name AS dept,\n         DENSE_RANK() OVER (PARTITION BY e.dept_id\n                            ORDER BY e.salary DESC) AS rk\n  FROM employee e\n  JOIN department d ON d.id = e.dept_id\n)\nSELECT dept, name, salary\nFROM ranked\nWHERE rk <= 3;",
                srs: mk("learning", 0, ease: 2.05, reps: 2, interval: 4, lastGrade: .good)
            ),
            Problem(
                id: "p12", title: "Sessionize Events (dedupe + windows)",
                pattern: "PySpark Patterns", difficulty: .medium, lang: .pyspark,
                statement: "Assign session IDs to user events where a >30-min gap starts a new session; keep latest row per (user, event_ts).",
                triggers: ["sessionization", "Window partitionBy/orderBy", "lag", "dedupe by row_number"],
                qaMarkdown: "| Question | Answer |\n|---|---|\n| How detect a new session? | `lag(ts)` over user-ordered window; gap > threshold -> new flag. |\n| How dedupe to latest? | `row_number()` over keys ordered by updated_at desc, keep `= 1`. |",
                theory: "**When:** event pipelines - sessions, dedupe, running aggregates at scale.\n\n- Define a `Window` once; reuse with `lag`, `sum`, `row_number`.",
                diagramAscii: "Window.partitionBy('user').orderBy('ts')\nlag(ts) -> gap>30m ? 1:0 -> cumulative sum = session_id",
                code: "from pyspark.sql import functions as F, Window\n\nw = Window.partitionBy('user').orderBy('ts')\nnew_sess = (F.when(\n    (F.unix_timestamp('ts') - F.unix_timestamp(F.lag('ts').over(w))) > 1800, 1\n).otherwise(0))\n\nsessions = (events\n    .withColumn('new_sess', new_sess.cast('int'))\n    .withColumn('session_id', F.sum('new_sess').over(\n        w.rowsBetween(Window.unboundedPreceding, 0))))",
                srs: mk("mastered", 18, ease: 2.65, reps: 6, interval: 30, lastGrade: .easy)
            )
        ]
    }

    static func onePagers() -> [PatternOnePager] {
        [
            PatternOnePager(
                id: "seed-0", pattern: "Sliding Window",
                whenText: "A contiguous subarray/substring problem asking for the **longest / shortest / best** window under a constraint (sum, distinct chars, at-most-K).",
                template: "def sliding_window(arr):\n    left = 0; best = 0; state = {}\n    for right in range(len(arr)):\n        # 1. include arr[right] into state\n        while INVALID(state):\n            # 2. shrink: remove arr[left]; left += 1\n            left += 1\n        best = max(best, right - left + 1)\n    return best",
                variations: "| Variation | Trigger | Tweak |\n|---|---|---|\n| Fixed window | \"window of size k\" | Slide once `right-left+1 == k`. |\n| Longest variable | \"at most K distinct\" | Shrink only while invalid. |\n| Shortest variable | \"min window covering t\" | Shrink while valid, record min. |"
            ),
            PatternOnePager(
                id: "seed-1", pattern: "Two Pointers",
                overview: "Use two integer pointers/indices that traverse a linear structure (array, string, linked list) simultaneously. Coordinating two pointers instead of nested loops often cuts time from O(n^2) to O(n).",
                whenText: "**How to identify a Two Pointers problem** - it usually meets most of these:\n- The data structure is linear: array, string, or linked list.\n- The data is sorted, or sorting first is acceptable.\n- You're finding a pair, triplet, or contiguous subarray matching a condition.\n- Your brute force is a nested loop (O(n^2)) you want to collapse into one pass.\n- You must modify the array in-place with O(1) extra memory.",
                template: "# Opposite ends (meet in the middle) - sorted target sum\ndef opposite_ends(nums, target):\n    lo, hi = 0, len(nums) - 1\n    while lo < hi:\n        s = nums[lo] + nums[hi]\n        if s == target: return (lo, hi)\n        if s < target: lo += 1\n        else: hi -= 1\n\n# Same direction (fast / slow) - in-place write\ndef same_direction(nums):\n    slow = 0\n    for fast in range(len(nums)):\n        if keep(nums[fast]):\n            nums[slow] = nums[fast]\n            slow += 1\n    return slow",
                variations: "| Variation | How it works | When to use | Classic problems |\n|---|---|---|---|\n| Opposite ends | left=0, right=n-1; move toward each other | Sorted target-sum | Valid Palindrome, Two Sum II |\n| Same direction | fast explores, slow marks valid position | In-place overwrite; cycle detection | Remove Duplicates, Move Zeroes |\n| Two arrays / merging | one pointer per array | Comparing or combining two lists | Merge Sorted Array |",
                checklist: "**Interview checklist:**\n1. Is it an array / string?\n2. Is it sorted (or can I sort without breaking constraints)?\n3. Am I looking for pairs or doing an in-place modification?\n4. If yes -> write left/right (or slow/fast) and trace the logic."
            ),
            PatternOnePager(
                id: "seed-2", pattern: "Fast & Slow Pointers",
                whenText: "**Linked lists / cyclic sequences**: detect a cycle, find the middle, or the cycle's entry point.",
                template: "def floyd(head):\n    slow = fast = head\n    while fast and fast.next:\n        slow = slow.next\n        fast = fast.next.next\n        if slow is fast:\n            return True   # cycle\n    return False",
                variations: "| Variation | Trigger | Tweak |\n|---|---|---|\n| Cycle start | \"where loop begins\" | Reset one ptr to head, step both by 1. |\n| Middle node | \"find midpoint\" | Return `slow` when `fast` ends. |\n| Happy number | digit-square cycle | Same idea on a number sequence. |"
            ),
            PatternOnePager(
                id: "seed-3", pattern: "Binary Search",
                whenText: "A **monotonic** search space - sorted array, or a predicate that flips false->true exactly once (binary search on the answer).",
                template: "def bisect_left_true(lo, hi, ok):\n    while lo < hi:\n        mid = (lo + hi) // 2\n        if ok(mid): hi = mid\n        else: lo = mid + 1\n    return lo  # first index where ok() is True",
                variations: "| Variation | Trigger | Tweak |\n|---|---|---|\n| Rotated array | \"rotated sorted\" | Detect the sorted half each step. |\n| On the answer | \"min capacity/speed\" | Bisect over feasible values. |\n| First/last position | duplicates | Two biased searches. |"
            ),
            PatternOnePager(
                id: "seed-4", pattern: "Graphs (BFS/DFS)",
                whenText: "**Connectivity, shortest path (unweighted), levels, topological order**, or flood-fill on a grid.",
                template: "from collections import deque\n\ndef bfs(start, neighbors):\n    seen = {start}; q = deque([start])\n    while q:\n        node = q.popleft()\n        for nxt in neighbors(node):\n            if nxt not in seen:\n                seen.add(nxt); q.append(nxt)\n    return seen",
                variations: "| Variation | Trigger | Tweak |\n|---|---|---|\n| Shortest path | unweighted graph | BFS by levels. |\n| Topo sort | dependencies/ordering | Kahn's (in-degree) BFS. |\n| Flood fill | grid regions | 4/8-dir neighbors. |"
            ),
            PatternOnePager(
                id: "seed-5", pattern: "Dynamic Programming",
                whenText: "**Overlapping subproblems + optimal substructure**: counting ways, min/max cost, yes/no feasibility.",
                template: "def dp(n):\n    memo = {}\n    def solve(state):\n        if BASE(state): return BASE_VALUE\n        if state in memo: return memo[state]\n        memo[state] = COMBINE(solve(s) for s in transitions(state))\n        return memo[state]\n    return solve(START)",
                variations: "| Variation | Trigger | Tweak |\n|---|---|---|\n| 1-D | \"steps/houses\" | `dp[i]` from `dp[i-1..]`. |\n| 2-D grid | two strings / matrix | `dp[i][j]` table. |\n| Knapsack | \"capacity/budget\" | Item x capacity table. |"
            )
        ]
    }
}
