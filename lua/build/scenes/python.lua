return {
  {
    "  PY // BUILD                           ",
    "  def build():                          ",
    "      steps = [                         ",
    "          'compile',                    ",
    "          'test',                       ",
    "      ]                                 ",
    "      return steps                      ",
    "  snake: idle                           ",
  }, -- frame 1
  {
    "  PY // INDENT                          ",
    "  def build():                          ",
    "      if ready:                         ",
    "          run()                         ",
    "      else:                             ",
    "          wait()                        ",
    "      check()                           ",
    "  snake: waking                         ",
  }, -- frame 2
  {
    "  PY // SNAKE                           ",
    "  def build():                          ",
    "      for step in steps:                ",
    "          @-->  compile                 ",
    "      ~~~~~~~~~~~~~~                    ",
    "      pass                              ",
    "      next()                            ",
    "  snake: slithering                     ",
  }, -- frame 3
  {
    "  PY // SNAKE                           ",
    "      @-->  test                        ",
    "  ~~~~~~~/  /~~~~~~~~                   ",
    "  def build():                          ",
    "      assert ok                         ",
    "      continue                          ",
    "      yield()                           ",
    "  snake: growing                        ",
  }, -- frame 4
  {
    "  PY // PACKAGE                         ",
    "  def build():                          ",
    "      with clean_env():                 ",
    "          bundle()                      ",
    "          freeze()                      ",
    "      done = True                       ",
    "      return done                       ",
    "  snake: coiled                         ",
  }, -- frame 5
  {
    "  PY // DONE                            ",
    "  def build():                          ",
    "      @-->  ship()                      ",
    "      ~~~~~~~~~~~~~                     ",
    "      return ok                         ",
    "  print('build ok')                     ",
    "  sys.exit(0)                           ",
    "  snake: asleep                         ",
  }, -- frame 6
}
