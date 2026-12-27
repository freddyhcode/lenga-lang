import std/unittest
import std/strutils
import std/os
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

proc errorOf(source: string, env: Env = nil): ref LengaError =
  try:
    discard run(source, env)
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

  test "fn anónima se evalúa y se llama":
    check run("((fn (x) (* x x)) 5)").iVal == 25

    let fnValue = run("(fn (x) (* x x))")
    check fnValue.kind == lkLambda
    check fnValue.params.len == 1
    check fnValue.params[0] == "x"

  test "fn con nombre define y permite recursión":
    let env = createGlobalEnv()
    let fnValue = run("(fn factorial (n) (if (n <= 1) 1 (n * (factorial (n - 1)))))", env)
    check fnValue.kind == lkLambda
    check fnValue.name == "factorial"
    check get(env, "factorial").kind == lkLambda
    check run("(factorial 5)", env).iVal == 120
    check run("(factorial 1)", env).iVal == 1

  test "closures capturan el entorno donde nacen":
    let env = createGlobalEnv()
    check run("(let crear: (fn (factor) (fn (x) (x * factor))))", env).kind == lkLambda
    check run("(let doble: (crear 2)) (let triple: (crear 3)) (doble 21)", env).iVal == 42
    check run("(triple 10)", env).iVal == 30
    check run("(doble 10)", env).iVal == 20

  test "parámetros y locales no escapan de la función":
    let env = createGlobalEnv()
    define(env, "x", newInt(10))
    check run("((fn (x) (x * 2)) 5)", env).iVal == 10
    check run("x", env).iVal == 10
    check run("((fn (x) (let y: (x + 1)) y) 5)").iVal == 6

    let error = errorOf("((fn (x) (let y: (x + 1)) y) 5) y", env)
    check error != nil
    check error.msg.contains("símbolo no definido: 'y'")

  test "fn con varias expresiones devuelve la última":
    check run("((fn (x) (let y: (x * 2)) (y + 1)) 5)").iVal == 11

  test "do evalúa en orden y tiene scope propio":
    check run("(do (let x: 1) (let y: (x + 2)) (x + y))").iVal == 4

    let env = createGlobalEnv()
    check run("(do (let x: 1) x)", env).iVal == 1
    let error = errorOf("x", env)
    check error != nil
    check error.msg.contains("símbolo no definido: 'x'")

  test "let estructurado evalúa bindings en orden":
    check run("(let [a: 1, b: (a + 10)] (a + b))").iVal == 12
    check run("(let [a: 1, b: (a + 1)] (let c: (b * 2)) c)").iVal == 4

    let env = createGlobalEnv()
    define(env, "a", newInt(100))
    check run("(let [a: 1, b: (a + 1)] (a + b))", env).iVal == 3
    check get(env, "a").iVal == 100

  test "if elige una sola rama y exige condición bool":
    check run("(if (2 < 3) \"si\" \"no\")").sVal == "si"
    check run("(if (2 > 3) \"si\" \"no\")").sVal == "no"
    check run("(if false 1)").kind == lkNil
    check run("(if true 1)").iVal == 1
    check run("(if true 1 (/ 1 0))").iVal == 1
    check run("(if false (/ 1 0) 2)").iVal == 2

    let error = errorOf("(if 1 2 3)")
    check error != nil
    check error.msg.contains("la condición de 'if' debe ser bool")

  test "errores de funciones":
    var error = errorOf("((fn (x, y) (x + y)) 1)")
    check error != nil
    check error.msg.contains("esperaba 2 argumentos, pero llegaron 1")

    error = errorOf("(fn f (x) x) (fn f (x) x)")
    check error != nil
    check error.msg.contains("no se puede redefinir 'f'")

    error = errorOf("(let [a: 1, a: 2] a)")
    check error != nil
    check error.msg.contains("no se puede redefinir 'a'")

  test "&& y || cortocircuitan y exigen bool":
    check run("((1 < 2) && (2 < 3))").bVal == true
    check run("((1 > 2) || (2 < 3))").bVal == true
    check run("(true and false)").bVal == false
    check run("(false or true)").bVal == true
    check run("((1 > 2) && (/ 1 0))").bVal == false
    check run("((1 < 2) || (/ 1 0))").bVal == true

    var error = errorOf("(1 && true)")
    check error != nil
    check error.msg.contains("debe ser bool")
    error = errorOf("(true && 1)")
    check error != nil
    check error.msg.contains("debe ser bool")

  test "match elige la primera cláusula que coincide":
    check run("(match \"activo\" [\"activo\": 1] [\"inactivo\": 2] [else: 3])").iVal == 1
    check run("(match \"otro\" [\"activo\": 1] [\"inactivo\": 2] [else: 3])").iVal == 3
    check run("(match 2 [1: \"uno\"] [2: \"dos\"])").sVal == "dos"
    check run("(match [1, 2] [[1, 2]: \"igual\"] [else: \"no\"])").sVal == "igual"
    check run("(match 9 [1: \"uno\"])").kind == lkNil
    check run("(match 1 [1: \"ok\"] [2: (/ 1 0)])").sVal == "ok"

  test "for recorre la lista y devuelve nil":
    let path = getTempDir() / "lenga_eval_for_test.txt"
    if fileExists(path):
      removeFile(path)
    check run("(for [x in [1, 2, 3]] (writefile " & repr(newStr(path)) & " (tostr x)))").kind == lkNil
    check readFile(path) == "3"
    removeFile(path)

    let env = createGlobalEnv()
    check run("(for [x in []] (print x))", env).kind == lkNil
    check run("(for [x in [1, 2]] (x * 2))", env).kind == lkNil
    let error = errorOf("x", env)
    check error != nil
    check error.msg.contains("símbolo no definido: 'x'")

    let typeError = errorOf("(for [x in 5] x)")
    check typeError != nil
    check typeError.msg.contains("'for' esperaba una lista")

  test "map y filter devuelven listas nuevas":
    check repr(run("(map (fn (x) (x * 2)) [1, 2, 3])")) == "[2, 4, 6]"
    check repr(run("(filter (fn (x) (x > 3)) [1, 2, 3, 4, 5])")) == "[4, 5]"
    check repr(run("(map tostr [1, 2])")) == "[\"1\", \"2\"]"
    check repr(run("(let factor: 3) (map (fn (x) (x * factor)) [1, 2, 3])")) == "[3, 6, 9]"

    let env = createGlobalEnv()
    check repr(run("(let numeros: [1, 2, 3]) (let dobles: (map (fn (x) (x * 2)) numeros)) dobles", env)) == "[2, 4, 6]"
    check repr(get(env, "numeros")) == "[1, 2, 3]"
    check repr(run("(let pares: (filter (fn (x) ((x % 2) == 0)) numeros)) pares", env)) == "[2]"
    check repr(get(env, "numeros")) == "[1, 2, 3]"

  test "errores de map y filter":
    var error = errorOf("(map 1 [1, 2])")
    check error != nil
    check error.msg.contains("map: se esperaba una función")

    error = errorOf("(filter (fn (x) x) [1, 2])")
    check error != nil
    check error.msg.contains("filter: se esperaba un bool")

    error = errorOf("(map (fn (x) x) 5)")
    check error != nil
    check error.msg.contains("map: se esperaba una lista")
