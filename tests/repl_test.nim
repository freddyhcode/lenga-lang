import std/unittest
import ../src/repl/repl

suite "repl":
  test "reconoce expresiones completas":
    check isComplete("(print \"hola\")")
    check isComplete("(let x: 10)")
    check isComplete("(do (let a: 1) a)")
    check isComplete("[1, 2, 3]")
    check isComplete("42")

  test "detecta paréntesis y corchetes abiertos":
    check not isComplete("(print \"hola\"")
    check not isComplete("(do\n  (let a: 1)")
    check not isComplete("[1, 2,")
    check not isComplete("(let [a: 1]")

  test "ignora paréntesis dentro de strings y comentarios":
    check isComplete("(print \"(\")")
    check isComplete("(print \";\")")
    check isComplete("; (\n(1 + 2)")
    check isComplete("(print \"a\") ; [")

  test "un cierre de más se considera completo para que el parser reporte el error":
    check isComplete(")")
    check isComplete("(1 + 2))")

  test "un string sin cerrar se considera completo para que el lexer reporte el error":
    check isComplete("(print \"sin cerrar)")
