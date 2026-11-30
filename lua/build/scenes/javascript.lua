return {
  {
    "  JS // BUNDLE                          ",
    "  spinner: |   / - \\                    ",
    "  .--------------.                      ",
    "  | {} () []  ;  |                      ",
    "  |   [ pkg ]    |                      ",
    "  '--------------'                      ",
    "  modules: 3 / 12                       ",
    "  chaos level: low                      ",
  }, -- frame 1
  {
    "  JS // BUNDLE                          ",
    "  spinner: /   - \\ |                    ",
    "  .--------------.                      ",
    "  | {} () ;  []  |                      ",
    "  |  [ pkg ] -->  |                     ",
    "  '--------------'                      ",
    "  modules: 6 / 12                       ",
    "  chaos level: mid                      ",
  }, -- frame 2
  {
    "  JS // BUNDLE                          ",
    "  spinner: -   \\ | /                    ",
    "  .--------------.                      ",
    "  | ; {} [] () ; |                      ",
    "  | -> [ pkg ]   |                      ",
    "  '--------------'                      ",
    "  modules: 9 / 12                       ",
    "  chaos level: high                     ",
  }, -- frame 3
  {
    "  JS // CHAOS                           ",
    "  \\ | / - \\ | / -                       ",
    "  [pkg][pkg][pkg]                       ",
    "   ;  {}  []  ()                        ",
    "  [pkg] -> [pkg]                        ",
    "   { } ; ( ) [ ]                        ",
    "  resolving deps...                     ",
    "  chaos level: max                      ",
  }, -- frame 4
  {
    "  JS // BUNDLE READY                    ",
    "   +--------------+                     ",
    "   |  {  bundle } |                     ",
    "   |  ()  []   ;  |                     ",
    "   +--------------+                     ",
    "    / /      \\ \\                        ",
    "  spinner: done                         ",
    "  chaos level: calm                     ",
  }, -- frame 5
  {
    "  JS // SHIPPED                         ",
    "   +--------------+                     ",
    "   | [ package ]  |                     ",
    "   |   v 1.0.0    |                     ",
    "   +--------------+                     ",
    "      *      *                          ",
    "  spinner: |                            ",
    "  chaos level: zero                     ",
  }, -- frame 6
}
