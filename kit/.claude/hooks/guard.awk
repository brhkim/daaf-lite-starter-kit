# guard.awk - the checks of daaf-lite-starter-kit's Bash guard. guard.sh runs it as: awk -f guard.awk
#
# POSIX awk only (BSD awk on macOS, mawk, gawk, busybox awk). It reads the hook JSON on stdin, splits the
# command into simple commands, and prints one line per finding for guard.sh to act on:
#   CWD<TAB>folder                                  the session folder, printed first
#   DENY<TAB>id<TAB>detail                          refuse (id D1, D2 or D3)
#   ASK<TAB>id<TAB>detail                           ask the user (id A1 to A4)
#   CHK<TAB>id<TAB>mode<TAB>path<TAB>path2<TAB>detail
#                                                   ask only if the file test passes (mode E, F, D or N;
#                                                   see daaf_test_path in guard.sh)
# awk never runs a shell command with a path taken from the command; guard.sh does the file tests.
# Details are already escaped for JSON.
# If this file has an error, awk fails and guard.sh lets the command through (fail open); run the tests in
# tests/ after any change. Lists a team may edit: the installer words in installcheck() and the R install
# calls in rtok(), both in the @@ AWK_CHECKS section.

# @@ AWK_JSON
function jskip(   c) {
  while (JP <= JN) {
    c = substr(J, JP, 1)
    if (c == " " || c == "\t" || c == "\n" || c == "\r") JP++; else break
  }
}
function hexval(h,   i, d, v) {
  v = 0; h = tolower(h)
  if (length(h) != 4) return -1
  for (i = 1; i <= 4; i++) {
    d = index("0123456789abcdef", substr(h, i, 1))
    if (d == 0) return -1
    v = v * 16 + d - 1
  }
  return v
}
function jstring(   out, chunk, m, c, e, v) {
  JP++; out = ""
  while (JP <= JN) {
    chunk = substr(J, JP, 256)
    m = match(chunk, /["\\]/)
    if (m == 0) { out = out chunk; JP += length(chunk); continue }
    out = out substr(chunk, 1, m - 1); JP += m - 1
    c = substr(J, JP, 1)
    if (c == "\"") { JP++; return out }
    e = substr(J, JP + 1, 1)
    if (e == "n") out = out "\n"
    else if (e == "t") out = out "\t"
    else if (e == "r") out = out "\r"
    else if (e == "b") out = out "\b"
    else if (e == "f") out = out "\f"
    else if (e == "u") {
      v = hexval(substr(J, JP + 2, 4))
      if (v < 0) { JERR = 1; return out }
      if (v > 0 && v < 128) out = out sprintf("%c", v); else out = out "?"
      JP += 4
    }
    else out = out e
    JP += 2
  }
  JERR = 1
  return out
}
function jvalue(path,   c, key, s) {
  jskip()
  if (JP > JN) { JERR = 1; return }
  c = substr(J, JP, 1)
  if (c == "{") {
    JP++; jskip()
    if (substr(J, JP, 1) == "}") { JP++; return }
    while (!JERR) {
      jskip()
      if (substr(J, JP, 1) != "\"") { JERR = 1; return }
      key = jstring(); if (JERR) return
      jskip()
      if (substr(J, JP, 1) != ":") { JERR = 1; return }
      JP++
      jvalue(path "." key); if (JERR) return
      jskip(); c = substr(J, JP, 1)
      if (c == ",") { JP++; continue }
      if (c == "}") { JP++; return }
      JERR = 1; return
    }
    return
  }
  if (c == "[") {
    JP++; jskip()
    if (substr(J, JP, 1) == "]") { JP++; return }
    while (!JERR) {
      jvalue(path "[]"); if (JERR) return
      jskip(); c = substr(J, JP, 1)
      if (c == ",") { JP++; continue }
      if (c == "]") { JP++; return }
      JERR = 1; return
    }
    return
  }
  if (c == "\"") {
    s = jstring()
    if (!JERR) { JV[path] = s; JHAS[path] = 1 }
    return
  }
  while (JP <= JN) {
    c = substr(J, JP, 1)
    if (c == "," || c == "}" || c == "]" || c == " " || c == "\t" || c == "\n" || c == "\r") break
    JP++
  }
}

# @@ AWK_HELPERS
function basecmd(w,   i) {
  w = tolower(w)
  gsub(/\\/, "/", w)
  while ((i = index(w, "/")) > 0) w = substr(w, i + 1)
  sub(/\.exe$/, "", w)
  return w
}
function leaf(p,   i) {
  gsub(/\\/, "/", p)
  sub(/\/+$/, "", p)
  while ((i = index(p, "/")) > 0) p = substr(p, i + 1)
  return p
}
function urlleaf(u) {
  sub(/[?#].*$/, "", u)
  return leaf(u)
}
function npath(p) { p = tolower(p); gsub(/\\/, "/", p); return p }
function isprot(p,   q, i) {
  q = npath(p)
  if (q ~ /\.(xlsx|xlsm|xls|docx|pptx)$/) return 1
  q = "/" q "/"
  for (i = 1; i <= NPF; i++) if (index(q, "/" PF[i]) > 0) return 1
  return 0
}
function isscratch(p,   q) {
  q = "/" npath(p) "/"
  if (index(q, "/../") > 0) return 0
  return (index(q, "/scripts/scratch/") > 0)
}
function unreadable(p) { return (p ~ /[$`]/) }
function relative(p) { return (p !~ /^(\/|~|[A-Za-z]:)/) }
function trunc(x) { if (length(x) > 120) x = substr(x, 1, 117) "..."; return x }
function js(x,   i, c, o) {
  x = trunc(x); o = ""
  for (i = 1; i <= length(x); i++) {
    c = substr(x, i, 1)
    if (c == "\\") o = o "\\\\"
    else if (c == "\"") o = o "\\\""
    else if (index(CTRL, c) > 0) o = o " "
    else o = o c
  }
  return o
}
function plain(x) { gsub(/[\t\n\r]/, " ", x); if (x == "") x = "-"; return x }
function emit(kind, id, detail) { printf "%s\t%s\t%s\n", kind, id, (detail == "" ? "-" : js(detail)) }
# Ask about an original if the file test passes; ask at once if the path cannot be tested.
function chk(id, mode, p, p2, unk, s, show) {
  if (unk || p ~ /[*?[$`]/ || p2 ~ /[*?[$`]/ || (CDB[s] && relative(p))) { emit("ASK", id, show); return }
  printf "CHK\t%s\t%s\t%s\t%s\t%s\n", id, mode, plain(p), plain(p2), js(show)
}
function argjoin(s,   k, o) {
  o = ""
  for (k = CMDI[s] + 1; k <= NW[s]; k++) o = o " " W[s, k]
  return substr(o, 2)
}
# Fill NO[1..NNO] with the word indexes of the arguments that are not options.
function collect(s,   k, w, endopt) {
  NNO = 0; endopt = 0
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (!endopt && w == "--") { endopt = 1; continue }
    if (!endopt && w ~ /^-./) continue
    NNO++; NO[NNO] = k
  }
}
function isencflag(w,   f) {
  w = tolower(w)
  if (w !~ /^[-\/]/) return 0
  f = w; sub(/^[-\/]+/, "", f)
  if (f == "") return 0
  if (f == "ec") return 1
  return (index("encodedcommand", f) == 1)
}
function hasiex(t) { return (tolower(t) ~ /(^|[^a-z0-9_-])(iex|invoke-expression)([^a-z0-9_-]|$)/) }

# @@ AWK_TOKENIZE
function newseg(lvl) {
  NSEG++; CS = NSEG
  NW[CS] = 0; NRT[CS] = 0; LVL[CS] = lvl; SEP[CS] = ";"; XARGS[CS] = 0; CMD[CS] = ""; CMDI[CS] = 0
}
function endword() {
  if (!TWS) return
  if (TRD == 2) { NRT[CS]++; RT[CS, NRT[CS]] = TW; RTU[CS, NRT[CS]] = TWU }
  else if (TRD != 1) {
    NW[CS]++
    W[CS, NW[CS]] = TW; WU[CS, NW[CS]] = TWU; WG[CS, NW[CS]] = TWG; WF[CS, NW[CS]] = TWF
  }
  TRD = 0; TW = ""; TWS = 0; TWU = 0; TWG = 0; TWF = ""
}
function endseg(sep, lvl) {
  endword(); TRD = 0
  if (NW[CS] > 0 || NRT[CS] > 0) { SEP[CS] = sep; newseg(lvl) }
}
function firstword(b,   w) {
  sub(/^[ \t\n(]+/, "", b)
  if (match(b, /^[^ \t\n;|&)<>]+/)) w = substr(b, 1, RLENGTH); else w = ""
  gsub(/["\\]/, "", w); gsub(SQ, "", w)
  return basecmd(w)
}
function addsub(body, lvl) {
  TWF = TWF " " firstword(body); TWU = 1
  if (lvl == 0) { NQ++; QB[NQ] = body }
}
# Skip the bodies of pending here-documents; returns the position after the last delimiter line.
function hskip(t, pos, n, A, T, cnt,   k, rest, nl, line) {
  for (k = 1; k <= cnt; k++) {
    while (pos <= n) {
      rest = substr(t, pos); nl = index(rest, "\n")
      if (nl == 0) { line = rest; pos = n + 1 } else { line = substr(rest, 1, nl - 1); pos = pos + nl }
      if (T[k]) sub(/^\t+/, "", line)
      if (line == A[k]) break
    }
  }
  return pos
}
function skipdq(t, p, n,   c, j) {
  while (p <= n) {
    c = substr(t, p, 1)
    if (c == "\\") { p += 2; continue }
    if (c == "\"") return p + 1
    if (c == "$" && substr(t, p + 1, 1) == "(") { capture(t, p + 2, n); p = CAPE + 1; continue }
    if (c == "`") { j = index(substr(t, p + 1), "`"); if (j == 0) return n + 1; p = p + j + 1; continue }
    p++
  }
  return n + 1
}
# Capture a $( ... ) or <( ... ) body that starts at p; sets CAPB (body) and CAPE (closing paren).
function capture(t, p, n,   start, depth, c, j, d, dash, cn, CHD, CHT) {
  start = p; depth = 1; cn = 0
  while (p <= n) {
    c = substr(t, p, 1)
    if (c == "\\") { p += 2; continue }
    if (c == SQ) { j = index(substr(t, p + 1), SQ); if (j == 0) break; p = p + j + 1; continue }
    if (c == "\"") { p = skipdq(t, p + 1, n); continue }
    if (c == "`") { j = index(substr(t, p + 1), "`"); if (j == 0) break; p = p + j + 1; continue }
    if (c == "<" && substr(t, p + 1, 1) == "<" && substr(t, p + 2, 1) != "<") {
      p += 2; dash = 0
      if (substr(t, p, 1) == "-") { dash = 1; p++ }
      while (substr(t, p, 1) == " " || substr(t, p, 1) == "\t") p++
      d = ""
      while (p <= n) {
        c = substr(t, p, 1)
        if (c ~ /[ \t\n;|&<>()]/) break
        if (c != SQ && c != "\"" && c != "\\") d = d c
        p++
      }
      if (d != "") { cn++; CHD[cn] = d; CHT[cn] = dash }
      continue
    }
    if (c == "\n" && cn > 0) { p = hskip(t, p + 1, n, CHD, CHT, cn); cn = 0; continue }
    if (c == "(") depth++
    else if (c == ")") {
      depth--
      if (depth == 0) { CAPB = substr(t, start, p - start); CAPE = p; return }
    }
    p++
  }
  CAPB = substr(t, start); CAPE = n
}
function dodollar(t, i, n, lvl,   nx, j) {
  nx = substr(t, i + 1, 1)
  if (nx == "(") {
    capture(t, i + 2, n)
    TW = TW "$(" CAPB ")"; addsub(CAPB, lvl)
    return CAPE + 1
  }
  if (nx == "{") {
    j = index(substr(t, i + 2), "}")
    TWU = 1
    if (j == 0) { TW = TW substr(t, i); return n + 1 }
    TW = TW substr(t, i, j + 2)
    return i + j + 2
  }
  TW = TW "$"
  if (nx ~ /[A-Za-z0-9_@*#?$!-]/) TWU = 1
  return i + 1
}
function dobt(t, i, n, lvl,   j, b) {
  j = index(substr(t, i + 1), "`")
  if (j == 0) { b = substr(t, i + 1); i = n + 1 } else { b = substr(t, i + 1, j - 1); i = i + j + 1 }
  TW = TW "`" b "`"; addsub(b, lvl)
  return i
}
function lexdq(t, p, n, lvl,   c, nx) {
  while (p <= n) {
    c = substr(t, p, 1)
    if (c == "\\") {
      nx = substr(t, p + 1, 1)
      if (nx == "\n") { p += 2; continue }
      if (nx == "\\" || nx == "\"" || nx == "$" || nx == "`") { TW = TW nx; p += 2; continue }
      TW = TW c; p++; continue
    }
    if (c == "\"") return p + 1
    if (c == "$") { p = dodollar(t, p, n, lvl); continue }
    if (c == "`") { p = dobt(t, p, n, lvl); continue }
    TW = TW c; p++
  }
  return n + 1
}
function lexansi(t, p, n,   c) {
  while (p <= n) {
    c = substr(t, p, 1)
    if (c == "\\") { TW = TW substr(t, p + 1, 1); p += 2; continue }
    if (c == SQ) return p + 1
    TW = TW c; p++
  }
  return n + 1
}
# Split text t into simple commands (segments) at level lvl (0 = the command; 1 = a body inside it).
function tok(t, lvl,   n, i, c, nx, j, d, dash) {
  n = length(t); i = 1
  newseg(lvl)
  TW = ""; TWS = 0; TWU = 0; TWG = 0; TWF = ""; TRD = 0; HDN = 0
  while (i <= n) {
    c = substr(t, i, 1)
    if (c == " " || c == "\t") { endword(); i++; continue }
    if (c == "\n") {
      endword()
      if (HDN > 0) { i = hskip(t, i + 1, n, HD, HDT, HDN); HDN = 0 } else i++
      endseg(";", lvl); continue
    }
    if (c == "#" && !TWS) {
      j = index(substr(t, i), "\n")
      if (j == 0) i = n + 1; else i = i + j - 1
      continue
    }
    if (c == "\\") {
      nx = substr(t, i + 1, 1)
      if (nx == "\n") { i += 2; continue }
      TW = TW nx; TWS = 1; i += 2; continue
    }
    if (c == SQ) {
      j = index(substr(t, i + 1), SQ); TWS = 1
      if (j == 0) { TW = TW substr(t, i + 1); i = n + 1 } else { TW = TW substr(t, i + 1, j - 1); i = i + j + 1 }
      continue
    }
    if (c == "\"") { TWS = 1; i = lexdq(t, i + 1, n, lvl); continue }
    if (c == "$") {
      TWS = 1
      if (substr(t, i + 1, 1) == SQ) { i = lexansi(t, i + 2, n); continue }
      i = dodollar(t, i, n, lvl); continue
    }
    if (c == "`") { TWS = 1; i = dobt(t, i, n, lvl); continue }
    if (c == ";") { endseg(";", lvl); i++; continue }
    if (c == "&") {
      nx = substr(t, i + 1, 1)
      if (nx == "&") { endseg("&&", lvl); i += 2; continue }
      if (nx == ">") { endword(); TRD = 2; i += 2; if (substr(t, i, 1) == ">") i++; continue }
      endseg("&", lvl); i++; continue
    }
    if (c == "|") {
      nx = substr(t, i + 1, 1)
      if (nx == "|") { endseg("||", lvl); i += 2; continue }
      if (nx == "&") { endseg("|", lvl); i += 2; continue }
      endseg("|", lvl); i++; continue
    }
    if (c == "(") {
      if (!TWS) { endseg(";", lvl); i++; continue }
      TW = TW c; i++; continue
    }
    if (c == ")") { endseg(";", lvl); i++; continue }
    if (c == "{" && !TWS && substr(t, i + 1, 1) ~ /[ \t\n]/) { i++; continue }
    if (c == "}" && !TWS && (i == n || substr(t, i + 1, 1) ~ /[ \t\n;|&)<>]/)) { endseg(";", lvl); i++; continue }
    if (c == ">" || c == "<") {
      nx = substr(t, i + 1, 1)
      if (nx == "(") {
        capture(t, i + 2, n)
        TW = TW c "(" CAPB ")"; TWS = 1; addsub(CAPB, lvl)
        i = CAPE + 1; continue
      }
      if (TWS && !TWU && TW ~ /^[0-9]+$/) { TW = ""; TWS = 0 } else endword()
      if (c == ">") {
        i++
        if (nx == ">" || nx == "|") i++
        else if (nx == "&") {
          i++
          while (i <= n && substr(t, i, 1) ~ /[0-9-]/) i++
          continue
        }
        TRD = 2; continue
      }
      if (nx == "<") {
        if (substr(t, i + 2, 1) == "<") { TRD = 1; i += 3; continue }
        i += 2; dash = 0
        if (substr(t, i, 1) == "-") { dash = 1; i++ }
        while (substr(t, i, 1) == " " || substr(t, i, 1) == "\t") i++
        d = ""
        while (i <= n) {
          c = substr(t, i, 1)
          if (c ~ /[ \t\n;|&<>()]/) break
          if (c != SQ && c != "\"" && c != "\\") d = d c
          i++
        }
        if (d != "") { HDN++; HD[HDN] = d; HDT[HDN] = dash }
        continue
      }
      if (nx == "&") {
        i += 2
        while (i <= n && substr(t, i, 1) ~ /[0-9-]/) i++
        continue
      }
      TRD = 1; i++; continue
    }
    if (c == "*" || c == "?" || c == "[") TWG = 1
    TW = TW c; TWS = 1; i++
  }
  endword(); SEP[CS] = ";"
}

# @@ AWK_NORMALIZE
function isassign(w) { return (w ~ /^[A-Za-z_][A-Za-z0-9_]*=/ || w ~ /^[A-Za-z_][A-Za-z0-9_]*\+=/) }
function norm(s,   k, nw, w, b) {
  nw = NW[s]; k = 1
  while (k <= nw) {
    w = W[s, k]
    if (isassign(w)) { k++; continue }
    if (w == "if" || w == "then" || w == "else" || w == "elif" || w == "do" || w == "while" || w == "until" || w == "!" || w == "{" || w == "}" || w == "fi" || w == "done" || w == "esac") { k++; continue }
    if (w == "for" || w == "case" || w == "select" || w == "function" || w == "in") return
    b = basecmd(w)
    if (b == "command" || b == "builtin" || b == "exec" || b == "nohup" || b == "time") {
      k++
      while (k <= nw && W[s, k] ~ /^-/) k++
      continue
    }
    if (b == "env") {
      k++
      while (k <= nw) {
        w = W[s, k]
        if (w == "-u" || w == "--unset" || w == "-C" || w == "--chdir" || w == "-S") { k += 2; continue }
        if (w ~ /^-/ || isassign(w)) { k++; continue }
        break
      }
      continue
    }
    if (b == "nice") {
      k++
      if (W[s, k] == "-n") k += 2; else if (W[s, k] ~ /^-/) k++
      continue
    }
    if (b == "timeout") {
      k++
      while (k <= nw && W[s, k] ~ /^-/) {
        if (W[s, k] == "-s" || W[s, k] == "-k" || W[s, k] == "--signal" || W[s, k] == "--kill-after") k += 2; else k++
      }
      k++
      continue
    }
    if (b == "xargs") {
      k++
      while (k <= nw) {
        w = W[s, k]
        if (w == "--") { k++; break }
        if (w ~ /^-[nPILdEsaJRS]$/ || w ~ /^--(max-args|max-procs|replace|max-lines|delimiter|eof|max-chars|arg-file)$/) { k += 2; continue }
        if (w ~ /^-/) { k++; continue }
        break
      }
      XARGS[s] = 1
      continue
    }
    break
  }
  if (k > nw) return
  CMDI[s] = k; CMD[s] = basecmd(W[s, k]); RAW[s] = W[s, k]
}
function queuec(s,   k, w) {
  if (CMD[s] !~ /^(bash|sh|zsh|dash|ksh)$/) return
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (w == "-c" || w ~ /^-[a-zA-Z]*c[a-zA-Z]*$/) {
      if (k + 1 <= NW[s]) { NQ++; QB[NQ] = W[s, k + 1] }
      return
    }
    if (w !~ /^[-+]/) return
  }
}

# @@ AWK_CHECKS
# Does segment t run code that it reads from standard input?
function stdininterp(t,   c, k, w, seens) {
  c = CMD[t]
  if (c ~ /^(sh|bash|zsh|dash|ksh|fish)$/) {
    seens = 0
    for (k = CMDI[t] + 1; k <= NW[t]; k++) {
      w = W[t, k]
      if (w == "-s" || w == "-") return 1
      if (w == "-c" || w ~ /^-[a-zA-Z]*c[a-zA-Z]*$/) return 0
      if (w == "--") return seens || (k == NW[t])
      if (w == "-o" || w == "+o") { k++; continue }
      if (w ~ /^[-+]/) { if (w ~ /^-[a-zA-Z]*s/) seens = 1; continue }
      return seens
    }
    return 1
  }
  if (c ~ /^(python[0-9.]*|py|perl|ruby|node|rscript|r)$/) {
    for (k = CMDI[t] + 1; k <= NW[t]; k++) {
      w = W[t, k]
      if (w == "-") return 1
      if (w == "-c" || w == "-m" || w == "-e" || w == "-E" || w == "--eval" || w == "--file") return 0
      if (w == "-X" || w == "-W") { k++; continue }
      if (w ~ /^-/) continue
      return 0
    }
    return 1
  }
  if (c == "powershell" || c == "pwsh") {
    for (k = CMDI[t] + 1; k <= NW[t]; k++) {
      w = tolower(W[t, k])
      if (w == "-") return 1
      if (w !~ /^[-\/]/) return 0
      if (w ~ /^[-\/](c|co|com|comm|comma|comman|command|f|fi|fil|file)$/) return (k < NW[t] && W[t, k + 1] == "-")
    }
    return 1
  }
  if (c == "cmd") return (NW[t] == CMDI[t])
  return 0
}
function b64dec(s,   k, w) {
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (w == "--decode" || w ~ /^-[a-zA-Z]*[dD]/) return 1
  }
  return 0
}
function dlrecord(s,   c, k, w, j, ch, out, remote, url, rest) {
  c = CMD[s]; out = ""; remote = (c == "wget"); url = ""
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (url == "" && tolower(w) ~ /^[a-z]+:\/\//) { url = w; continue }
    if (c == "curl") {
      if (w == "--output") { out = W[s, k + 1]; k++; continue }
      if (w ~ /^--output=/) { out = substr(w, 10); continue }
      if (w == "--remote-name" || w == "--remote-name-all") { remote = 1; continue }
    } else {
      if (w == "--output-document") { out = W[s, k + 1]; k++; continue }
      if (w ~ /^--output-document=/) { out = substr(w, 19); continue }
    }
    if (w ~ /^-[a-zA-Z0-9]+/ && w !~ /^--/) {
      for (j = 2; j <= length(w); j++) {
        ch = substr(w, j, 1)
        if ((c == "curl" && ch == "o") || (c == "wget" && ch == "O")) {
          rest = substr(w, j + 1)
          if (rest != "") out = rest; else { out = W[s, k + 1]; k++ }
          break
        }
        if (c == "curl" && ch == "O") remote = 1
      }
    }
  }
  if (out == "" && NRT[s] > 0 && RT[s, NRT[s]] !~ /^\/dev\//) out = RT[s, NRT[s]]
  if (out != "" && out != "-") { DLN++; DLF[DLN] = tolower(leaf(out)); DLS[DLN] = s }
  else if (out == "" && remote && url != "") { DLN++; DLF[DLN] = tolower(urlleaf(url)); DLS[DLN] = s }
}
function runsfile(t, f,   c, k, w) {
  if (index(RAW[t], "/") > 0 && tolower(leaf(RAW[t])) == f) return 1
  c = CMD[t]
  if (c == "installer") {
    for (k = CMDI[t] + 1; k <= NW[t]; k++) if (tolower(leaf(W[t, k])) == f) return 1
    return 0
  }
  if (c ~ /^(sh|bash|zsh|dash|ksh|source|\.|python[0-9.]*|py|perl|ruby|node|rscript|open)$/) {
    collect(t)
    if (NNO > 0 && tolower(leaf(W[t, NO[1]])) == f) return 1
  }
  return 0
}
function delcheck(s,   c, j, k, w, rec, out) {
  c = CMD[s]; collect(s); rec = 0
  if (c == "rm") {
    for (k = CMDI[s] + 1; k <= NW[s]; k++) {
      w = W[s, k]
      if (w == "--") break
      if (w == "--recursive" || w ~ /^-[a-zA-Z]*[rR]/) rec = 1
    }
  }
  if (rec) {
    out = ""
    if (NNO == 0 && XARGS[s]) out = "(files named by xargs)"
    for (j = 1; j <= NNO; j++) {
      k = NO[j]; w = W[s, k]
      if (WU[s, k] || unreadable(w) || !isscratch(w)) { out = w; break }
    }
    if (out != "") emit("ASK", "A1", out)
  }
  for (j = 1; j <= NNO; j++) {
    k = NO[j]; w = W[s, k]
    if (isprot(w)) chk("A2", "E", w, "", WU[s, k] || WG[s, k], s, w)
  }
}
function findcheck(s,   k, w, del, nroot, out) {
  del = 0
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (w == "-delete") del = 1
    if ((w == "-exec" || w == "-execdir" || w == "-ok" || w == "-okdir") && k < NW[s] && basecmd(W[s, k + 1]) ~ /^(rm|unlink|rmdir|shred)$/) del = 1
  }
  if (!del) return
  nroot = 0; out = ""
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (w ~ /^[-(!]/) break
    nroot++
    if (out == "" && (WU[s, k] || unreadable(w) || !isscratch(w))) out = w
  }
  if (nroot == 0) out = "."
  if (out != "") emit("ASK", "A1", out)
}
function rsynccheck(s,   k, del, dest) {
  del = 0
  for (k = CMDI[s] + 1; k <= NW[s]; k++) if (W[s, k] ~ /^--del/) del = 1
  if (!del) return
  collect(s)
  if (NNO == 0) { emit("ASK", "A1", "(rsync destination)"); return }
  dest = W[s, NO[NNO]]
  if (WU[s, NO[NNO]] || unreadable(dest) || !isscratch(dest)) emit("ASK", "A1", dest)
}
function cpmvcheck(s,   c, k, j, w, tdir, tk, dest, dk, src, lf, p2, d0, rec, anyf) {
  c = CMD[s]; collect(s); tdir = ""; tk = 0; rec = 0; anyf = 0
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = W[s, k]
    if (w == "--") break
    if ((w == "-t" || w == "--target-directory") && k < NW[s]) { tdir = W[s, k + 1]; tk = k + 1 }
    if (w ~ /^--target-directory=/) tdir = substr(w, 20)
    if (w == "--recursive" || w == "--archive" || (w ~ /^-[a-zA-Z]*[rRa]/ && w !~ /^--/)) rec = 1
  }
  if (tdir != "") { dest = tdir; dk = tk }
  else {
    if (NNO < 2) return
    dk = NO[NNO]; dest = W[s, dk]; NNO--
  }
  for (j = 1; j <= NNO; j++) {
    k = NO[j]
    if (k == tk) continue
    src = W[s, k]
    if (c == "mv" && isprot(src)) chk("A2", "E", src, "", WU[s, k] || WG[s, k], s, src)
  }
  if (tdir == "" && isprot(dest)) chk("A2", "F", dest, "", WU[s, dk], s, dest)
  d0 = dest; sub(/[\/\\]+$/, "", d0)
  if (d0 == "") d0 = dest
  for (j = 1; j <= NNO; j++) {
    k = NO[j]
    if (k == tk) continue
    lf = leaf(W[s, k])
    if (lf == "" || lf ~ /[*?[$`]/ || (rec && W[s, k] ~ /[\/\\]$/)) { anyf = 1; continue }
    p2 = d0 "/" lf
    if (isprot(p2)) chk("A2", "D", dest, p2, WU[s, dk], s, p2)
  }
  if (anyf) intofolder(s, dest, WU[s, dk])
}
# Ask about an original if dest is a protected folder that already holds files: a copy, move, unpack or sync
# into it whose file names the guard cannot read may overwrite one. A first copy into an empty folder is silent.
function intofolder(s, dest, unk) {
  if (dest == "" || !isprot(dest "/x")) return
  chk("A2", "N", dest, "", unk, s, dest)
}
# Unpacking or syncing into a folder overwrites files of the same name there (M1).
function extractcheck(s,   c, k, w, x, dest, dk, keep) {
  c = CMD[s]; dest = ""; dk = 0; x = 0; keep = 0
  if (c == "tar") {
    for (k = CMDI[s] + 1; k <= NW[s]; k++) {
      w = W[s, k]
      if (w == "--extract" || w == "--get" || (k == CMDI[s] + 1 && w ~ /^[a-zA-Z]*x/) || (w ~ /^-[a-zA-Z]*x/ && w !~ /^--/)) x = 1
      if (w == "-C" || w == "--directory") { dest = W[s, k + 1]; dk = k + 1; k++; continue }
      if (w ~ /^--directory=/) dest = substr(w, 13)
      if (w == "-k" || w == "--keep-old-files" || w == "--skip-old-files") keep = 1
    }
    if (!x || keep) return
  } else if (c == "unzip") {
    for (k = CMDI[s] + 1; k <= NW[s]; k++) {
      w = W[s, k]
      if (w == "-d") { dest = W[s, k + 1]; dk = k + 1; k++; continue }
      if (w ~ /^-[a-zA-Z]*n/ && w !~ /^--/) keep = 1
    }
    if (keep) return
  } else if (c == "ditto" || c == "rsync") {
    collect(s)
    if (NNO < 2) return
    dk = NO[NNO]; dest = W[s, dk]
  } else return
  if (dest != "") intofolder(s, dest, (dk > 0) ? WU[s, dk] : 0)
}
function writercheck(s,   c, j, k, w, inplace, nfile) {
  c = CMD[s]; collect(s)
  if (c == "tee") {
    for (j = 1; j <= NNO; j++) { k = NO[j]; w = W[s, k]; if (isprot(w)) chk("A2", "F", w, "", WU[s, k], s, w) }
    return
  }
  if (c == "sed") {
    inplace = 0
    for (k = CMDI[s] + 1; k <= NW[s]; k++) {
      w = W[s, k]
      if (w == "--") break
      if (w ~ /^--in-place/ || (w ~ /^-[a-zA-Z]*i/ && w !~ /^--/)) inplace = 1
    }
    if (!inplace) return
    for (j = 1; j <= NNO; j++) { k = NO[j]; w = W[s, k]; if (isprot(w)) chk("A2", "F", w, "", WU[s, k], s, w) }
  }
}
function rtok(j) {
  return (j ~ /install\.packages|update\.packages|remove\.packages|remotes::|devtools::install|pak::|renv::install|renv::restore|renv::init|renv::hydrate|renv::update|biocmanager::install/)
}
function installcheck(s,   c, a1, a2, j, hit, rc) {
  c = CMD[s]; collect(s); hit = ""
  rc = leaf(RAW[s]); sub(/\.[eE][xX][eE]$/, "", rc)
  a1 = (NNO >= 1) ? tolower(W[s, NO[1]]) : ""
  a2 = (NNO >= 2) ? tolower(W[s, NO[2]]) : ""
  j = tolower(argjoin(s))
  if (c ~ /^pip[0-9.]*$/ && (a1 == "install" || a1 == "uninstall")) hit = rc " " a1
  else if (c ~ /^(python[0-9.]*|py)$/ && (j ~ /pip[0-9.]* +(install|uninstall)/ || j ~ /ensurepip/)) hit = rc " -m pip"
  else if (c ~ /^(conda|mamba|micromamba)$/ && (a1 ~ /^(install|create|remove|update|uninstall)$/ || a2 ~ /^(install|create|remove|update)$/)) hit = rc " " a1
  else if (c == "uv" && ((a1 == "pip" && (a2 == "install" || a2 == "uninstall" || a2 == "sync")) || a1 == "add" || a1 == "sync" || (a1 == "tool" && a2 == "install"))) hit = "uv " a1
  else if (c == "uvx" && a1 != "") hit = "uvx"
  else if (c == "pipx" && (a1 == "install" || a1 == "run")) hit = "pipx " a1
  else if (c == "poetry" && a1 ~ /^(install|add|update)$/) hit = "poetry " a1
  else if ((c == "pdm" || c == "pixi") && a1 ~ /^(install|add)$/) hit = c " " a1
  else if (c == "npm" && (a1 == "install" || a1 == "i" || a1 == "ci")) hit = "npm " a1
  else if (c == "npx" && a1 != "") hit = "npx"
  else if (c == "brew" && a1 ~ /^(install|upgrade|reinstall)$/) hit = "brew " a1
  else if (c == "winget" && a1 ~ /^(install|upgrade)$/) hit = "winget " a1
  else if ((c == "choco" || c == "scoop") && a1 == "install") hit = rc " install"
  else if (c == "msiexec") hit = "msiexec"
  else if (c == "r" && a1 == "cmd" && a2 == "install") hit = "R CMD INSTALL"
  if (hit == "" && (c == "r" || c == "rscript") && rtok(j)) hit = rc " with an install call"
  if (hit != "") emit("ASK", "A3", hit)
}
function gitcheck(s,   k, w, sub1, j, hit, staged, wtree, delf, forcef) {
  k = CMDI[s] + 1
  while (k <= NW[s]) {
    w = W[s, k]
    if (w == "-C" || w == "-c" || w == "--git-dir" || w == "--work-tree" || w == "--namespace") { k += 2; continue }
    if (w ~ /^-/) { k++; continue }
    break
  }
  if (k > NW[s]) return
  sub1 = W[s, k]; hit = ""; staged = 0; wtree = 0; delf = 0; forcef = 0
  for (j = k + 1; j <= NW[s]; j++) {
    w = W[s, j]
    if (sub1 == "reset" && w == "--hard") hit = "reset --hard"
    if (sub1 == "clean" && (w == "--force" || (w ~ /^-[a-zA-Z]*f/ && w !~ /^--/))) hit = "clean -f"
    if (sub1 == "checkout" && (w == "--" || w == "." || w == "-f" || w == "--force")) hit = "checkout " w
    if (sub1 == "restore" && (w == "--staged" || w == "-S")) staged = 1
    if (sub1 == "restore" && (w == "--worktree" || w == "-W")) wtree = 1
    if (sub1 == "push" && (w ~ /^--force/ || (w ~ /^-[a-zA-Z]*f[a-zA-Z]*$/ && w !~ /^--/) || w ~ /^\+/)) hit = "push --force"
    if (sub1 == "branch") {
      if (w ~ /^-[a-zA-Z]*D/ && w !~ /^--/) hit = "branch -D"
      if (w == "-d" || w == "--delete") delf = 1
      if (w == "-f" || w == "--force") forcef = 1
    }
    if (sub1 == "stash" && j == k + 1 && (w == "drop" || w == "clear")) hit = "stash " w
  }
  if (sub1 == "restore" && (!staged || wtree)) hit = "restore"
  if (sub1 == "branch" && delf && forcef) hit = "branch -D"
  if (hit != "") emit("ASK", "A4", hit)
}
function pscheck(s,   k, w, j) {
  for (k = CMDI[s] + 1; k <= NW[s]; k++) {
    w = tolower(W[s, k])
    if (isencflag(w)) { emit("DENY", "D2", "-"); return 1 }
    if (w ~ /^[-\/](c|co|com|comm|comma|comman|command|f|fi|fil|file)$/) break
  }
  j = tolower(argjoin(s))
  if (j ~ /-verb[: ]+["]?runas/) { emit("DENY", "D3", "-"); return 1 }
  if (hasiex(j)) { emit("DENY", "D2", "-"); return 1 }
  return 0
}
function cmdcheck(s,   j, n, k, P, ps) {
  j = tolower(argjoin(s))
  if (j ~ /(^|[^a-z0-9_.-])runas([^a-z0-9_]|$)/) { emit("DENY", "D3", "-"); return 1 }
  if (j ~ /(powershell|pwsh)/) {
    n = split(j, P, /[ \t"]+/); ps = 0
    for (k = 1; k <= n; k++) {
      if (P[k] ~ /(^|[\/\\])(powershell|pwsh)(\.exe)?$/) ps = 1
      else if (ps && isencflag(P[k])) { emit("DENY", "D2", "-"); return 1 }
    }
    if (hasiex(j)) { emit("DENY", "D2", "-"); return 1 }
    if (j ~ /-verb[: ]+runas/) { emit("DENY", "D3", "-"); return 1 }
  }
  return 0
}
function check(s,   c, k, w) {
  for (k = 1; k <= NRT[s]; k++) {
    w = RT[s, k]
    if (w ~ /^\/dev\// || w == "-") continue
    if (isprot(w)) chk("A2", "F", w, "", RTU[s, k], s, w)
  }
  c = CMD[s]
  if (c == "") return
  if (c ~ /^(sudo|su|doas|pkexec|gsudo|runas)$/) { emit("DENY", "D3", "-"); return }
  if (c == "osascript" && tolower(argjoin(s)) ~ /administrator privileges/) { emit("DENY", "D3", "-"); return }
  if (c == "powershell" || c == "pwsh") { if (pscheck(s)) return }
  if (c == "cmd") { if (cmdcheck(s)) return }
  if (WF[s, CMDI[s]] ~ / (curl|wget)( |$)/) { emit("DENY", "D1", "-"); return }
  if (c ~ /^(sh|bash|zsh|dash|ksh|eval|source|\.|python[0-9.]*|py|perl|ruby|node|rscript)$/) {
    for (k = CMDI[s] + 1; k <= NW[s]; k++) if (WF[s, k] ~ / (curl|wget)( |$)/) { emit("DENY", "D1", "-"); return }
  }
  if (c == "curl" || c == "wget") dlrecord(s)
  if (c == "rm" || c == "unlink" || c == "rmdir" || c == "shred") delcheck(s)
  if (c == "find") findcheck(s)
  if (c == "rsync") rsynccheck(s)
  if (c == "tar" || c == "unzip" || c == "ditto" || c == "rsync") extractcheck(s)
  if (c == "cp" || c == "mv") cpmvcheck(s)
  if (c == "tee" || c == "sed") writercheck(s)
  installcheck(s)
  if (c == "git") gitcheck(s)
}

# @@ AWK_MAIN
function analyze(cmd,   s, q, first, cdseen, cdany, t, d, kind) {
  NSEG = 0; NQ = 0; DLN = 0
  tok(cmd, 0)
  for (s = 1; s <= NSEG; s++) norm(s)
  for (s = 1; s <= NSEG; s++) if (LVL[s] == 0) queuec(s)
  for (q = 1; q <= NQ; q++) {
    first = NSEG + 1
    tok(QB[q], 1)
    for (s = first; s <= NSEG; s++) norm(s)
  }
  cdseen = 0; cdany = 0
  for (s = 1; s <= NSEG; s++) if (CMD[s] == "cd" || CMD[s] == "pushd") cdany = 1
  for (s = 1; s <= NSEG; s++) {
    if (LVL[s] == 0) { CDB[s] = cdseen; if (CMD[s] == "cd" || CMD[s] == "pushd") cdseen = 1 }
    else CDB[s] = cdany
  }
  for (s = 1; s <= NSEG; s++) {
    if (CMD[s] == "curl" || CMD[s] == "wget") kind = "D1"
    else if (CMD[s] == "base64" && b64dec(s)) kind = "D2"
    else continue
    t = s
    while (t < NSEG && SEP[t] == "|") {
      t++
      if (stdininterp(t)) { emit("DENY", kind, "-"); break }
    }
  }
  for (s = 1; s <= NSEG; s++) check(s)
  for (d = 1; d <= DLN; d++) {
    if (DLF[d] == "") continue
    for (t = DLS[d] + 1; t <= NSEG; t++) if (CMD[t] != "" && runsfile(t, DLF[d])) { emit("DENY", "D1", "-"); break }
  }
}
function loadfrags(   n, i, A, f) {
  NPF = 0
  n = split(PFRAGS, A, "|")
  for (i = 1; i <= n; i++) {
    f = npath(A[i])
    gsub(/^[ \t]+|[ \t]+$/, "", f)
    sub(/^\.\//, "", f); sub(/^\/+/, "", f)
    if (f == "" || f ~ /^#/) continue
    if (f !~ /\/$/) f = f "/"
    NPF++; PF[NPF] = f
  }
  if (NPF == 0) { NPF = 2; PF[1] = "data/raw/"; PF[2] = "inputs/" }
}
BEGIN {
  SQ = sprintf("%c", 39); J = ""; NL = 0
  # Control characters (codes 1 to 31): js() turns each into a space, since JSON forbids them raw.
  CTRL = ""
  for (NL = 1; NL < 32; NL++) CTRL = CTRL sprintf("%c", NL)
  NL = 0
}
{ sub(/\r$/, ""); if (NL == 0) J = $0; else J = J "\n" $0; NL++ }
END {
  JN = length(J)
  if (JN == 0 || JN > 400000) exit 0
  JP = 1; JERR = 0
  jskip()
  if (substr(J, JP, 1) != "{") exit 0
  jvalue("")
  if (JERR) exit 0
  if (!(".tool_name" in JHAS)) exit 0
  if (JV[".tool_name"] != "Bash" && JV[".tool_name"] != "Monitor") exit 0
  if (!(".tool_input.command" in JHAS)) exit 0
  cmd = JV[".tool_input.command"]
  if (cmd == "" || length(cmd) > 50000) exit 0
  loadfrags()
  printf "CWD\t%s\n", plain(JV[".cwd"])
  analyze(cmd)
}
