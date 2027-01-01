# Classify the output of `go version -m` by which OpenEverest core modules
# each Go binary links. Used by verify-core-module.sh; tested by
# tests/verify-core-module.test.sh.
#
# Input: the output of `go version -m FILE...` or `go version -m DIR`, one
# header line per binary ("PATH: GOVERSION") followed by its build info, whose
# lines are tab-separated: "\tdep\tMODULE\tVERSION\tSUM", and "\t=>\tMODULE\t
# VERSION\tSUM" right after the dep it replaces.
#
# Output: one tab-separated line per Go binary:
#
#   STATUS  BINARY  GOVERSION  CORE  API  RELATED
#
#   STATUS   ok     the binary does not link the core module
#            core   it links github.com/openeverest/openeverest/v2
#            mixed  it links that and github.com/openeverest/openeverest/api/v2,
#                   the build that fails at startup with "Double registration"
#                   of the CRD Go types
#   BINARY   path of the binary, with the prefix given as -v strip=PREFIX
#            removed
#   CORE     version of github.com/openeverest/openeverest/v2 linked, with its
#            replacement if any ("v2.0.0 => ../openeverest (devel)")
#   API      the same for github.com/openeverest/openeverest/api/v2
#   RELATED  every other github.com/openeverest/... module linked, as
#            "MODULE@VERSION" joined by ", ". go version -m lists the flat
#            module set, not the import graph, so it cannot tell which module
#            pulled core in; these are the candidates.
#
# Empty fields are printed as "-". Modules are matched on the exact module
# path: github.com/openeverest/openeverest/api/v2 and the other split modules
# are different paths from github.com/openeverest/openeverest/v2, not
# sub-paths of it.

BEGIN {
  FS = "\t"
  OFS = "\t"
  CORE = "github.com/openeverest/openeverest/v2"
  API = "github.com/openeverest/openeverest/api/v2"
  ORG = "github.com/openeverest/"
}

function reset() {
  bin = ""; gover = ""; core = ""; api = ""; related = ""; nrel = 0
  last_path = ""; last_ver = ""
}

function dash(s) { return s == "" ? "-" : s }

function flush(  status) {
  if (bin == "") return
  status = "ok"
  if (core != "") status = (api != "") ? "mixed" : "core"
  print status, bin, dash(gover), dash(core), dash(api), dash(related)
}

function add_related(path, ver) {
  if (index(path, ORG) != 1 || path == CORE || path == API) return
  related = related (nrel++ ? ", " : "") path "@" ver
}

BEGIN { reset() }

# Header: "PATH: GOVERSION". Build-info lines start with a tab.
/^[^\t]/ {
  flush()
  reset()
  if (match($0, /: (go[0-9]|devel)/)) {
    bin = substr($0, 1, RSTART - 1)
    gover = substr($0, RSTART + 2)
  } else {
    bin = $0
  }
  if (strip != "" && index(bin, strip) == 1) bin = substr(bin, length(strip) + 1)
  next
}

$2 == "mod" || $2 == "dep" {
  last_path = $3
  last_ver = $4
  if ($2 != "dep") next
  if ($3 == CORE) core = $4
  else if ($3 == API) api = $4
  else add_related($3, $4)
  next
}

# A replacement of the module on the previous line. Either side can be core:
# "dep core => ../local" still links core, and so does "dep fork => core".
$2 == "=>" {
  rep = $3 ($4 != "" ? " " $4 : "")
  if (last_path == CORE) core = core " => " rep
  else if (last_path == API) api = api " => " rep
  else if ($3 == CORE) core = $4 " (replacing " last_path " " last_ver ")"
  else if ($3 == API) api = $4 " (replacing " last_path " " last_ver ")"
  else add_related($3, $4)
  next
}

END { flush() }
