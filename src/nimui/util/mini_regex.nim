## Tiny dependency-free backtracking regex engine (no PCRE needed).
## Supports: literals, `.`, classes `[a-z\d]` / `[^...]`, `\d \w \s \D \W \S`,
## anchors `^ $`, groups `( )` / `(?: )`, alternation `|`, quantifiers `* + ? {n} {n,} {n,m}`.

type
  NodeKind = enum nkChar, nkAny, nkClass, nkStart, nkEnd, nkGroup, nkAlt
  Node = ref object
    kind: NodeKind
    ch: char
    negate: bool
    ranges: seq[(char, char)]
    alts: seq[seq[Node]]      # for groups / alternation: list of sequences
    minRep, maxRep: int       # quantifier (1,1 default)
  Regex* = ref object
    alts: seq[seq[Node]]

proc unesc(e: char): char =
  case e
  of 'n': '\n'
  of 't': '\t'
  of 'r': '\r'
  else: e

proc addEscape(n: Node, c: char): bool =
  case c
  of 'd': n.ranges.add(('0', '9'))
  of 'w': n.ranges.add(('a', 'z')); n.ranges.add(('A', 'Z')); n.ranges.add(('0', '9')); n.ranges.add(('_', '_'))
  of 's': n.ranges.add((' ', ' ')); n.ranges.add(('\t', '\r'))
  else: return false
  true

proc invertRanges(rs: seq[(char, char)]): seq[(char, char)] =
  var covered: array[256, bool]
  for (a, b) in rs:
    for c in ord(a) .. ord(b): covered[c] = true
  var start = -1
  for c in 0 .. 256:
    if c < 256 and not covered[c]:
      if start < 0: start = c
    elif start >= 0:
      result.add((char(start), char(c - 1))); start = -1

proc parseAlts(p: string, i: var int): seq[seq[Node]]

proc parseAtom(p: string, i: var int): Node =
  let c = p[i]; inc i
  case c
  of '.': result = Node(kind: nkAny, minRep: 1, maxRep: 1)
  of '^': result = Node(kind: nkStart, minRep: 1, maxRep: 1)
  of '$': result = Node(kind: nkEnd, minRep: 1, maxRep: 1)
  of '(':
    if i + 1 < p.len and p[i] == '?' and p[i+1] == ':': i += 2
    result = Node(kind: nkGroup, minRep: 1, maxRep: 1)
    result.alts = parseAlts(p, i)
    if i < p.len and p[i] == ')': inc i
  of '[':
    result = Node(kind: nkClass, minRep: 1, maxRep: 1)
    if i < p.len and p[i] == '^': result.negate = true; inc i
    var first = true
    while i < p.len and (p[i] != ']' or first):
      first = false
      var lo = p[i]; inc i
      if lo == '\\' and i < p.len:
        let e = p[i]; inc i
        if result.addEscape(e): continue
        lo = unesc(e)
      if i + 1 < p.len and p[i] == '-' and p[i+1] != ']':
        inc i
        var hi = p[i]; inc i
        if hi == '\\' and i < p.len: hi = p[i]; inc i
        result.ranges.add((lo, hi))
      else:
        result.ranges.add((lo, lo))
    if i < p.len: inc i
  of '\\':
    let e = if i < p.len: p[i] else: '\\'
    inc i
    let n = Node(kind: nkClass, minRep: 1, maxRep: 1)
    if e in {'D', 'W', 'S'}:
      discard n.addEscape(char(ord(e) + 32)); n.negate = true; return n
    if n.addEscape(e): return n
    result = Node(kind: nkChar, ch: unesc(e), minRep: 1, maxRep: 1)
  else: result = Node(kind: nkChar, ch: c, minRep: 1, maxRep: 1)

proc parseSeq(p: string, i: var int): seq[Node] =
  while i < p.len and p[i] notin {'|', ')'}:
    let n = parseAtom(p, i)
    if i < p.len:
      case p[i]
      of '*': n.minRep = 0; n.maxRep = high(int); inc i
      of '+': n.minRep = 1; n.maxRep = high(int); inc i
      of '?': n.minRep = 0; n.maxRep = 1; inc i
      of '{':
        var j = i + 1; var a = 0; var b = -1; var hasComma = false
        while j < p.len and p[j] in {'0'..'9'}: a = a * 10 + ord(p[j]) - 48; inc j
        if j < p.len and p[j] == ',':
          hasComma = true; inc j
          if j < p.len and p[j] in {'0'..'9'}:
            b = 0
            while j < p.len and p[j] in {'0'..'9'}: b = b * 10 + ord(p[j]) - 48; inc j
        if j < p.len and p[j] == '}':
          n.minRep = a
          n.maxRep = if not hasComma: a elif b < 0: high(int) else: b
          i = j + 1
      else: discard
      if i < p.len and p[i] == '?' and n.maxRep > n.minRep: inc i   # lazy: treated as greedy
    result.add n

proc parseAlts(p: string, i: var int): seq[seq[Node]] =
  result.add parseSeq(p, i)
  while i < p.len and p[i] == '|':
    inc i
    result.add parseSeq(p, i)

proc re*(pattern: string): Regex =
  var i = 0
  Regex(alts: parseAlts(pattern, i))

proc matchOne(n: Node, s: string, pos: int): bool =
  if pos >= s.len: return false
  let c = s[pos]
  case n.kind
  of nkChar: c == n.ch
  of nkAny: c != '\n'
  of nkClass:
    var hit = false
    for (a, b) in n.ranges:
      if c >= a and c <= b: hit = true; break
    hit != n.negate
  else: false

proc matchSeq(sq: seq[Node], idx: int, s: string, pos: int, k: proc(p: int): bool): bool

proc matchNode(n: Node, rest: proc(p: int): bool, s: string, pos: int, count: int): bool =
  # try to match n at pos having already matched `count` repetitions
  if n.kind in {nkStart, nkEnd}:
    if n.kind == nkStart: return pos == 0 and rest(pos)
    return pos == s.len and rest(pos)
  if count < n.maxRep:
    if n.kind == nkGroup:
      for alt in n.alts:
        if matchSeq(alt, 0, s, pos, proc(p: int): bool =
            if p == pos and count >= n.minRep: false   # no progress guard
            else: matchNode(n, rest, s, p, count + 1)):
          return true
    elif matchOne(n, s, pos):
      if matchNode(n, rest, s, pos + 1, count + 1): return true
  if count >= n.minRep: return rest(pos)
  false

proc matchSeq(sq: seq[Node], idx: int, s: string, pos: int, k: proc(p: int): bool): bool =
  if idx == sq.len: return k(pos)
  matchNode(sq[idx], proc(p: int): bool = matchSeq(sq, idx + 1, s, p, k), s, pos, 0)

proc matchAt(r: Regex, s: string, start: int, requireEnd: bool): bool =
  for alt in r.alts:
    if matchSeq(alt, 0, s, start, proc(p: int): bool = (not requireEnd) or p == s.len):
      return true
  false

proc match*(s: string, r: Regex): bool =
  ## Full-string match.
  r.matchAt(s, 0, true)

proc contains*(s: string, r: Regex): bool =
  ## Search anywhere (like `re.contains`).
  for st in 0 .. s.len:
    if r.matchAt(s, st, false): return true
  false

proc contains*(r: Regex, s: string): bool {.inline.} = s.contains(r)
