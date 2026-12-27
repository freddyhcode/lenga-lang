import std/os
import ./cli
import ./repl/repl

when isMainModule:
  if paramCount() == 0:
    runRepl()
  else:
    quit(runCli(commandLineParams()))
