## A small dependency-free syntax highlighter producing TextSpans (see util/text_span, components/text_styling).
## Languages: "nim", "xml" (also html), "css", "json". Unknown languages give no spans.
## It is a lexer, not a parser: good enough for code viewers and simple editors, linear time, no allocation per token.
import std/strutils
import ./text_span

type
  SyntaxTheme* = object
    keyword*, typeName*, str*, comment*, number*, tag*, attribute*, property*, punct*, plain*: int

const
  lightTheme* = SyntaxTheme(keyword: 0x0033B3, typeName: 0x871094, str: 0x067D17, comment: 0x8C8C8C, number: 0x1750EB,
                            tag: 0x0033B3, attribute: 0x174AD4, property: 0x1F6F8B, punct: -1, plain: -1)
  darkTheme* = SyntaxTheme(keyword: 0xCC7832, typeName: 0xB5A1DC, str: 0x6A8759, comment: 0x808080, number: 0x6897BB,
                           tag: 0xE8BF6A, attribute: 0xBABABA, property: 0x9876AA, punct: -1, plain: -1)

const nimKeywordList = ["addr", "and", "as", "asm", "bind", "block", "break", "case", "cast", "concept", "const", "continue",
  "converter", "defer", "discard", "distinct", "div", "do", "elif", "else", "end", "enum", "except", "export", "finally",
  "for", "from", "func", "if", "import", "in", "include", "interface", "is", "isnot", "iterator", "let", "macro", "method",
  "mixin", "mod", "nil", "not", "notin", "object", "of", "or", "out", "proc", "ptr", "raise", "ref", "return", "shl", "shr",
  "static", "template", "try", "tuple", "type", "using", "var", "when", "while", "xor", "yield", "true", "false"]

proc buildKeywordIndex(): array[26, seq[string]] =
  for k in nimKeywordList: result[ord(k[0]) - ord('a')].add k
let nimKeywordsByLetter = buildKeywordIndex()

proc isNimKeyword(s: string, a, b: int): bool =
  ## s[a ..< b] is a keyword (no allocation: bucketed by first letter, compared in place)
  let n = b - a
  if n < 2 or n > 9 or s[a] notin {'a'..'z'}: return false
  for k in nimKeywordsByLetter[ord(s[a]) - ord('a')]:
    if k.len != n: continue
    var same = true
    for j in 1 ..< n:
      if s[a + j] != k[j]: same = false; break
    if same: return true
  false

type Lexer = object
  s: string
  i: int            # byte position
  r: int            # rune index of byte i
  spans: seq[TextSpan]

proc isCont(c: char): bool {.inline.} = (ord(c) and 0xC0) == 0x80

proc advance(l: var Lexer, n = 1) =
  for _ in 1 .. n:
    if l.i >= l.s.len: return
    inc l.i
    while l.i < l.s.len and l.s[l.i].isCont: inc l.i
    inc l.r

proc emit(l: var Lexer, startByte, startRune, color: int) =
  ## a span from (startByte, startRune) to the current position; merges with the previous one of the same colour
  if color < 0 or l.r <= startRune: return
  let n = l.r - startRune
  if l.spans.len > 0 and l.spans[^1].color == color and l.spans[^1].start + l.spans[^1].len == startRune:
    l.spans[^1].len += n
  else:
    l.spans.add newSpan(startRune, n, color)

proc peek(l: Lexer, k = 0): char = (if l.i + k < l.s.len: l.s[l.i + k] else: '\0')
proc startsWith(l: Lexer, t: string): bool =
  if l.i + t.len > l.s.len: return false
  for k in 0 ..< t.len:
    if l.s[l.i + k] != t[k]: return false
  true
proc isIdStart(c: char): bool {.inline.} = c in {'a'..'z', 'A'..'Z', '_'} or ord(c) >= 0x80
proc isIdChar(c: char): bool {.inline.} = isIdStart(c) or c in {'0'..'9'}

proc scanString(l: var Lexer, quote: char, escapes: bool) =
  ## positioned on the opening quote; stops after the closing one (or at the end of the line)
  l.advance()
  while l.i < l.s.len:
    let c = l.peek()
    if c == '\n': return
    if escapes and c == '\\': l.advance(2); continue
    l.advance()
    if c == quote: return

proc scanNumber(l: var Lexer) =
  while l.i < l.s.len and (l.peek() in {'0'..'9', 'a'..'f', 'A'..'F', 'x', 'X', '_', '.', 'o', 'b', '\''} ):
    if l.peek() == '.' and not (l.peek(1) in {'0'..'9'}): break
    l.advance()

