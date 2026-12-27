import std/unittest
import std/strutils
import ../src/lenga/errors
import ../src/lenga/lexer
import ../src/lenga/ast
import ../src/lenga/parser
import ../src/lenga/env
import ../src/lenga/builtins
import ../src/lenga/eval

proc run(source: string, env: Env = nil): Lval =
  let scope = if env == nil: createGlobalEnv() else: env
  return evalProgram(parseProgram(tokenize(source)), scope)

proc errorOf(source: string): ref LengaError =
  try:
    discard run(source)
  except LengaError as error:
    return newLengaError(error.msg, error.line, error.column)
  return nil

suite "eval":
  test "evalúa literales y símbolos":
    check run("42").iVal == 42
    check run("3.5").fVal == 3.5
    check run("\"hola\"").sVal == "hola"
    check run("true").bVal == true
    check run("nil").kind == lkNil

    let env = createGlobalEnv()
    define(env, "x", newInt(7))
    check run("x", env).iVal == 7

    let fn = run("(let f: len)", env)
    check fn.kind == lkBuiltin
    check fn.builtinName == "len"
    check run("(f [1, 2])", env).iVal == 2

  test "evalúa llamadas aritméticas con precedencia":
    check run("(2 + 3 * 4)").iVal == 14
    check run("(10 - 2 - 3)").iVal == 5
    check run("(7 / 2)").iVal == 3
    check run("(7.0 / 2)").fVal == 3.5
    check run("(- 5)").iVal == -5

  test "evalúa comparaciones y booleanos":
    check run("(2 < 3)").bVal == true
    check run("(2 == 2.0)").bVal == true
    check run("(not false)").bVal == true
    check run("(!true)").bVal == false

  test "evalúa strings y listas literales":
    check run("(\"Ho\" + \"la\")").sVal == "Hola"
    check run("(len [1, 2, 3])").iVal == 3
    check repr(run("(push [1, 2] 3)")) == "[1, 2, 3]"
    check repr(run("[(1 + 2), 4]")) == "[3, 4]"
    check run("(first [])").kind == lkNil

  test "let simple define en el entorno y devuelve el valor":
    let env = createGlobalEnv()
    check run("(let x: 6)", env).iVal == 6
    check run("(x * 7)", env).iVal == 42
    check get(env, "x").iVal == 6

  test "evalúa un programa de varias expresiones y devuelve la última":
    check run("(let x: 6) (let y: 7) (x * y)").iVal == 42

  test "print devuelve nil":
    check run("(print \"Resultado: \" (6 * 7))").kind == lkNil

  test "error por símbolo no definido":
    let error = errorOf("y")
    check error != nil
    check error.msg.contains("símbolo no definido: 'y'")
    check error.line == 1
    check error.column == 1

  test "error al llamar a un valor que no es función":
    let error = errorOf("(1 2)")
    check error != nil
    check error.msg.contains("no se puede llamar a un valor de tipo int")

  test "error al redefinir en el mismo scope":
    let error = errorOf("(let x: 1) (let x: 2)")
    check error != nil
    check error.msg.contains("no se puede redefinir 'x'")
    check error.line == 1
    check error.column == 17
