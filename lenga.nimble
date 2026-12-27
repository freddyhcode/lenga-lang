# Package

version       = "0.1.0"
author        = "freddyhcode"
description   = "Un pequeño lenguaje funcional e inmutable escrito en Nim."
license       = "MIT"
srcDir        = "src"
bin           = @["lenga"]


# Dependencies

requires "nim >= 2.2.10"

# Tasks

task release, "Compila el binario de release":
  exec "nim c -d:release --hints:off --out:bin/lenga.exe src/lenga.nim"

task debug, "Ejecuta el archivo de debug":
  exec "nim c -r --hints:off debug/main.nim"

task test, "Ejecuta todas las pruebas":
  exec "nim c -r --hints:off tests/token_test.nim"
  exec "nim c -r --hints:off tests/lexer_test.nim"
  exec "nim c -r --hints:off tests/ast_test.nim"
  exec "nim c -r --hints:off tests/parser_test.nim"
  exec "nim c -r --hints:off tests/env_test.nim"
  exec "nim c -r --hints:off tests/builtins_test.nim"
  exec "nim c -r --hints:off tests/eval_test.nim"
  exec "nim c -r --hints:off tests/repl_test.nim"
  exec "nim c -r --hints:off tests/cli_test.nim"
  exec "nim c -r --hints:off tests/acceptance_test.nim"