proc lexNim(l: var Lexer, th: SyntaxTheme) =
  while l.i < l.s.len:
    let c = l.peek()
    let b0 = l.i; let r0 = l.r
    if c == '#':
      if l.peek(1) == '[':
        var depth = 0
        while l.i < l.s.len:
          if l.startsWith("#["): inc depth; l.advance(2)
          elif l.startsWith("]#"):
            dec depth; l.advance(2)
            if depth == 0: break
          else: l.advance()
      else:
        while l.i < l.s.len and l.peek() != '\n': l.advance()
      l.emit(b0, r0, th.comment)
    elif l.startsWith("\"\"\""):
      l.advance(3)
      while l.i < l.s.len and not l.startsWith("\"\"\""): l.advance()
      l.advance(3)
      l.emit(b0, r0, th.str)
    elif c == '"':
      l.scanString('"', true); l.emit(b0, r0, th.str)
    elif c == '\'' and (l.peek(2) == '\'' or (l.peek(1) == '\\' and l.peek(3) == '\'')):
      l.scanString('\'', true); l.emit(b0, r0, th.str)
    elif c in {'0'..'9'}:
      l.scanNumber(); l.emit(b0, r0, th.number)
    elif isIdStart(c):
      while l.i < l.s.len and isIdChar(l.peek()): l.advance()
      if isNimKeyword(l.s, b0, l.i): l.emit(b0, r0, th.keyword)
      elif l.s[b0] in {'A'..'Z'}: l.emit(b0, r0, th.typeName)
    else:
      l.advance()

proc lexXml(l: var Lexer, th: SyntaxTheme) =
  while l.i < l.s.len:
    let b0 = l.i; let r0 = l.r
    if l.startsWith("<!--"):
      while l.i < l.s.len and not l.startsWith("-->"): l.advance()
      l.advance(3); l.emit(b0, r0, th.comment)
    elif l.peek() == '<':
      l.advance()
      if l.peek() in {'/', '?', '!'}: l.advance()
      let nb = l.i; let nr = l.r
      while l.i < l.s.len and (isIdChar(l.peek()) or l.peek() in {':', '-', '.'}): l.advance()
      l.emit(b0, r0, th.tag)           # "<", "</" and the tag name
      discard nb; discard nr
      # attributes up to the closing ">"
      while l.i < l.s.len and l.peek() != '>':
        let ab = l.i; let ar = l.r
        let c = l.peek()
        if c == '"' or c == '\'':
          l.scanString(c, false); l.emit(ab, ar, th.str)
        elif isIdStart(c):
          while l.i < l.s.len and (isIdChar(l.peek()) or l.peek() in {':', '-', '.'}): l.advance()
          l.emit(ab, ar, th.attribute)
        else:
          l.advance()
      if l.peek() == '>':
        let cb = l.i; let cr = l.r
        l.advance(); l.emit(cb, cr, th.tag)
    else:
      l.advance()

proc lexCss(l: var Lexer, th: SyntaxTheme) =
  var depth = 0
  var inValue = false
  while l.i < l.s.len:
    let c = l.peek()
    let b0 = l.i; let r0 = l.r
    if l.startsWith("/*"):
      while l.i < l.s.len and not l.startsWith("*/"): l.advance()
      l.advance(2); l.emit(b0, r0, th.comment)
    elif c == '{': inc depth; inValue = false; l.advance()
    elif c == '}': depth = max(0, depth - 1); inValue = false; l.advance()
    elif c == '"' or c == '\'':
      l.scanString(c, true); l.emit(b0, r0, th.str)
    elif depth == 0:
      if c in {'.', '#', ':'} or isIdStart(c) or c == '*' or c == '>':
        while l.i < l.s.len and l.peek() notin {'{', '/', '\n', ','}: l.advance()
        l.emit(b0, r0, th.tag)
      else: l.advance()
    elif c == ':': inValue = true; l.advance()
    elif c == ';': inValue = false; l.advance()
    elif not inValue and isIdStart(c):
      while l.i < l.s.len and (isIdChar(l.peek()) or l.peek() == '-'): l.advance()
      l.emit(b0, r0, th.property)
    elif inValue and (c in {'0'..'9'} or (c == '#' and l.peek(1) in {'0'..'9', 'a'..'f', 'A'..'F'})):
      l.advance()
      while l.i < l.s.len and (isIdChar(l.peek()) or l.peek() in {'.', '%'}): l.advance()
      l.emit(b0, r0, th.number)
    elif inValue and isIdStart(c):
      while l.i < l.s.len and (isIdChar(l.peek()) or l.peek() == '-'): l.advance()
      l.emit(b0, r0, th.keyword)
    else:
      l.advance()

proc lexJson(l: var Lexer, th: SyntaxTheme) =
  while l.i < l.s.len:
    let c = l.peek()
    let b0 = l.i; let r0 = l.r
    if c == '"':
      l.scanString('"', true)
      var k = l.i
      while k < l.s.len and l.s[k] in {' ', '\t'}: inc k
      l.emit(b0, r0, if k < l.s.len and l.s[k] == ':': th.property else: th.str)
    elif c in {'0'..'9', '-'}:
      l.advance()
      while l.i < l.s.len and l.peek() in {'0'..'9', '.', 'e', 'E', '+', '-'}: l.advance()
      l.emit(b0, r0, th.number)
    elif isIdStart(c):
      while l.i < l.s.len and isIdChar(l.peek()): l.advance()
      l.emit(b0, r0, th.keyword)
    else:
      l.advance()

proc highlight*(text, language: string, theme: SyntaxTheme = lightTheme): seq[TextSpan] =
  var l = Lexer(s: text)
  case language.toLowerAscii()
  of "nim": l.lexNim(theme)
  of "xml", "html": l.lexXml(theme)
  of "css": l.lexCss(theme)
  of "json": l.lexJson(theme)
  else: discard
  l.spans
